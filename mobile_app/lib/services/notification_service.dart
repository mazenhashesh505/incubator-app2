import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  DateTime? _lastOverheatSent;
  DateTime? _lastSensorFaultSent;

  static const Duration _cooldown = Duration(seconds: 60);

  Future<void> init() async {
    if (_initialized) return;

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    await _plugin.initialize(initSettings);

    if (Platform.isAndroid) {
      await Permission.notification.request();
    }

    _initialized = true;
  }

  Future<void> notifyOverheat({
    required String title,
    required String body,
  }) async {
    final now = DateTime.now();
    if (_lastOverheatSent != null &&
        now.difference(_lastOverheatSent!) < _cooldown) {
      return;
    }
    _lastOverheatSent = now;
    await _show(id: 1001, title: title, body: body);
  }

  void clearOverheatCooldown() {
    _lastOverheatSent = null;
  }

  Future<void> notifySensorDisconnected({
    required String title,
    required String body,
  }) async {
    final now = DateTime.now();
    if (_lastSensorFaultSent != null &&
        now.difference(_lastSensorFaultSent!) < _cooldown) {
      return;
    }
    _lastSensorFaultSent = now;
    await _show(id: 1002, title: title, body: body);
  }

  void clearSensorFaultCooldown() {
    _lastSensorFaultSent = null;
  }

  Future<void> _show({
    required int id,
    required String title,
    required String body,
  }) async {
    if (!_initialized) return;

    const androidDetails = AndroidNotificationDetails(
      'incubator_critical_alerts',
      'Incubator Safety Alerts',
      channelDescription:
          'Critical thermal overheat and DHT22 sensor disconnect alerts.',
      importance: Importance.max,
      priority: Priority.high,
      enableVibration: true,
    );

    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    await _plugin.show(
      id,
      title,
      body,
      const NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
      ),
    );
  }
}
