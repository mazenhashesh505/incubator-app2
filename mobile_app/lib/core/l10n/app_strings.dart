import 'package:flutter/material.dart';

class AppStrings {
  final Locale locale;

  const AppStrings(this.locale);

  bool get isArabic => locale.languageCode == 'ar';

  static AppStrings of(BuildContext context) {
    return Localizations.of<AppStrings>(context, AppStrings) ??
        const AppStrings(Locale('ar'));
  }

  String _t(String ar, String en) => isArabic ? ar : en;

  String get appTitle => _t('حاضنة البكتيريا الذكية', 'Smart Bacteria Incubator');
  String get labSubtitle => _t('نظام مراقبة وتحكم مخبري • XIAO-ESP32S3', 'Laboratory Control System • XIAO-ESP32S3');

  // Connection Header & Modal
  String get wifi => _t('واي فاي (Wi-Fi)', 'Wi-Fi');
  String get ble => _t('بلوتوث (BLE)', 'Bluetooth (BLE)');
  String get connected => _t('متصل', 'Connected');
  String get connecting => _t('جاري الاتصال...', 'Connecting...');
  String get reconnecting => _t('إعادة اتصال تلقائي...', 'Auto-reconnecting...');
  String get disconnected => _t('غير متصل', 'Disconnected');
  String get connectionSettings => _t('إعدادات الاتصال', 'Connection Setup');
  String get ipOrHostLabel => _t('عنوان IP أو نطاق mDNS', 'ESP32 IP Address or mDNS');
  String get ipOrHostHint => 'incubator.local / 192.168.1.50';
  String get scanAndConnect => _t('فحص / اتصال', 'Scan / Connect');
  String get disconnect => _t('قطع الاتصال', 'Disconnect');
  String get scanningDevices => _t('جاري البحث عن أجهزة الحاضنة...', 'Scanning for incubator devices...');
  String get discoveredDevices => _t('الأجهزة المكتشفة', 'Discovered Devices');
  String get noDevicesFound => _t('لم يتم العثور على أجهزة. تأكد من تشغيل XIAO-ESP32S3.', 'No devices found. Ensure XIAO-ESP32S3 is powered on.');
  String get autoReconnect => _t('إعادة الاتصال التلقائي', 'Auto-Reconnect');
  String get autoReconnectDesc => _t('محاولة استعادة الاتصال تلقائياً عند الانقطاع', 'Automatically restore link if connection drops');
  String get useMdnsDefault => _t('استخدام incubator.local', 'Use incubator.local');
  String get demoMode => _t('وضع المعاينة التجريبي', 'Demo Simulation Mode');
  String get demoModeActive => _t('وضع المحاكاة نشط', 'Simulation Active');

  // Master Power Switch & Standby
  String get masterPower => _t('التشغيل الرئيسي للحاضنة', 'Master Incubation Power');
  String get systemActive => _t('النظام نشط • جاري تنظيم الحرارة', 'ACTIVE • Thermal Regulation Running');
  String get systemStandby => _t('وضع الاستعداد • السخان والمروحة متوقفان', 'STANDBY • Heater & Fan Off');
  String get turnOn => _t('تشغيل', 'ON');
  String get turnOff => _t('إيقاف', 'OFF');
  String get standbyTitle => _t('الحاضنة في وضع الاستعداد', 'Incubator in Standby Mode');
  String get standbySubtitle => _t(
        'قم بتشغيل مفتاح الطاقة الرئيسي لبدء تنظيم درجة الحرارة واستقبال القراءات المباشرة.',
        'Turn ON the Master Power Switch to start thermal regulation and stream live sensor telemetry.',
      );
  String get connectPromptTitle => _t('بانتظار الاتصال بالحاضنة', 'Awaiting Incubator Connection');
  String get connectPromptSubtitle => _t(
        'أدخل عنوان IP أو اضغط "فحص / اتصال" للربط عبر Wi-Fi أو Bluetooth (BLE).',
        'Enter the ESP32 IP / incubator.local or tap Scan / Connect via Wi-Fi or Bluetooth (BLE).',
      );

  // Live Gauges & Cards
  String get currentTemperature => _t('درجة الحرارة الحالية', 'Current Temperature');
  String get targetLabel => _t('الهدف', 'Target');
  String get currentHumidity => _t('الرطوبة النسبية', 'Current Humidity');
  String get humidityOptimal => _t('مراقبة مستمرة', 'Continuous Monitor');
  String get heaterStatus => _t('حالة السخان والمروحة', 'Heater & Fan Status');
  String get heaterHeating => _t('قيد التسخين (HEATING)', 'HEATING');
  String get heaterIdle => _t('مستقر (IDLE)', 'IDLE');
  String get heaterHeatingSub => _t('الترانزستور MOSFET نشط', 'IRF1407 MOSFET Active');
  String get heaterIdleSub => _t('تم الوصول لدرجة الهدف', 'Target Reached');

  // Target Temperature Control
  String get temperatureControl => _t('التحكم بدرجة الحرارة المستهدفة', 'Target Temperature Control');
  String get rangeHint => _t('النطاق: 25.0°C – 45.0°C (خطوة 0.1°C)', 'Range: 25.0°C – 45.0°C (Step 0.1°C)');
  String get setTarget => _t('تعيين الهدف', 'Set Target');
  String get targetSynced => _t('متزامن مع ESP32', 'Synced with ESP32');
  String get targetPending => _t('تغيير غير محفوظ', 'Unsaved Change');
  String get preset37 => _t('37.0°C قياسي', '37.0°C Standard');

  // Real-time Chart
  String get stabilityChart => _t('استقرار الحرارة (آخر 30 دقيقة)', 'Temperature Stability (Last 30 Min)');
  String get chartEmpty => _t('بانتظار تجميع بيانات الرسم البياني...', 'Collecting telemetry points for chart...');
  String get minutesAgo => _t('دقيقة', 'm');
  String get nowLabel => _t('الآن', 'Now');
  String get overheatLine => _t('حد الإنذار (+1.5°C)', 'Overheat Limit (+1.5°C)');

  // Alerts & Notifications
  String get overheatAlertTitle => _t('تحذير: ارتفاع مفرط في الحرارة!', 'OVERHEAT WARNING!');
  String overheatAlertBody(double current, double target) => _t(
        'الحرارة الحالية (${current.toStringAsFixed(1)}°C) تجاوزت الحد المسموح (${(target + 1.5).toStringAsFixed(1)}°C). تم فصل السخان تلقائياً.',
        'Current temp (${current.toStringAsFixed(1)}°C) exceeded Target + 1.5°C (${(target + 1.5).toStringAsFixed(1)}°C). Heater locked OFF.',
      );

  String get sensorFaultTitle => _t('تنبيه: انقطاع مستشعر DHT22!', 'SENSOR DISCONNECTED!');
  String get sensorFaultBody => _t(
        'تعذر قراءة مستشعر DHT22 على المنفذ D1. تم إيقاف التسخين كإجراء أمان.',
        'Unable to read DHT22 sensor on pin D1. Heater locked OFF for safety.',
      );

  // Meta / Footer
  String get rssiLabel => _t('إشارة Wi-Fi', 'Wi-Fi Signal');
  String get uptimeLabel => _t('مدة التشغيل', 'Uptime');
  String get languageLabel => _t('اللغة', 'Language');
  String get themeLabel => _t('المظهر', 'Theme');
}

class AppStringsDelegate extends LocalizationsDelegate<AppStrings> {
  const AppStringsDelegate();

  @override
  bool isSupported(Locale locale) => ['en', 'ar'].contains(locale.languageCode);

  @override
  Future<AppStrings> load(Locale locale) async => AppStrings(locale);

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppStrings> old) => false;
}
