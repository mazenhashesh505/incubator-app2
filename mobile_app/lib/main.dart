import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/l10n/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'providers/incubator_provider.dart';
import 'screens/dashboard_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final provider = IncubatorProvider();
  await provider.initialize();

  runApp(
    ChangeNotifierProvider<IncubatorProvider>.value(
      value: provider,
      child: const SmartIncubatorApp(),
    ),
  );
}

class SmartIncubatorApp extends StatelessWidget {
  const SmartIncubatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<IncubatorProvider>();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart Bacteria Incubator',
      themeMode: provider.themeMode,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      locale: provider.locale,
      supportedLocales: const [
        Locale('ar'),
        Locale('en'),
      ],
      localizationsDelegates: const [
        AppStringsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const DashboardScreen(),
    );
  }
}
