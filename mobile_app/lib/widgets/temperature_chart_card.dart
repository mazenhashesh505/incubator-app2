import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../models/incubator_state.dart';

import 'lab_card.dart';

class TemperatureChartCard extends StatelessWidget {
  final List<TempDataPoint> history;
  final double targetTemp;

  const TemperatureChartCard({
    super.key,
    required this.history,
    required this.targetTemp,
  });

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final now = DateTime.now();
    final spots = <FlSpot>[];
    for (final pt in history) {
      final minsAgo = now.difference(pt.timestamp).inSeconds / 60.0;
      final x = (30.0 - minsAgo).clamp(0.0, 30.0);
      spots.add(FlSpot(x, pt.temperature));
    }

    double minY = targetTemp - 3.0;
    double maxY = targetTemp + 3.0;
    for (final s in spots) {
      if (s.y < minY + 0.5) minY = s.y - 1.0;
      if (s.y > maxY - 0.5) maxY = s.y + 1.0;
    }
    minY = (minY.floorToDouble()).clamp(15.0, 44.0);
    maxY = (maxY.ceilToDouble()).clamp(minY + 4.0, 52.0);

    final overheatY = targetTemp + IncubatorConstants.overheatOffset;

    return LabCard(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.show_chart_rounded, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    strings.stabilityChart,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                _LegendItem(
                  color: theme.colorScheme.primary,
                  label: strings.currentTemperature,
                ),
                _LegendItem(
                  color: LabColors.emeraldOk,
                  label: '${strings.targetLabel} (${targetTemp.toStringAsFixed(1)}°C)',
                  dashed: true,
                ),
                _LegendItem(
                  color: LabColors.alertRed,
                  label: strings.overheatLine,
                  dashed: true,
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 210,
              child: spots.length < 2
                  ? Center(
                      child: Text(
                        strings.chartEmpty,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: isDark
                              ? LabColors.darkTextSecondary
                              : LabColors.lightTextSecondary,
                        ),
                      ),
                    )
                  : Directionality(
                      textDirection: TextDirection.ltr,
                      child: LineChart(
                        LineChartData(
                          minX: 0,
                          maxX: 30,
                          minY: minY,
                          maxY: maxY,
                          clipData: const FlClipData.all(),
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: true,
                            horizontalInterval: 1.0,
                            verticalInterval: 5.0,
                            getDrawingHorizontalLine: (_) => FlLine(
                              color: (isDark
                                      ? LabColors.darkBorder
                                      : LabColors.lightBorder)
                                  .withAlpha(179),
                              strokeWidth: 1,
                            ),
                            getDrawingVerticalLine: (_) => FlLine(
                              color: (isDark
                                      ? LabColors.darkBorder
                                      : LabColors.lightBorder)
                                  .withAlpha(102),
                              strokeWidth: 1,
                            ),
                          ),
                          borderData: FlBorderData(
                            show: true,
                            border: Border.all(
                              color: isDark
                                  ? LabColors.darkBorder
                                  : LabColors.lightBorder,
                            ),
                          ),
                          extraLinesData: ExtraLinesData(
                            horizontalLines: [
                              HorizontalLine(
                                y: targetTemp,
                                color: LabColors.emeraldOk,
                                strokeWidth: 1.6,
                                dashArray: [6, 4],
                              ),
                              HorizontalLine(
                                y: overheatY,
                                color: LabColors.alertRed.withAlpha(204),
                                strokeWidth: 1.4,
                                dashArray: [4, 4],
                              ),
                            ],
                          ),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 38,
                                interval: 2.0,
                                getTitlesWidget: (val, _) => Text(
                                  '${val.toInt()}°',
                                  style: theme.textTheme.labelSmall,
                                ),
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                interval: 10,
                                getTitlesWidget: (val, _) {
                                  if (val == 0) {
                                    return Text('-30${strings.minutesAgo}',
                                        style: theme.textTheme.labelSmall);
                                  }
                                  if (val == 15 || val == 10 || val == 20) {
                                    return Text(
                                      '-${(30 - val).toInt()}${strings.minutesAgo}',
                                      style: theme.textTheme.labelSmall,
                                    );
                                  }
                                  if (val == 30) {
                                    return Text(strings.nowLabel,
                                        style: theme.textTheme.labelSmall);
                                  }
                                  return const SizedBox.shrink();
                                },
                              ),
                            ),
                          ),
                          lineTouchData: LineTouchData(
                            touchTooltipData: LineTouchTooltipData(
                              getTooltipItems: (touchedSpots) {
                                return touchedSpots.map((barSpot) {
                                  final minsAgo = (30 - barSpot.x).round();
                                  return LineTooltipItem(
                                    '${barSpot.y.toStringAsFixed(1)}°C\n-${minsAgo}m',
                                    const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  );
                                }).toList();
                              },
                            ),
                          ),
                          lineBarsData: [
                            LineChartBarData(
                              spots: spots,
                              isCurved: true,
                              curveSmoothness: 0.25,
                              color: theme.colorScheme.primary,
                              barWidth: 2.8,
                              dotData: const FlDotData(show: false),
                              belowBarData: BarAreaData(
                                show: true,
                                gradient: LinearGradient(
                                  colors: [
                                    theme.colorScheme.primary
                                        .withAlpha(71),
                                    theme.colorScheme.primary
                                        .withAlpha(0),
                                  ],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final bool dashed;

  const _LegendItem({
    required this.color,
    required this.label,
    this.dashed = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 3,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall,
        ),
      ],
    );
  }
}
