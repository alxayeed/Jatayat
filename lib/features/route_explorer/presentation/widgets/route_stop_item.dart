import 'package:flutter/material.dart';

import '../../../../core/styles/app_colors.dart';

class RouteStopItem extends StatelessWidget {
  final String stopName;
  final bool isFirst;
  final bool isLast;
  final bool isSelected;
  final bool isSpecial;
  final bool isTripStart;
  final bool isTripEnd;
  final bool isOfficialCheckpoint;
  final bool isUnofficial;
  final String? badgeText;

  /// Horizontal sway offsets in pixels (relative to the rail center) so
  /// consecutive stops draw a single continuous curved path matching the
  /// route's real geographic shape.
  final double topOffset;
  final double nodeOffset;
  final double bottomOffset;
  final bool topSelected;
  final bool bottomSelected;

  const RouteStopItem({
    super.key,
    required this.stopName,
    this.isFirst = false,
    this.isLast = false,
    this.isSelected = false,
    this.isSpecial = false,
    this.isTripStart = false,
    this.isTripEnd = false,
    this.isOfficialCheckpoint = true,
    this.isUnofficial = false,
    this.badgeText,
    this.topOffset = 0.0,
    this.nodeOffset = 0.0,
    this.bottomOffset = 0.0,
    bool? topSelected,
    bool? bottomSelected,
  })  : topSelected = topSelected ?? isSelected,
        bottomSelected = bottomSelected ?? isSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final Color surfaceBg = theme.colorScheme.surfaceContainerLowest;

    final Color dotColor;
    final Color borderColor;
    final double dotSize;
    final double borderWidth;
    final bool showInnerDot;
    final bool showGlow;

    if (isTripStart) {
      dotColor = AppColors.success;
      borderColor = isUnofficial ? AppColors.accentYellow : Colors.white;
      dotSize = 20.0;
      borderWidth = 2.6;
      showInnerDot = true;
      showGlow = true;
    } else if (isTripEnd) {
      dotColor = const Color(0xFFD93025);
      borderColor = isUnofficial ? AppColors.accentYellow : Colors.white;
      dotSize = 20.0;
      borderWidth = 2.6;
      showInnerDot = true;
      showGlow = true;
    } else if (isUnofficial) {
      dotColor = AppColors.accentYellow;
      borderColor = const Color(0xFF8B6F00);
      dotSize = isSpecial ? 18.0 : 14.0;
      borderWidth = 2.2;
      showInnerDot = false;
      showGlow = isSpecial;
    } else if (isSpecial) {
      dotColor = theme.colorScheme.primary;
      borderColor = Colors.white;
      dotSize = 19.0;
      borderWidth = 2.6;
      showInnerDot = true;
      showGlow = true;
    } else if (isSelected && isOfficialCheckpoint) {
      dotColor = theme.colorScheme.primary;
      borderColor = isDark ? surfaceBg : Colors.white;
      dotSize = 14.0;
      borderWidth = 2.4;
      showInnerDot = false;
      showGlow = false;
    } else if (!isOfficialCheckpoint) {
      dotColor = surfaceBg;
      borderColor = theme.colorScheme.tertiary;
      dotSize = 13.0;
      borderWidth = 2.5;
      showInnerDot = false;
      showGlow = false;
    } else {
      dotColor = surfaceBg;
      borderColor = theme.colorScheme.outline.withValues(alpha: 0.75);
      dotSize = 12.0;
      borderWidth = 2.2;
      showInnerDot = false;
      showGlow = false;
    }

    const railWidth = 56.0;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: railWidth,
            child: CustomPaint(
              painter: _CurvedRouteRailPainter(
                isFirst: isFirst,
                isLast: isLast,
                topOffset: topOffset,
                nodeOffset: nodeOffset,
                bottomOffset: bottomOffset,
                topSelected: topSelected,
                bottomSelected: bottomSelected,
                activeColor: theme.colorScheme.primary,
                inactiveColor: theme.colorScheme.outlineVariant,
                dotColor: dotColor,
                borderColor: borderColor,
                dotSize: dotSize,
                borderWidth: borderWidth,
                showInnerDot: showInnerDot,
                showGlow: showGlow,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12.0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      stopName,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: (isSpecial || isTripStart || isTripEnd)
                            ? FontWeight.w700
                            : (isUnofficial || isOfficialCheckpoint
                                ? FontWeight.w500
                                : FontWeight.normal),
                        color: (isSelected || isTripStart || isTripEnd)
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.outline,
                      ),
                    ),
                  ),
                  if (badgeText != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: isUnofficial
                            ? AppColors.tertiaryFixed
                            : theme.colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(999),
                        border: isUnofficial
                            ? Border.all(
                                color: AppColors.tertiary.withValues(
                                  alpha: 0.45,
                                ),
                                width: 0.8,
                              )
                            : null,
                      ),
                      child: Text(
                        badgeText!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                          color: isUnofficial
                              ? AppColors.onTertiaryFixed
                              : theme.colorScheme.onSurfaceVariant,
                          fontWeight: isUnofficial
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CurvedRouteRailPainter extends CustomPainter {
  final bool isFirst;
  final bool isLast;
  final double topOffset;
  final double nodeOffset;
  final double bottomOffset;
  final bool topSelected;
  final bool bottomSelected;
  final Color activeColor;
  final Color inactiveColor;
  final Color dotColor;
  final Color borderColor;
  final double dotSize;
  final double borderWidth;
  final bool showInnerDot;
  final bool showGlow;

  const _CurvedRouteRailPainter({
    required this.isFirst,
    required this.isLast,
    required this.topOffset,
    required this.nodeOffset,
    required this.bottomOffset,
    required this.topSelected,
    required this.bottomSelected,
    required this.activeColor,
    required this.inactiveColor,
    required this.dotColor,
    required this.borderColor,
    required this.dotSize,
    required this.borderWidth,
    required this.showInnerDot,
    required this.showGlow,
  });

  void _drawCurve(
    Canvas canvas,
    Path path,
    bool selected,
  ) {
    final linePaint = Paint()
      ..color = selected ? activeColor : inactiveColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = selected ? 4.0 : 2.8
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, linePaint);
  }

  void _addCubicHalf(Path path, double x1, double y1, double x2, double y2) {
    final dy = y2 - y1;
    path.cubicTo(x1, y1 + dy * 0.48, x2, y2 - dy * 0.48, x2, y2);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final topX = cx + topOffset;
    final nodeX = cx + nodeOffset;
    final botX = cx + bottomOffset;

    if (!isFirst && !isLast && topSelected == bottomSelected) {
      // Single continuous path eliminates any double-alpha seam at the dot.
      final fullPath = Path()..moveTo(topX, 0);
      _addCubicHalf(fullPath, topX, 0, nodeX, cy);
      _addCubicHalf(fullPath, nodeX, cy, botX, size.height);
      _drawCurve(canvas, fullPath, topSelected);
    } else {
      if (!isFirst) {
        final topPath = Path()..moveTo(topX, 0);
        _addCubicHalf(topPath, topX, 0, nodeX, cy);
        _drawCurve(canvas, topPath, topSelected);
      }
      if (!isLast) {
        final botPath = Path()..moveTo(nodeX, cy);
        _addCubicHalf(botPath, nodeX, cy, botX, size.height);
        _drawCurve(canvas, botPath, bottomSelected);
      }
    }

    final center = Offset(nodeX, cy);
    final radius = dotSize / 2;

    if (showGlow) {
      final glowPaint = Paint()
        ..color = dotColor.withValues(alpha: 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);
      canvas.drawCircle(center, radius + 1.5, glowPaint);
    }

    final fillPaint = Paint()
      ..color = dotColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, fillPaint);

    final strokePaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;
    canvas.drawCircle(center, radius, strokePaint);

    if (showInnerDot) {
      final innerPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, (radius * 0.34).clamp(2.2, 3.6), innerPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CurvedRouteRailPainter oldDelegate) {
    return oldDelegate.isFirst != isFirst ||
        oldDelegate.isLast != isLast ||
        oldDelegate.topOffset != topOffset ||
        oldDelegate.nodeOffset != nodeOffset ||
        oldDelegate.bottomOffset != bottomOffset ||
        oldDelegate.topSelected != topSelected ||
        oldDelegate.bottomSelected != bottomSelected ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.inactiveColor != inactiveColor ||
        oldDelegate.dotColor != dotColor ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.dotSize != dotSize ||
        oldDelegate.borderWidth != borderWidth ||
        oldDelegate.showInnerDot != showInnerDot ||
        oldDelegate.showGlow != showGlow;
  }
}
