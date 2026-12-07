import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/incubator_state.dart';

class BleTransport {
  BluetoothDevice? _device;
  BluetoothCharacteristic? _telemetryChar;
  BluetoothCharacteristic? _commandChar;
  StreamSubscription<List<int>>? _notifySub;
  StreamSubscription<BluetoothConnectionState>? _connSub;

  bool _isConnected = false;
  bool get isConnected => _isConnected;
  String? get connectedDeviceId => _device?.remoteId.str;

  void Function(IncubatorTelemetry telemetry)? onTelemetry;
  void Function(String reason)? onDisconnected;

  Future<bool> ensurePermissions() async {
    if (Platform.isAndroid) {
      final statuses = await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
        Permission.locationWhenInUse,
      ].request();

      final scanOk = statuses[Permission.bluetoothScan]?.isGranted ?? false;
      final connOk = statuses[Permission.bluetoothConnect]?.isGranted ?? false;
      final locOk = statuses[Permission.locationWhenInUse]?.isGranted ?? false;
      return (scanOk && connOk) || locOk;
    }
    if (Platform.isIOS) {
      final status = await Permission.bluetooth.request();
      return status.isGranted || status.isLimited;
    }
    return true;
  }

  Future<List<DiscoveredDevice>> scanDevices({
    Duration timeout = const Duration(seconds: 5),
  }) async {
    final hasPerms = await ensurePermissions();
    if (!hasPerms) {
      throw Exception('Bluetooth permissions are required to scan.');
    }

    final found = <String, DiscoveredDevice>{};
    final sub = FlutterBluePlus.scanResults.listen((results) {
      for (final r in results) {
        final advName = r.advertisementData.advName.isNotEmpty
            ? r.advertisementData.advName
            : r.device.platformName;
        final hasService = r.advertisementData.serviceUuids.any(
          (uuid) =>
              uuid.str.toLowerCase() ==
              IncubatorConstants.bleServiceUuid.toLowerCase(),
        );

        if (hasService ||
            advName.toLowerCase().contains('incubator') ||
            advName == IncubatorConstants.bleDeviceName) {
          found[r.device.remoteId.str] = DiscoveredDevice(
            id: r.device.remoteId.str,
            name: advName.isNotEmpty ? advName : IncubatorConstants.bleDeviceName,
            address: r.device.remoteId.str,
            mode: ConnectionMode.ble,
            rssi: r.rssi,
          );
        }
      }
    });

    try {
      await FlutterBluePlus.startScan(timeout: timeout);
      await Future<void>.delayed(timeout);
    } finally {
      await FlutterBluePlus.stopScan();
      await sub.cancel();
    }

    return found.values.toList();
  }

  Future<void> connectById(String remoteId) async {
    await disconnect(silent: true);

    final hasPerms = await ensurePermissions();
    if (!hasPerms) {
      throw Exception('Bluetooth permissions denied.');
    }

    final device = BluetoothDevice.fromId(remoteId);
    _device = device;

    await device.connect(
      timeout: const Duration(seconds: 10),
      autoConnect: false,
    );

    if (Platform.isAndroid) {
      try {
        await device.requestMtu(247);
      } catch (_) {
        // Proceed with negotiated MTU
      }
    }

    final services = await device.discoverServices();
    BluetoothService? targetService;
    for (final s in services) {
      if (s.uuid.str.toLowerCase() ==
          IncubatorConstants.bleServiceUuid.toLowerCase()) {
        targetService = s;
        break;
      }
    }

    if (targetService == null) {
      await device.disconnect();
      throw Exception('Incubator BLE service not found on device.');
    }

    for (final c in targetService.characteristics) {
      final uuid = c.uuid.str.toLowerCase();
      if (uuid == IncubatorConstants.bleTelemetryCharUuid.toLowerCase()) {
        _telemetryChar = c;
      } else if (uuid == IncubatorConstants.bleCommandCharUuid.toLowerCase()) {
        _commandChar = c;
      }
    }

    if (_telemetryChar == null || _commandChar == null) {
      await device.disconnect();
      throw Exception('Required BLE characteristics missing.');
    }

    _isConnected = true;

    _connSub = device.connectionState.listen((state) {
      if (state == BluetoothConnectionState.disconnected && _isConnected) {
        _isConnected = false;
        _cleanupSubscriptions();
        onDisconnected?.call('BLE link disconnected');
      }
    });

    await _telemetryChar!.setNotifyValue(true);
    _notifySub = _telemetryChar!.onValueReceived.listen(_handleBytes);

    // Read initial snapshot immediately
    try {
      final initialBytes = await _telemetryChar!.read();
      _handleBytes(initialBytes);
    } catch (_) {
      // Wait for first notification
    }
  }

  void _handleBytes(List<int> bytes) {
    if (bytes.isEmpty) return;
    try {
      final text = utf8.decode(bytes);
      final map = jsonDecode(text) as Map<String, dynamic>;
      onTelemetry?.call(IncubatorTelemetry.fromJson(map));
    } catch (_) {
      // Ignore partial or malformed frames
    }
  }

  Future<void> setPower(bool enabled) async {
    await _writeCommand({'power': enabled});
  }

  Future<void> setTargetTemp(double targetTemp) async {
    final rounded = double.parse(targetTemp.toStringAsFixed(1));
    await _writeCommand({'targetTemp': rounded});
  }

  Future<void> _writeCommand(Map<String, dynamic> payload) async {
    final cmdChar = _commandChar;
    if (!_isConnected || cmdChar == null) {
      throw Exception('BLE is not connected.');
    }
    final bytes = utf8.encode(jsonEncode(payload));
    await cmdChar.write(bytes, withoutResponse: false);
  }

  void _cleanupSubscriptions() {
    _notifySub?.cancel();
    _notifySub = null;
    _connSub?.cancel();
    _connSub = null;
    _telemetryChar = null;
    _commandChar = null;
  }

  Future<void> disconnect({bool silent = false}) async {
    _isConnected = false;
    _cleanupSubscriptions();
    try {
      await _device?.disconnect();
    } catch (_) {}
    _device = null;
    if (!silent) {
      onDisconnected?.call('Disconnected by user');
    }
  }
}
