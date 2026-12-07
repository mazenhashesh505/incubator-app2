import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_incubator/core/l10n/app_strings.dart';
import 'package:smart_incubator/core/theme/app_theme.dart';
import 'package:smart_incubator/models/incubator_state.dart';
import 'package:smart_incubator/providers/incubator_provider.dart';
import 'package:smart_incubator/screens/dashboard_screen.dart';

void main() {
  group('IncubatorTelemetry JSON parsing & safety flags', () {
    test('parses normal HEATING payload accurately', () {
      final telemetry = IncubatorTelemetry.fromJson({
        'power': true,
        'temperature': 36.7,
        'humidity': 53.2,
        'targetTemp': 37.0,
        'heaterState': 'HEATING',
        'heaterOn': true,
        'sensorOk': true,
        'overheat': false,
        'uptimeSec': 120,
        'wifiRssi': -52,
        'ip': '192.168.1.42',
      });

      expect(telemetry.power, isTrue);
      expect(telemetry.temperature, 36.7);
      expect(telemetry.humidity, 53.2);
      expect(telemetry.targetTemp, 37.0);
      expect(telemetry.heaterStatus, HeaterStatus.heating);
      expect(telemetry.sensorOk, isTrue);
      expect(telemetry.overheat, isFalse);
    });

    test('triggers overheat flag when temp >= target + 1.5C', () {
      final telemetry = IncubatorTelemetry.fromJson({
        'power': true,
        'temperature': 38.5,
        'humidity': 49.0,
        'targetTemp': 37.0,
        'heaterOn': false,
        'sensorOk': true,
      });

      expect(telemetry.overheat, isTrue);
    });

    test('clamps out-of-range targetTemp to [25.0, 45.0]', () {
      final low = IncubatorTelemetry.fromJson({'targetTemp': 10.0});
      final high = IncubatorTelemetry.fromJson({'targetTemp': 60.0});

      expect(low.targetTemp, 25.0);
      expect(high.targetTemp, 45.0);
    });
  });

  group('DashboardScreen UI state transitions', () {
    testWidgets('shows standby prompt when disconnected and hides active gauges',
        (tester) async {
      final provider = IncubatorProvider();

      await tester.pumpWidget(
        ChangeNotifierProvider<IncubatorProvider>.value(
          value: provider,
          child: MaterialApp(
            theme: AppTheme.dark(),
            locale: const Locale('en'),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              AppStringsDelegate(),
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const DashboardScreen(),
          ),
        ),
      );

      expect(find.text('Awaiting Incubator Connection'), findsOneWidget);
      expect(find.text('Current Temperature'), findsNothing);
    });

    testWidgets('demo mode turns ON dashboard and displays active controls',
        (tester) async {
      final provider = IncubatorProvider();
      await provider.startDemoMode();

      await tester.pumpWidget(
        ChangeNotifierProvider<IncubatorProvider>.value(
          value: provider,
          child: MaterialApp(
            theme: AppTheme.dark(),
            locale: const Locale('en'),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              AppStringsDelegate(),
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const DashboardScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Current Temperature'), findsOneWidget);
      expect(find.text('Current Humidity'), findsOneWidget);
      expect(find.text('Set Target'), findsOneWidget);

      await provider.stopDemoMode();
    });
  });
}
