import 'package:flutter/material.dart';

import 'package:stockcheck_mobile/core/theme/app_palette.dart';

/// Neutral round icon holder. Pass [color] only when the icon carries meaning.
class IconContainer extends StatelessWidget {
  const IconContainer({
    super.key,
    required this.icon,
    this.color,
    this.size = 40,
    this.iconSize = 20,
  });

  final IconData icon;
  final Color? color;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = color ?? p.textPrimary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color == null ? p.surfaceElevated : color!.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: iconSize, color: c),
    );
  }
}
