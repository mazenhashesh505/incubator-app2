import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../providers/incubator_provider.dart';
import '../widgets/alert_banner.dart';
import '../widgets/connection_header.dart';
import '../widgets/humidity_and_heater_cards.dart';
import '../widgets/lab_card.dart';
import '../widgets/power_control_card.dart';
import '../widgets/target_temp_control.dart';
import '../widgets/temperature_chart_card.dart';
import '../widgets/temperature_gauge_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<IncubatorProvider>();
    final strings = AppStrings.of(context);
    final telemetry = provider.telemetry;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                const ConnectionHeader(),
                const SizedBox(height: 14),

                if (provider.isConnected) ...[
                  AlertBanner(telemetry: telemetry),
                  if (telemetry.overheat || !telemetry.sensorOk)
                    const SizedBox(height: 14),
                  PowerControlCard(
                    isPowerOn: telemetry.power,
                    isConnected: provider.isConnected,
                    onChanged: provider.toggleMasterPower,
                  ),
                  const SizedBox(height: 14),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    child: telemetry.power
                        ? _ActiveDashboard(provider: provider)
                        : _StandbyCard(
                            key: const ValueKey('standby'),
                            icon: Icons.bedtime_rounded,
                            title: strings.standbyTitle,
                            subtitle: strings.standbySubtitle,
                          ),
                  ),
                ] else ...[
                  _StandbyCard(
                    key: const ValueKey('disconnected'),
                    icon: Icons.wifi_tethering_off_rounded,
                    title: strings.connectPromptTitle,
                    subtitle: strings.connectPromptSubtitle,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActiveDashboard extends StatelessWidget {
  final IncubatorProvider provider;

  const _ActiveDashboard({required this.provider});

  @override
  Widget build(BuildContext context) {
    final telemetry = provider.telemetry;
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      key: const ValueKey('active_dashboard'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TemperatureGaugeCard(telemetry: telemetry),
        const SizedBox(height: 14),
        HumidityAndHeaterCards(telemetry: telemetry),
        const SizedBox(height: 14),
        TargetTempControl(
          pendingTarget: provider.pendingTargetTemp,
          activeTarget: telemetry.targetTemp,
          hasPendingChange: provider.hasPendingTargetChange,
          onSliderChanged: provider.updateLocalTargetTemp,
          onStep: provider.stepLocalTargetTemp,
          onCommit: provider.commitTargetTemp,
        ),
        const SizedBox(height: 14),
        TemperatureChartCard(
          history: provider.history,
          targetTemp: telemetry.targetTemp,
        ),
        const SizedBox(height: 14),
        // Subtle laboratory diagnostics footer
        LabCard(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 16,
              runSpacing: 8,
              children: [
                if (telemetry.ip.isNotEmpty)
                  _DiagChip(
                    icon: Icons.dns_outlined,
                    label: telemetry.ip,
                    isDark: isDark,
                  ),
                if (telemetry.wifiRssi != 0)
                  _DiagChip(
                    icon: Icons.signal_wifi_4_bar_rounded,
                    label: '${strings.rssiLabel}: ${telemetry.wifiRssi} dBm',
                    isDark: isDark,
                  ),
                _DiagChip(
                  icon: Icons.timer_outlined,
                  label:
                      '${strings.uptimeLabel}: ${_formatUptime(telemetry.uptimeSec)}',
                  isDark: isDark,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _formatUptime(int seconds) {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    final s = seconds % 60;
    if (h > 0) return '${h}h ${m}m';
    if (m > 0) return '${m}m ${s}s';
    return '${s}s';
  }
}

class _DiagChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isDark;

  const _DiagChip({
    required this.icon,
    required this.label,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final color =
        isDark ? LabColors.darkTextSecondary : LabColors.lightTextSecondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 6),
        Text(
          label,
          textDirection: TextDirection.ltr,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color),
        ),
      ],
    );
  }
}

class _StandbyCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _StandbyCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return LabCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 38),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.primary.withAlpha(31),
              ),
              child: Icon(
                icon,
                size: 36,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isDark
                    ? LabColors.darkTextSecondary
                    : LabColors.lightTextSecondary,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
