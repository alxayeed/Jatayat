import 'package:flutter/material.dart';

import '../../../../core/styles/app_colors.dart';

class RouteStopItem extends StatelessWidget {
  final String stopName;
  final bool isFirst;
  final bool isLast;
  final bool isSelected;
  final bool isSpecial;
  final bool isOfficialCheckpoint;
  final bool isUnofficial;
  final String? badgeText;

  const RouteStopItem({
    super.key,
    required this.stopName,
    this.isFirst = false,
    this.isLast = false,
    this.isSelected = false,
    this.isSpecial = false,
    this.isOfficialCheckpoint = true,
    this.isUnofficial = false,
    this.badgeText,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Color dotColor;
    final Color borderColor;
    final double dotSize;

    if (isUnofficial) {
      dotColor = AppColors.accentYellow;
      borderColor = AppColors.tertiary;
      dotSize = isSpecial ? 14.0 : 10.0;
    } else if (isSpecial) {
      dotColor = theme.colorScheme.primary;
      borderColor = theme.colorScheme.primary;
      dotSize = 14.0;
    } else if (isSelected && isOfficialCheckpoint) {
      dotColor = theme.colorScheme.primary;
      borderColor = theme.colorScheme.primary;
      dotSize = 10.0;
    } else if (!isOfficialCheckpoint) {
      dotColor = Colors.transparent;
      borderColor = theme.colorScheme.tertiary;
      dotSize = 9.0;
    } else {
      dotColor = Colors.transparent;
      borderColor = theme.colorScheme.outline;
      dotSize = 10.0;
    }

    return IntrinsicHeight(
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    width: 2,
                    color: isFirst
                        ? Colors.transparent
                        : (isSelected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outlineVariant),
                  ),
                ),
                Container(
                  width: dotSize,
                  height: dotSize,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: borderColor,
                      width: 2,
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: isLast
                        ? Colors.transparent
                        : (isSelected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outlineVariant),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 11.0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      stopName,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: isSpecial
                            ? FontWeight.bold
                            : (isUnofficial || isOfficialCheckpoint
                                ? FontWeight.w500
                                : FontWeight.normal),
                        color: isSelected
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
                                color: AppColors.tertiary.withValues(alpha: 0.45),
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
