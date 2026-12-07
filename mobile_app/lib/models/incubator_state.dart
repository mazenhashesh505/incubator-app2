enum ConnectionMode { wifi, ble }

enum LinkStatus { disconnected, connecting, connected, reconnecting }

enum HeaterStatus { heating, idle }

class IncubatorConstants {
  static const double minTargetTemp = 25.0;
  static const double maxTargetTemp = 45.0;
  static const double defaultTargetTemp = 37.0;
  static const double tempStep = 0.1;
  static const double overheatOffset = 1.5;

  static const String defaultHost = 'incubator.local';
  static const int httpPort = 80;
  static const int wsPort = 81;

  // BLE Identifiers matching XIAO-ESP32S3 firmware
  static const String bleDeviceName = 'SmartIncubator-S3';
  static const String bleServiceUuid = '4fafc201-1fb5-459e-8fcc-c5c9c331914b';
  static const String bleTelemetryCharUuid = 'beb5483e-36e1-4688-b7f5-ea07361b26a8';
  static const String bleCommandCharUuid = 'cba1d466-344c-4be3-ab3f-189f80dd7518';

  static const Duration chartWindow = Duration(minutes: 30);
}

class TempDataPoint {
  final DateTime timestamp;
  final double temperature;
  final double humidity;

  const TempDataPoint({
    required this.timestamp,
    required this.temperature,
    required this.humidity,
  });
}

class DiscoveredDevice {
  final String id;
  final String name;
  final String address;
  final ConnectionMode mode;
  final int? rssi;

  const DiscoveredDevice({
    required this.id,
    required this.name,
    required this.address,
    required this.mode,
    this.rssi,
  });
}

class IncubatorTelemetry {
  final bool power;
  final double temperature;
  final double humidity;
  final double targetTemp;
  final HeaterStatus heaterStatus;
  final bool sensorOk;
  final bool overheat;
  final int uptimeSec;
  final int wifiRssi;
  final String ip;

  const IncubatorTelemetry({
    required this.power,
    required this.temperature,
    required this.humidity,
    required this.targetTemp,
    required this.heaterStatus,
    required this.sensorOk,
    required this.overheat,
    this.uptimeSec = 0,
    this.wifiRssi = 0,
    this.ip = '',
  });

  factory IncubatorTelemetry.initial() => const IncubatorTelemetry(
        power: false,
        temperature: 25.0,
        humidity: 50.0,
        targetTemp: IncubatorConstants.defaultTargetTemp,
        heaterStatus: HeaterStatus.idle,
        sensorOk: true,
        overheat: false,
      );

  factory IncubatorTelemetry.fromJson(Map<String, dynamic> json) {
    final bool powerOn = json['power'] == true;
    final double temp = (json['temperature'] as num?)?.toDouble() ?? 0.0;
    final double hum = (json['humidity'] as num?)?.toDouble() ?? 0.0;
    final double target = (json['targetTemp'] as num?)?.toDouble() ??
        IncubatorConstants.defaultTargetTemp;
    final bool heaterOn = json['heaterOn'] == true ||
        (json['heaterState']?.toString().toUpperCase() == 'HEATING');
    final bool ok = json['sensorOk'] ?? true;
    final bool isOverheat = (json['overheat'] == true) ||
        (ok && temp >= (target + IncubatorConstants.overheatOffset));

    return IncubatorTelemetry(
      power: powerOn,
      temperature: temp,
      humidity: hum,
      targetTemp: target.clamp(
        IncubatorConstants.minTargetTemp,
        IncubatorConstants.maxTargetTemp,
      ),
      heaterStatus: heaterOn ? HeaterStatus.heating : HeaterStatus.idle,
      sensorOk: ok,
      overheat: isOverheat,
      uptimeSec: (json['uptimeSec'] as num?)?.toInt() ?? 0,
      wifiRssi: (json['wifiRssi'] as num?)?.toInt() ?? 0,
      ip: json['ip']?.toString() ?? '',
    );
  }

  IncubatorTelemetry copyWith({
    bool? power,
    double? temperature,
    double? humidity,
    double? targetTemp,
    HeaterStatus? heaterStatus,
    bool? sensorOk,
    bool? overheat,
    int? uptimeSec,
    int? wifiRssi,
    String? ip,
  }) {
    return IncubatorTelemetry(
      power: power ?? this.power,
      temperature: temperature ?? this.temperature,
      humidity: humidity ?? this.humidity,
      targetTemp: targetTemp ?? this.targetTemp,
      heaterStatus: heaterStatus ?? this.heaterStatus,
      sensorOk: sensorOk ?? this.sensorOk,
      overheat: overheat ?? this.overheat,
      uptimeSec: uptimeSec ?? this.uptimeSec,
      wifiRssi: wifiRssi ?? this.wifiRssi,
      ip: ip ?? this.ip,
    );
  }
}
