import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/styles/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/estimated_fare_result.dart';

/// Clean, scannable hybrid estimate card matching the exact layout rhythm of
/// `FareCard`. When both stops sit on a known route (e.g. A-266), surfaces the
/// route code pill and bracketing official BRTA proof range right on the card.
class EstimatedFareCard extends StatelessWidget {
  final EstimatedFareResult estimate;

  const EstimatedFareCard({super.key, required this.estimate});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isBn = l10n.localeName == 'bn';
    final isDark = theme.brightness == Brightness.dark;

    final badgeBg = isDark
        ? const Color(0xFF2E2712)
        : AppColors.tertiaryFixed.withValues(alpha: 0.45);
    final badgeFg = isDark ? AppColors.tertiaryFixed : AppColors.onTertiaryFixed;
    final accentColor = isDark ? AppColors.tertiaryFixed : AppColors.tertiary;

    final originName = isBn
        ? estimate.origin.nameBn
        : (estimate.origin.nameEn ?? estimate.origin.nameBn);
    final destName = isBn
        ? estimate.destination.nameBn
        : (estimate.destination.nameEn ?? estimate.destination.nameBn);

    final heroPrice = estimate.isOfflineEstimate
        ? '${l10n.currencySign}${estimate.minEstimate}–${estimate.maxEstimate}'
        : '~${l10n.currencySign}${estimate.estimatedFare}';

    final distanceLabel = estimate.isOfflineEstimate
        ? '~${estimate.distanceKm.toStringAsFixed(1)} ${l10n.km}'
        : '${estimate.distanceKm.toStringAsFixed(1)} ${l10n.km}';

    final outer = estimate.bracketingOuterFare;
    final inner = estimate.bracketingInnerFare;
    final proofText = outer != null && inner != null
        ? (isBn
            ? 'প্রমাণ: ${l10n.currencySign}${inner.fareAmount.toInt()}–${l10n.currencySign}${outer.fareAmount.toInt()} (গেজেট)'
            : 'BRTA proof: ${l10n.currencySign}${inner.fareAmount.toInt()}–${l10n.currencySign}${outer.fareAmount.toInt()}')
        : (outer != null
            ? (isBn
                ? 'প্রমাণ: সর্বোচ্চ ${l10n.currencySign}${outer.fareAmount.toInt()} (গেজেট)'
                : 'BRTA max: ${l10n.currencySign}${outer.fareAmount.toInt()}')
            : (isBn ? 'গেজেটে সরাসরি তথ্য নেই' : 'Not in official gazette'));

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.55),
          width: 1.2,
        ),
      ),
      child: InkWell(
        onTap: () => context.push(AppRoutes.estimatedFareDetails, extra: estimate),
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.info_outline_rounded, size: 13, color: badgeFg),
                        const SizedBox(width: 4),
                        Text(
                          isBn ? 'আনুমানিক' : 'Estimated',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: badgeFg,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (estimate.hasRouteContext)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        estimate.matchedRouteCode!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    )
                  else if (estimate.isOfflineEstimate)
                    Text(
                      isBn ? 'অফলাইন হিসাব' : 'Offline approx.',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: accentColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '$originName ➔ $destName',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontFamily: isBn ? 'HindSiliguri' : null,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              Divider(height: 24, color: theme.dividerTheme.color),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _StatColumn(
                    label: l10n.travelDistance,
                    value: distanceLabel,
                    align: CrossAxisAlignment.start,
                  ),
                  _StatColumn(
                    label: l10n.calculatedFare,
                    value: '${l10n.currencySign}${estimate.rawFare.toStringAsFixed(2)}',
                    align: CrossAxisAlignment.center,
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        heroPrice,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontSize: estimate.isOfflineEstimate ? 22 : 26,
                          color: accentColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        isBn ? 'আনুমানিক ভাড়া' : 'Estimated',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: accentColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Divider(height: 24, color: theme.dividerTheme.color),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (estimate.hasRouteContext)
                          Text(
                            isBn
                                ? (estimate.matchedRouteNameBn ?? '')
                                : (estimate.matchedRouteNameEn ??
                                    estimate.matchedRouteNameBn ??
                                    ''),
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontFamily: isBn ? 'HindSiliguri' : null,
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        Text(
                          proofText,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: estimate.hasRouteContext
                                ? FontWeight.w500
                                : FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isBn ? 'প্রমাণ ও ম্যাপ →' : 'Proof & map →',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final String label;
  final String value;
  final CrossAxisAlignment align;

  const _StatColumn({
    required this.label,
    required this.value,
    required this.align,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            fontSize: 10,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
