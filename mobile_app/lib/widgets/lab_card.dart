import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

class LabCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const LabCard({super.key, required this.child, this.padding});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? LabColors.darkSurface : LabColors.lightSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? LabColors.darkBorder : LabColors.lightBorder,
        ),
      ),
      child: padding != null
          ? Padding(padding: padding!, child: child)
          : child,
    );
  }
}
