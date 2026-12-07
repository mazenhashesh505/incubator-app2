import 'package:flutter/material.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../models/incubator_state.dart';

class AlertBanner extends StatelessWidget {
  final IncubatorTelemetry telemetry;

  const AlertBanner({super.key, required this.telemetry});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final hasOverheat = telemetry.overheat;
    final hasSensorFault = !telemetry.sensorOk;

    if (!hasOverheat && !hasSensorFault) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        if (hasOverheat)
          _WarningCard(
            icon: Icons.local_fire_department_rounded,
            title: strings.overheatAlertTitle,
            message: strings.overheatAlertBody(
              telemetry.temperature,
              telemetry.targetTemp,
            ),
          ),
        if (hasOverheat && hasSensorFault) const SizedBox(height: 10),
        if (hasSensorFault)
          _WarningCard(
            icon: Icons.sensors_off_rounded,
            title: strings.sensorFaultTitle,
            message: strings.sensorFaultBody,
          ),
      ],
    );
  }
}

class _WarningCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _WarningCard({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: LabColors.alertRed.withAlpha(36),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: LabColors.alertRed, width: 1.4),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: LabColors.alertRed.withAlpha(51),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: LabColors.alertRed, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: LabColors.alertRed,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
