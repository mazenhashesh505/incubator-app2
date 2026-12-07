import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:multicast_dns/multicast_dns.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../models/incubator_state.dart';

class WifiTransport {
  WebSocketChannel? _wsChannel;
  StreamSubscription? _wsSub;
  Timer? _watchdogTimer;
  String _activeHost = IncubatorConstants.defaultHost;
  bool _isConnected = false;

  void Function(IncubatorTelemetry telemetry)? onTelemetry;
  void Function(List<TempDataPoint> history)? onHistoryLoaded;
  void Function(String reason)? onDisconnected;

  bool get isConnected => _isConnected;
  String get activeHost => _activeHost;

  String normalizeHost(String raw) {
    var cleaned = raw.trim();
    cleaned = cleaned.replaceFirst(RegExp(r'^https?://'), '');
    cleaned = cleaned.replaceFirst(RegExp(r'^wss?://'), '');
    if (cleaned.contains('/')) {
      cleaned = cleaned.split('/').first;
    }
    if (cleaned.contains(':')) {
      cleaned = cleaned.split(':').first;
    }
    return cleaned.isEmpty ? IncubatorConstants.defaultHost : cleaned;
  }

  Future<IncubatorTelemetry> connect(String hostInput) async {
    await disconnect(silent: true);
    _activeHost = normalizeHost(hostInput);

    // 1. Verify HTTP REST endpoint first
    final statusUri = Uri.parse(
      'http://$_activeHost:${IncubatorConstants.httpPort}/api/status',
    );
    final response = await http.get(statusUri).timeout(const Duration(seconds: 5));
    if (response.statusCode != 200) {
      throw HttpException('HTTP ${response.statusCode} from $_activeHost');
    }

    final Map<String, dynamic> statusJson =
        jsonDecode(response.body) as Map<String, dynamic>;
    final telemetry = IncubatorTelemetry.fromJson(statusJson);

    // 2. Fetch 30-min history buffer (best effort)
    unawaited(_fetchHistory());

    // 3. Open WebSocket stream on port 81
    final wsUri = Uri.parse('ws://$_activeHost:${IncubatorConstants.wsPort}/');
    _wsChannel = WebSocketChannel.connect(wsUri);
    await _wsChannel!.ready.timeout(const Duration(seconds: 4));

    _isConnected = true;
    _resetWatchdog();

    _wsSub = _wsChannel!.stream.listen(
      (dynamic data) {
        _resetWatchdog();
        try {
          final map = jsonDecode(data.toString()) as Map<String, dynamic>;
          final parsed = IncubatorTelemetry.fromJson(map);
          onTelemetry?.call(parsed);
        } catch (_) {
          // Ignore malformed frame
        }
      },
      onError: (Object error) {
        _handleDrop('WebSocket error: $error');
      },
      onDone: () {
        _handleDrop('WebSocket closed');
      },
      cancelOnError: true,
    );

    onTelemetry?.call(telemetry);
    return telemetry;
  }

  Future<void> _fetchHistory() async {
    try {
      final uri = Uri.parse(
        'http://$_activeHost:${IncubatorConstants.httpPort}/api/history',
      );
      final resp = await http.get(uri).timeout(const Duration(seconds: 4));
      if (resp.statusCode != 200) return;

      final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
      final List<dynamic> samples = decoded['samples'] as List<dynamic>? ?? [];
      final now = DateTime.now();

      final points = <TempDataPoint>[];
      for (final raw in samples) {
        if (raw is Map<String, dynamic>) {
          final t = (raw['t'] as num?)?.toDouble();
          final h = (raw['h'] as num?)?.toDouble() ?? 50.0;
          final ageSec = (raw['ageSec'] as num?)?.toInt() ?? 0;
          if (t != null) {
            points.add(
              TempDataPoint(
                timestamp: now.subtract(Duration(seconds: ageSec)),
                temperature: t,
                humidity: h,
              ),
            );
          }
        }
      }
      if (points.isNotEmpty) {
        onHistoryLoaded?.call(points);
      }
    } catch (_) {
      // Non-fatal if firmware history buffer is empty or unreachable
    }
  }

  Future<IncubatorTelemetry> setPower(bool enabled) async {
    final uri = Uri.parse(
      'http://$_activeHost:${IncubatorConstants.httpPort}/api/power',
    );
    final resp = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'power': enabled}),
        )
        .timeout(const Duration(seconds: 4));

    if (resp.statusCode != 200) {
      throw HttpException('Failed to set power (${resp.statusCode})');
    }
    return IncubatorTelemetry.fromJson(
      jsonDecode(resp.body) as Map<String, dynamic>,
    );
  }

  Future<IncubatorTelemetry> setTargetTemp(double targetTemp) async {
    final rounded = double.parse(targetTemp.toStringAsFixed(1));
    final uri = Uri.parse(
      'http://$_activeHost:${IncubatorConstants.httpPort}/api/target',
    );
    final resp = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'targetTemp': rounded}),
        )
        .timeout(const Duration(seconds: 4));

    if (resp.statusCode != 200) {
      throw HttpException('Failed to set target (${resp.statusCode})');
    }
    return IncubatorTelemetry.fromJson(
      jsonDecode(resp.body) as Map<String, dynamic>,
    );
  }

  Future<List<DiscoveredDevice>> discoverDevices() async {
    final results = <String, DiscoveredDevice>{};

    // 1. Direct mDNS probe for incubator.local
    try {
      final addrs = await InternetAddress.lookup(IncubatorConstants.defaultHost)
          .timeout(const Duration(seconds: 2));
      for (final addr in addrs) {
        results[addr.address] = DiscoveredDevice(
          id: addr.address,
          name: 'SmartIncubator (mDNS)',
          address: IncubatorConstants.defaultHost,
          mode: ConnectionMode.wifi,
        );
      }
    } catch (_) {
      // mDNS lookup not resolved by OS; proceed to multicast_dns scan
    }

    // 2. mDNS service discovery (_http._tcp.local)
    MDnsClient? client;
    try {
      client = MDnsClient();
      await client.start();

      await for (final ptr in client
          .lookup<PtrResourceRecord>(
            ResourceRecordQuery.serverPointer('_http._tcp.local'),
          )
          .timeout(const Duration(seconds: 3))) {
        if (!ptr.domainName.toLowerCase().contains('incubator')) continue;

        await for (final srv in client
            .lookup<SrvResourceRecord>(
              ResourceRecordQuery.service(ptr.domainName),
            )
            .timeout(const Duration(seconds: 2))) {
          await for (final ip in client
              .lookup<IPAddressResourceRecord>(
                ResourceRecordQuery.addressIPv4(srv.target),
              )
              .timeout(const Duration(seconds: 2))) {
            results[ip.address.address] = DiscoveredDevice(
              id: ip.address.address,
              name: ptr.domainName.split('.').first,
              address: ip.address.address,
              mode: ConnectionMode.wifi,
            );
          }
        }
      }
    } catch (_) {
      // Timeout or unsupported multicast environment
    } finally {
      client?.stop();
    }

    return results.values.toList();
  }

  void _resetWatchdog() {
    _watchdogTimer?.cancel();
    _watchdogTimer = Timer(const Duration(seconds: 9), () {
      _handleDrop('Telemetry stream timed out');
    });
  }

  void _handleDrop(String reason) {
    if (!_isConnected) return;
    _isConnected = false;
    _cleanupSocket();
    onDisconnected?.call(reason);
  }

  void _cleanupSocket() {
    _watchdogTimer?.cancel();
    _watchdogTimer = null;
    _wsSub?.cancel();
    _wsSub = null;
    _wsChannel?.sink.close();
    _wsChannel = null;
  }

  Future<void> disconnect({bool silent = false}) async {
    _isConnected = false;
    _cleanupSocket();
    if (!silent) {
      onDisconnected?.call('Disconnected by user');
    }
  }
}
