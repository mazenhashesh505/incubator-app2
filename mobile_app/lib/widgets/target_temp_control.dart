import 'package:flutter/material.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../models/incubator_state.dart';

import 'lab_card.dart';

class TargetTempControl extends StatelessWidget {
  final double pendingTarget;
  final double activeTarget;
  final bool hasPendingChange;
  final ValueChanged<double> onSliderChanged;
  final ValueChanged<double> onStep;
  final VoidCallback onCommit;

  const TargetTempControl({
    super.key,
    required this.pendingTarget,
    required this.activeTarget,
    required this.hasPendingChange,
    required this.onSliderChanged,
    required this.onStep,
    required this.onCommit,
  });

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return LabCard(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.tune_rounded, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    strings.temperatureControl,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: (hasPendingChange
                            ? LabColors.heatingAmber
                            : LabColors.emeraldOk)
                        .withAlpha(36),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    hasPendingChange
                        ? strings.targetPending
                        : strings.targetSynced,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: hasPendingChange
                          ? LabColors.heatingAmber
                          : LabColors.emeraldOk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Stepper Row: -0.1°C | Big Readout | +0.1°C
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _StepButton(
                  icon: Icons.remove_rounded,
                  label: '-0.1',
                  enabled: pendingTarget > IncubatorConstants.minTargetTemp,
                  onTap: () => onStep(-IncubatorConstants.tempStep),
                ),
                Column(
                  children: [
                    Text(
                      '${pendingTarget.toStringAsFixed(1)}°C',
                      textDirection: TextDirection.ltr,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.primary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      strings.rangeHint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isDark
                            ? LabColors.darkTextSecondary
                            : LabColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
                _StepButton(
                  icon: Icons.add_rounded,
                  label: '+0.1',
                  enabled: pendingTarget < IncubatorConstants.maxTargetTemp,
                  onTap: () => onStep(IncubatorConstants.tempStep),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Slider (25.0°C to 45.0°C in 0.1°C steps => 200 divisions)
            Slider(
              value: pendingTarget.clamp(
                IncubatorConstants.minTargetTemp,
                IncubatorConstants.maxTargetTemp,
              ),
              min: IncubatorConstants.minTargetTemp,
              max: IncubatorConstants.maxTargetTemp,
              divisions: 200,
              label: '${pendingTarget.toStringAsFixed(1)}°C',
              onChanged: onSliderChanged,
            ),

            const SizedBox(height: 8),

            Row(
              children: [
                OutlinedButton(
                  onPressed: () =>
                      onSliderChanged(IncubatorConstants.defaultTargetTemp),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                  ),
                  child: Text(strings.preset37),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onCommit,
                    style: FilledButton.styleFrom(
                      backgroundColor: hasPendingChange
                          ? LabColors.heatingAmber
                          : theme.colorScheme.primary,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.send_rounded, size: 18),
                    label: Text(
                      strings.setTarget,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  const _StepButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: enabled ? onTap : null,
      child: Container(
        width: 62,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? LabColors.darkSurfaceAlt : LabColors.lightSurfaceAlt,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? LabColors.darkBorder : LabColors.lightBorder,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 20,
              color: enabled
                  ? theme.colorScheme.primary
                  : theme.disabledColor,
            ),
            Text(
              label,
              textDirection: TextDirection.ltr,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
