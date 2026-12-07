import 'package:flutter/material.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../models/incubator_state.dart';

import 'lab_card.dart';

class HumidityAndHeaterCards extends StatelessWidget {
  final IncubatorTelemetry telemetry;

  const HumidityAndHeaterCards({super.key, required this.telemetry});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isHeating = telemetry.heaterStatus == HeaterStatus.heating;

    final heaterColor =
        isHeating ? LabColors.heatingAmber : LabColors.emeraldOk;

    return Row(
      children: [
        // Current Humidity (%) Card
        Expanded(
          child: LabCard(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.water_drop_rounded,
                        color: LabColors.humidityBlue,
                        size: 20,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          strings.currentHumidity,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    telemetry.sensorOk
                        ? '${telemetry.humidity.toStringAsFixed(1)}%'
                        : '--.-%',
                    textDirection: TextDirection.ltr,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: telemetry.sensorOk
                          ? (telemetry.humidity / 100.0).clamp(0.0, 1.0)
                          : 0.0,
                      minHeight: 7,
                      backgroundColor: isDark
                          ? LabColors.darkSurfaceAlt
                          : LabColors.lightSurfaceAlt,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        LabColors.humidityBlue,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    strings.humidityOptimal,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: isDark
                          ? LabColors.darkTextSecondary
                          : LabColors.lightTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),

        // Heater Status Badge Card
        Expanded(
          child: LabCard(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: heaterColor.withAlpha(isHeating ? 31 : 15),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        isHeating
                            ? Icons.whatshot_rounded
                            : Icons.verified_rounded,
                        color: heaterColor,
                        size: 20,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          strings.heaterStatus,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: heaterColor.withAlpha(51),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: heaterColor.withAlpha(166),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: heaterColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            isHeating
                                ? strings.heaterHeating
                                : strings.heaterIdle,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: heaterColor,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isHeating
                        ? strings.heaterHeatingSub
                        : strings.heaterIdleSub,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: isDark
                          ? LabColors.darkTextSecondary
                          : LabColors.lightTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
