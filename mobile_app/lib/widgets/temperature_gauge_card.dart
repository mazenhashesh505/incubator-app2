import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../models/incubator_state.dart';

import 'lab_card.dart';

class TemperatureGaugeCard extends StatelessWidget {
  final IncubatorTelemetry telemetry;

  const TemperatureGaugeCard({super.key, required this.telemetry});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final Color thermalColor;
    if (!telemetry.sensorOk || telemetry.overheat) {
      thermalColor = LabColors.alertRed;
    } else if (telemetry.heaterStatus == HeaterStatus.heating) {
      thermalColor = LabColors.heatingAmber;
    } else {
      thermalColor = LabColors.emeraldOk;
    }

    final diff = telemetry.temperature - telemetry.targetTemp;
    final diffPrefix = diff >= 0 ? '+' : '';

    return LabCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.thermostat_rounded, color: thermalColor),
                    const SizedBox(width: 8),
                    Text(
                      strings.currentTemperature,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withAlpha(31),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${strings.targetLabel}: ${telemetry.targetTemp.toStringAsFixed(1)}°C',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(
                begin: telemetry.temperature,
                end: telemetry.temperature,
              ),
              duration: const Duration(milliseconds: 550),
              curve: Curves.easeOutCubic,
              builder: (context, animatedTemp, _) {
                return SizedBox(
                  width: 220,
                  height: 195,
                  child: CustomPaint(
                    painter: _CircularTempGaugePainter(
                      currentTemp: telemetry.sensorOk ? animatedTemp : 20.0,
                      targetTemp: telemetry.targetTemp,
                      minTemp: 20.0,
                      maxTemp: 50.0,
                      activeColor: thermalColor,
                      trackColor: isDark
                          ? LabColors.darkSurfaceAlt
                          : LabColors.lightSurfaceAlt,
                      targetColor: theme.colorScheme.primary,
                    ),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              telemetry.sensorOk
                                  ? '${animatedTemp.toStringAsFixed(1)}°C'
                                  : '--.-°C',
                              textDirection: TextDirection.ltr,
                              style: theme.textTheme.displaySmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            if (telemetry.sensorOk)
                              Text(
                                '$diffPrefix${diff.toStringAsFixed(1)}°C',
                                textDirection: TextDirection.ltr,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: thermalColor,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CircularTempGaugePainter extends CustomPainter {
  final double currentTemp;
  final double targetTemp;
  final double minTemp;
  final double maxTemp;
  final Color activeColor;
  final Color trackColor;
  final Color targetColor;

  _CircularTempGaugePainter({
    required this.currentTemp,
    required this.targetTemp,
    required this.minTemp,
    required this.maxTemp,
    required this.activeColor,
    required this.trackColor,
    required this.targetColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.56);
    final radius = math.min(size.width, size.height) * 0.44;
    const startAngle = math.pi * 0.78;
    const sweepTotal = math.pi * 1.44;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepTotal,
      false,
      trackPaint,
    );

    final progress =
        ((currentTemp - minTemp) / (maxTemp - minTemp)).clamp(0.0, 1.0);
    final activeSweep = sweepTotal * progress;

    final activePaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      activeSweep,
      false,
      activePaint,
    );

    // Draw Target Setpoint marker on arc
    final targetProgress =
        ((targetTemp - minTemp) / (maxTemp - minTemp)).clamp(0.0, 1.0);
    final targetAngle = startAngle + (sweepTotal * targetProgress);
    final markerPos = Offset(
      center.dx + radius * math.cos(targetAngle),
      center.dy + radius * math.sin(targetAngle),
    );

    final markerOuter = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    final markerInner = Paint()
      ..color = targetColor
      ..style = PaintingStyle.fill;

    canvas.drawCircle(markerPos, 7, markerOuter);
    canvas.drawCircle(markerPos, 4.5, markerInner);
  }

  @override
  bool shouldRepaint(covariant _CircularTempGaugePainter oldDelegate) {
    return oldDelegate.currentTemp != currentTemp ||
        oldDelegate.targetTemp != targetTemp ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.trackColor != trackColor;
  }
}
