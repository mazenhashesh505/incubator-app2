import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/l10n/app_strings.dart';
import '../models/incubator_state.dart';
import '../services/ble_transport.dart';
import '../services/notification_service.dart';
import '../services/wifi_transport.dart';

class IncubatorProvider extends ChangeNotifier {
  final WifiTransport _wifi = WifiTransport();
  final BleTransport _ble = BleTransport();
  final NotificationService _notifications = NotificationService();

  // Preferences & UI State
  ThemeMode _themeMode = ThemeMode.dark;
  Locale _locale = const Locale('ar');
  ConnectionMode _connectionMode = ConnectionMode.wifi;
  String _hostAddress = IncubatorConstants.defaultHost;
  String? _lastBleDeviceId;
  bool _autoReconnect = true;
  bool _demoMode = false;

  // Live Link & Telemetry State
  LinkStatus _linkStatus = LinkStatus.disconnected;
  IncubatorTelemetry _telemetry = IncubatorTelemetry.initial();
  final List<TempDataPoint> _history = [];
  double _pendingTargetTemp = IncubatorConstants.defaultTargetTemp;
  bool _targetEditedLocally = false;

  // Discovery & Errors
  bool _isScanning = false;
  List<DiscoveredDevice> _discoveredDevices = [];
  String? _lastError;

  // Timers
  Timer? _reconnectTimer;
  Timer? _demoTimer;
  bool _intentionalDisconnect = false;

  IncubatorProvider() {
    _wifi.onTelemetry = _handleIncomingTelemetry;
    _wifi.onHistoryLoaded = _handleRemoteHistory;
    _wifi.onDisconnected = _handleTransportDrop;

    _ble.onTelemetry = _handleIncomingTelemetry;
    _ble.onDisconnected = _handleTransportDrop;
  }

  // Getters
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  Locale get locale => _locale;
  ConnectionMode get connectionMode => _connectionMode;
  String get hostAddress => _hostAddress;
  bool get autoReconnect => _autoReconnect;
  bool get demoMode => _demoMode;

  LinkStatus get linkStatus => _linkStatus;
  bool get isConnected => _linkStatus == LinkStatus.connected;
  IncubatorTelemetry get telemetry => _telemetry;
  List<TempDataPoint> get history => List.unmodifiable(_history);

  double get pendingTargetTemp => _pendingTargetTemp;
  bool get hasPendingTargetChange =>
      (_pendingTargetTemp - _telemetry.targetTemp).abs() >= 0.05;

  bool get isScanning => _isScanning;
  List<DiscoveredDevice> get discoveredDevices =>
      List.unmodifiable(_discoveredDevices);
  String? get lastError => _lastError;

  Future<void> initialize() async {
    await _notifications.init();

    final prefs = await SharedPreferences.getInstance();
    final dark = prefs.getBool('darkMode') ?? true;
    _themeMode = dark ? ThemeMode.dark : ThemeMode.light;

    final lang = prefs.getString('lang') ?? 'ar';
    _locale = Locale(lang);

    final modeIdx = prefs.getInt('connectionMode') ?? 0;
    _connectionMode = ConnectionMode.values[
        modeIdx.clamp(0, ConnectionMode.values.length - 1)];

    _hostAddress = prefs.getString('hostAddress') ?? IncubatorConstants.defaultHost;
    _lastBleDeviceId = prefs.getString('lastBleId');
    _autoReconnect = prefs.getBool('autoReconnect') ?? true;

    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('darkMode', isDarkMode);
  }

  Future<void> toggleLanguage() async {
    _locale =
        _locale.languageCode == 'ar' ? const Locale('en') : const Locale('ar');
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lang', _locale.languageCode);
  }

  Future<void> setConnectionMode(ConnectionMode mode) async {
    if (_connectionMode == mode) return;
    await disconnect();
    _connectionMode = mode;
    _discoveredDevices = [];
    _lastError = null;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('connectionMode', mode.index);
  }

  Future<void> setAutoReconnect(bool value) async {
    _autoReconnect = value;
    if (!value) {
      _reconnectTimer?.cancel();
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('autoReconnect', value);
  }

  Future<void> setHostAddress(String host) async {
    _hostAddress = host.trim().isEmpty
        ? IncubatorConstants.defaultHost
        : host.trim();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('hostAddress', _hostAddress);
  }

  // =========================================================================
  // CONNECTION & DISCOVERY
  // =========================================================================
  Future<void> scanAndConnect({String? customHost}) async {
    if (_demoMode) {
      await stopDemoMode();
    }

    _intentionalDisconnect = false;
    _lastError = null;
    _isScanning = true;
    _discoveredDevices = [];
    notifyListeners();

    try {
      if (_connectionMode == ConnectionMode.wifi) {
        if (customHost != null && customHost.trim().isNotEmpty) {
          await setHostAddress(customHost);
          _isScanning = false;
          notifyListeners();
          await connectWifi(_hostAddress);
          return;
        }

        // First try mDNS discovery; also connect directly if host is entered
        final found = await _wifi.discoverDevices();
        _discoveredDevices = found;
        _isScanning = false;
        notifyListeners();

        if (found.isNotEmpty) {
          await connectWifi(found.first.address);
        } else {
          await connectWifi(_hostAddress);
        }
      } else {
        final found = await _ble.scanDevices();
        _discoveredDevices = found;
        _isScanning = false;
        notifyListeners();

        if (found.isNotEmpty) {
          await connectBle(found.first.id);
        }
      }
    } catch (e) {
      _isScanning = false;
      _linkStatus = LinkStatus.disconnected;
      _lastError = e.toString();
      notifyListeners();
    }
  }

  Future<void> connectWifi(String host) async {
    if (_demoMode) await stopDemoMode();
    _intentionalDisconnect = false;
    _reconnectTimer?.cancel();

    await setHostAddress(host);
    _linkStatus = LinkStatus.connecting;
    _lastError = null;
    notifyListeners();

    try {
      await _wifi.connect(_hostAddress);
      _linkStatus = LinkStatus.connected;
      _lastError = null;
      notifyListeners();
    } catch (e) {
      _linkStatus = LinkStatus.disconnected;
      _lastError = e.toString();
      notifyListeners();
      _scheduleReconnectIfNeeded();
    }
  }

  Future<void> connectBle(String deviceId) async {
    if (_demoMode) await stopDemoMode();
    _intentionalDisconnect = false;
    _reconnectTimer?.cancel();

    _lastBleDeviceId = deviceId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lastBleId', deviceId);

    _linkStatus = LinkStatus.connecting;
    _lastError = null;
    notifyListeners();

    try {
      await _ble.connectById(deviceId);
      _linkStatus = LinkStatus.connected;
      _lastError = null;
      notifyListeners();
    } catch (e) {
      _linkStatus = LinkStatus.disconnected;
      _lastError = e.toString();
      notifyListeners();
      _scheduleReconnectIfNeeded();
    }
  }

  Future<void> disconnect() async {
    _intentionalDisconnect = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;

    if (_demoMode) {
      await stopDemoMode();
      return;
    }

    await _wifi.disconnect(silent: true);
    await _ble.disconnect(silent: true);
    _linkStatus = LinkStatus.disconnected;
    notifyListeners();
  }

  void _handleTransportDrop(String reason) {
    if (_intentionalDisconnect || _demoMode) return;
    _lastError = reason;
    _linkStatus = _autoReconnect
        ? LinkStatus.reconnecting
        : LinkStatus.disconnected;
    notifyListeners();
    _scheduleReconnectIfNeeded();
  }

  void _scheduleReconnectIfNeeded() {
    if (!_autoReconnect || _intentionalDisconnect || _demoMode) return;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 4), () async {
      if (_intentionalDisconnect || isConnected || _demoMode) return;
      _linkStatus = LinkStatus.reconnecting;
      notifyListeners();

      if (_connectionMode == ConnectionMode.wifi) {
        try {
          await _wifi.connect(_hostAddress);
          _linkStatus = LinkStatus.connected;
          _lastError = null;
          notifyListeners();
        } catch (_) {
          _scheduleReconnectIfNeeded();
        }
      } else if (_lastBleDeviceId != null) {
        try {
          await _ble.connectById(_lastBleDeviceId!);
          _linkStatus = LinkStatus.connected;
          _lastError = null;
          notifyListeners();
        } catch (_) {
          _scheduleReconnectIfNeeded();
        }
      }
    });
  }

  // =========================================================================
  // TELEMETRY & SAFETY ALERTS
  // =========================================================================
  void _handleRemoteHistory(List<TempDataPoint> remotePoints) {
    final cutoff = DateTime.now().subtract(IncubatorConstants.chartWindow);
    _history
      ..clear()
      ..addAll(remotePoints.where((p) => p.timestamp.isAfter(cutoff)));
    notifyListeners();
  }

  void _handleIncomingTelemetry(IncubatorTelemetry next) {
    _telemetry = next;

    if (!_targetEditedLocally) {
      _pendingTargetTemp = next.targetTemp;
    }

    // Record chart sample only while Master Power is ON and sensor is valid
    if (next.power && next.sensorOk) {
      final now = DateTime.now();
      if (_history.isEmpty ||
          now.difference(_history.last.timestamp).inSeconds >= 2) {
        _history.add(
          TempDataPoint(
            timestamp: now,
            temperature: next.temperature,
            humidity: next.humidity,
          ),
        );
        final cutoff = now.subtract(IncubatorConstants.chartWindow);
        _history.removeWhere((p) => p.timestamp.isBefore(cutoff));
      }
    }

    _evaluateSafetyNotifications(next);
    notifyListeners();
  }

  void _evaluateSafetyNotifications(IncubatorTelemetry state) {
    final strings = AppStrings(_locale);

    if (state.overheat) {
      _notifications.notifyOverheat(
        title: strings.overheatAlertTitle,
        body: strings.overheatAlertBody(state.temperature, state.targetTemp),
      );
    } else {
      _notifications.clearOverheatCooldown();
    }

    if (!state.sensorOk) {
      _notifications.notifySensorDisconnected(
        title: strings.sensorFaultTitle,
        body: strings.sensorFaultBody,
      );
    } else {
      _notifications.clearSensorFaultCooldown();
    }
  }

  // =========================================================================
  // CONTROL COMMANDS
  // =========================================================================
  Future<void> toggleMasterPower(bool enabled) async {
    if (_demoMode) {
      _telemetry = _telemetry.copyWith(
        power: enabled,
        heaterStatus: enabled &&
                _telemetry.temperature < _telemetry.targetTemp - 0.3
            ? HeaterStatus.heating
            : HeaterStatus.idle,
      );
      notifyListeners();
      return;
    }

    if (!isConnected) return;
    try {
      if (_connectionMode == ConnectionMode.wifi) {
        final updated = await _wifi.setPower(enabled);
        _handleIncomingTelemetry(updated);
      } else {
        await _ble.setPower(enabled);
        _telemetry = _telemetry.copyWith(
          power: enabled,
          heaterStatus: enabled ? _telemetry.heaterStatus : HeaterStatus.idle,
        );
        notifyListeners();
      }
      _lastError = null;
    } catch (e) {
      _lastError = e.toString();
      notifyListeners();
    }
  }

  void updateLocalTargetTemp(double value) {
    final clamped = value.clamp(
      IncubatorConstants.minTargetTemp,
      IncubatorConstants.maxTargetTemp,
    );
    _pendingTargetTemp = double.parse(clamped.toStringAsFixed(1));
    _targetEditedLocally = true;
    notifyListeners();
  }

  void stepLocalTargetTemp(double delta) {
    updateLocalTargetTemp(_pendingTargetTemp + delta);
  }

  Future<void> commitTargetTemp() async {
    final target = double.parse(_pendingTargetTemp.toStringAsFixed(1));
    _targetEditedLocally = false;

    if (_demoMode) {
      _telemetry = _telemetry.copyWith(targetTemp: target);
      notifyListeners();
      return;
    }

    if (!isConnected) return;
    try {
      if (_connectionMode == ConnectionMode.wifi) {
        final updated = await _wifi.setTargetTemp(target);
        _handleIncomingTelemetry(updated);
      } else {
        await _ble.setTargetTemp(target);
        _telemetry = _telemetry.copyWith(targetTemp: target);
        notifyListeners();
      }
      _lastError = null;
    } catch (e) {
      _lastError = e.toString();
      notifyListeners();
    }
  }

  // =========================================================================
  // OFFLINE DEMO SIMULATION MODE (For UI Testing Without Hardware)
  // =========================================================================
  Future<void> startDemoMode() async {
    await disconnect();
    _demoMode = true;
    _linkStatus = LinkStatus.connected;
    _lastError = null;

    final now = DateTime.now();
    _history.clear();
    // Seed 12 minutes of realistic warm-up curve
    for (int i = 36; i >= 1; i--) {
      final t = 34.2 + (2.7 * (1 - math.exp(-0.08 * (37 - i)))) +
          math.sin(i * 0.4) * 0.12;
      _history.add(
        TempDataPoint(
          timestamp: now.subtract(Duration(seconds: i * 20)),
          temperature: double.parse(t.toStringAsFixed(1)),
          humidity: 54.0,
        ),
      );
    }

    _telemetry = const IncubatorTelemetry(
      power: true,
      temperature: 36.8,
      humidity: 54.2,
      targetTemp: 37.0,
      heaterStatus: HeaterStatus.heating,
      sensorOk: true,
      overheat: false,
      uptimeSec: 740,
      wifiRssi: -48,
      ip: '192.168.1.42 (Demo)',
    );
    _pendingTargetTemp = 37.0;
    _targetEditedLocally = false;

    _demoTimer?.cancel();
    _demoTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!_demoMode) return;
      double temp = _telemetry.temperature;
      double hum = _telemetry.humidity;
      bool heating = _telemetry.heaterStatus == HeaterStatus.heating;

      if (_telemetry.power) {
        if (!heating && temp <= _telemetry.targetTemp - 0.3) {
          heating = true;
        } else if (heating && temp >= _telemetry.targetTemp + 0.2) {
          heating = false;
        }
        temp += heating ? 0.1 : -0.05;
        hum = (54.0 + math.sin(DateTime.now().second * 0.2) * 0.6);
      } else {
        heating = false;
        if (temp > 25.0) temp -= 0.1;
      }

      final roundedTemp = double.parse(temp.toStringAsFixed(1));
      final roundedHum = double.parse(hum.toStringAsFixed(1));
      final overheat =
          roundedTemp >= (_telemetry.targetTemp + IncubatorConstants.overheatOffset);

      _handleIncomingTelemetry(
        _telemetry.copyWith(
          temperature: roundedTemp,
          humidity: roundedHum,
          heaterStatus: heating ? HeaterStatus.heating : HeaterStatus.idle,
          overheat: overheat,
          uptimeSec: _telemetry.uptimeSec + 2,
        ),
      );
    });

    notifyListeners();
  }

  Future<void> stopDemoMode() async {
    _demoMode = false;
    _demoTimer?.cancel();
    _demoTimer = null;
    _linkStatus = LinkStatus.disconnected;
    notifyListeners();
  }

  @override
  void dispose() {
    _reconnectTimer?.cancel();
    _demoTimer?.cancel();
    _wifi.disconnect(silent: true);
    _ble.disconnect(silent: true);
    super.dispose();
  }
}
