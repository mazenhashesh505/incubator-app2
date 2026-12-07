import 'package:flutter/material.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';

import 'lab_card.dart';

class PowerControlCard extends StatelessWidget {
  final bool isPowerOn;
  final bool isConnected;
  final ValueChanged<bool> onChanged;

  const PowerControlCard({
    super.key,
    required this.isPowerOn,
    required this.isConnected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final accent = isPowerOn ? LabColors.emeraldOk : theme.colorScheme.primary;

    return LabCard(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: isPowerOn
              ? LinearGradient(
                  colors: [
                    LabColors.emeraldOk.withAlpha(36),
                    Colors.transparent,
                  ],
                  begin: AlignmentDirectional.centerStart,
                  end: AlignmentDirectional.centerEnd,
                )
              : null,
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withAlpha(isPowerOn ? 51 : 26),
                border: Border.all(
                  color: accent.withAlpha(isPowerOn ? 204 : 77),
                  width: 1.8,
                ),
              ),
              child: Icon(
                Icons.power_settings_new_rounded,
                color: accent,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.masterPower,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    isPowerOn ? strings.systemActive : strings.systemStandby,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: isPowerOn
                          ? LabColors.emeraldOk
                          : theme.textTheme.bodySmall?.color,
                      fontWeight:
                          isPowerOn ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: isConnected ? () => onChanged(!isPowerOn) : null,
              style: FilledButton.styleFrom(
                backgroundColor:
                    isPowerOn ? LabColors.emeraldOk : LabColors.darkSurfaceAlt,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                isPowerOn ? strings.turnOn : strings.turnOff,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
