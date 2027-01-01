import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/fair_result_entity/fare_result_entity.dart';

class FareCard extends StatelessWidget {
  final FareResultEntity fare;
  final String? preferredOriginId;

  const FareCard({
    super.key,
    required this.fare,
    this.preferredOriginId,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isBn = l10n.localeName == 'bn';

    final calculatedFare = (fare.travelDistanceKm * fare.baseRate)
        .toStringAsFixed(2);
    final routeName = isBn
        ? fare.routeNameBn
        : (fare.routeNameEn ?? fare.routeNameBn);
    final isFlipped =
        preferredOriginId != null && preferredOriginId == fare.toStopId;
    final fromName = isBn
        ? (isFlipped
            ? (fare.destinationNameBn ?? fare.originNameBn)
            : fare.originNameBn)
        : (isFlipped
            ? (fare.destinationNameEn ??
                fare.destinationNameBn ??
                fare.originNameEn ??
                fare.originNameBn)
            : (fare.originNameEn ?? fare.originNameBn));
    final toName = isBn
        ? (isFlipped
            ? fare.originNameBn
            : (fare.destinationNameBn ?? fare.originNameBn))
        : (isFlipped
            ? (fare.originNameEn ?? fare.originNameBn)
            : (fare.destinationNameEn ??
                fare.destinationNameBn ??
                fare.originNameBn));

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.35),
          width: 1.2,
        ),
      ),
      child: InkWell(
        onTap: () => context.push(AppRoutes.fareDetails, extra: fare),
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_rounded,
                          size: 13,
                          color: theme.colorScheme.onSecondaryContainer,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isBn ? 'সরকারি' : 'Official',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSecondaryContainer,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      fare.routeCode,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '$fromName ➔ $toName',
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
                  _buildStatItem(
                    l10n.travelDistance,
                    '${fare.travelDistanceKm} ${l10n.km}',
                    theme,
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        '${l10n.currencySign}$calculatedFare',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        l10n.calculatedFare,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${l10n.currencySign}${fare.fareAmount.toInt()}',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontSize: 26,
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        l10n.officialFare,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Divider(height: 24, color: theme.dividerTheme.color),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      routeName,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontFamily: isBn ? 'HindSiliguri' : null,
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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

  Widget _buildStatItem(String label, String value, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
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
