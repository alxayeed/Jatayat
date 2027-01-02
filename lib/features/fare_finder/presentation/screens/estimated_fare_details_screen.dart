import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/geo/geo_point.dart';
import '../../../../core/providers/settings_provider.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/routing/route_geometry.dart';
import '../../../../core/styles/app_colors.dart';
import '../../../../core/ui/widgets/custom_app_bar.dart';
import '../../../../core/ui/widgets/route_timeline.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../bookmarks/presentation/providers/bookmarks_provider.dart';
import '../../../route_explorer/domain/entities/bus_route/bus_route.dart';
import '../../../route_explorer/presentation/providers/route_explorer_provider.dart';
import '../../../feedback/domain/entities/feedback_submission.dart';
import '../../../feedback/presentation/providers/feedback_providers.dart';
import '../../../feedback/presentation/widgets/report_fix_entry.dart';
import '../../domain/entities/estimated_fare_result.dart';
import '../../domain/entities/fair_result_entity/fare_result_entity.dart';
import '../../domain/entities/stop_entity/stop_location.dart';
import '../widgets/route_map_preview_card.dart';
import 'route_map_screen.dart';

/// Details view for an estimated fare (when no exact BRTA gazette row exists).
///
/// Mirrors `FareDetailsScreen` cleanly:
/// 1. Compact result card with route code, route name, distance & formula.
/// 2. Official BRTA bracketing fares as proof (tappable for PDF proof).
/// 3. Real zoomed-out MapLibre preview framed strictly to the trip segment,
///    expanding to the full official route with the travelled path highlighted.
/// 4. Full official route stop timeline highlighting the travelled segment.
/// 5. Statutory rate & disclaimer notes at the bottom.
class EstimatedFareDetailsScreen extends ConsumerWidget {
  final EstimatedFareResult estimate;

  const EstimatedFareDetailsScreen({super.key, required this.estimate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isBn = l10n.localeName == 'bn';
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.tertiaryFixed : AppColors.tertiary;
    final showUnofficial = ref.watch(
      settingsProvider.select((s) => s.showUnofficialStops),
    );
    final routeId = estimate.matchedRouteId;
    final routeDetailsAsync = routeId != null
        ? ref.watch(routeDetailsProvider(routeId))
        : null;
    final fullRoute = routeDetailsAsync?.value;
    final visibleFullStops = fullRoute != null
        ? _visibleFullStops(
            fullRoute.stops,
            showUnofficial: showUnofficial,
            originId: estimate.origin.id,
            destId: estimate.destination.id,
          )
        : const <RouteStop>[];

    final originName = isBn
        ? estimate.origin.nameBn
        : (estimate.origin.nameEn ?? estimate.origin.nameBn);
    final destName = isBn
        ? estimate.destination.nameBn
        : (estimate.destination.nameEn ?? estimate.destination.nameBn);

    final heroPrice = estimate.isOfflineEstimate
        ? '${l10n.currencySign}${estimate.minEstimate}–${estimate.maxEstimate}'
        : '~${l10n.currencySign}${estimate.estimatedFare}';

    final mappedFullStops = visibleFullStops
        .where(
          (s) =>
              s.lat != null &&
              s.lng != null &&
              GeoPoint(s.lat!, s.lng!).isValid,
        )
        .toList(growable: false);

    // Keep the compact preview framed strictly around the boarded segment,
    // while passing the full official route to the expanded map.
    final fullStartIdx =
        mappedFullStops.indexWhere((s) => s.stopId == estimate.origin.id);
    final fullEndIdx =
        mappedFullStops.indexWhere((s) => s.stopId == estimate.destination.id);
    final hasFullSegment =
        fullStartIdx != -1 && fullEndIdx != -1 && fullStartIdx != fullEndIdx;
    final previewFullStops = hasFullSegment
        ? (fullStartIdx < fullEndIdx
            ? mappedFullStops.sublist(fullStartIdx, fullEndIdx + 1)
            : mappedFullStops.sublist(fullEndIdx, fullStartIdx + 1))
        : mappedFullStops;
    final useFullRouteMap = mappedFullStops.length >= 2;

    final previewPoints = useFullRouteMap
        ? previewFullStops.map((s) => GeoPoint(s.lat!, s.lng!)).toList()
        : _resolvePoints();
    final mappedSegmentStops = estimate.segmentStops
        .where((s) => s.hasCoordinates)
        .toList();
    final expandPolylinePoints = useFullRouteMap
        ? mappedFullStops.map((s) => GeoPoint(s.lat!, s.lng!)).toList()
        : previewPoints;
    final markers = useFullRouteMap
        ? mappedFullStops
            .map(
              (s) => MapStopMarker(
                stopId: s.stopId,
                name: isBn ? s.nameBn : (s.nameEn ?? s.nameBn),
                point: GeoPoint(s.lat!, s.lng!),
                cumulativeKm: s.cumulativeDistanceKm,
                isVerified: s.coordConfidence == 'verified' ||
                    s.coordConfidence == 'auto_matched',
                isOfficial: s.isOfficial,
                hasOfficialFare: s.hasOfficialFare,
              ),
            )
            .toList()
        : (mappedSegmentStops.length >= 2
            ? mappedSegmentStops
                .map(
                  (s) => MapStopMarker(
                    stopId: s.stopId,
                    name: isBn ? s.nameBn : (s.nameEn ?? s.nameBn),
                    point: GeoPoint(s.lat!, s.lng!),
                    cumulativeKm: s.cumulativeDistanceKm,
                    isVerified: s.isCoordVerified,
                    isOfficial: s.isOfficial,
                    hasOfficialFare: s.hasOfficialFare,
                  ),
                )
                .toList()
            : (previewPoints.length >= 2
                ? [
                    MapStopMarker(
                      stopId: estimate.origin.id,
                      name: originName,
                      point: previewPoints.first,
                      cumulativeKm: 0.0,
                      isVerified: estimate.origin.isCoordVerified,
                      isOfficial: estimate.origin.isOfficial,
                    ),
                    MapStopMarker(
                      stopId: estimate.destination.id,
                      name: destName,
                      point: previewPoints.last,
                      cumulativeKm: estimate.distanceKm,
                      isVerified: estimate.destination.isCoordVerified,
                      isOfficial: estimate.destination.isOfficial,
                    ),
                  ]
                : const <MapStopMarker>[]));

    final swapEndpoints = hasFullSegment
        ? fullStartIdx > fullEndIdx
        : estimate.swapSegmentEndpoints;
    final firstOfficial = swapEndpoints
        ? estimate.destination.isOfficial
        : estimate.origin.isOfficial;
    final lastOfficial = swapEndpoints
        ? estimate.origin.isOfficial
        : estimate.destination.isOfficial;
    final previewOfficialFlags = useFullRouteMap
        ? previewFullStops.map((s) => s.isOfficial).toList()
        : (mappedSegmentStops.length == previewPoints.length
            ? mappedSegmentStops.map((s) => s.isOfficial).toList()
            : (previewPoints.length >= 2
                ? [
                    firstOfficial,
                    ...List.filled(previewPoints.length - 2, true),
                    lastOfficial,
                  ]
                : null));
    final previewOfficialFareFlags = useFullRouteMap
        ? previewFullStops.map((s) => s.hasOfficialFare).toList()
        : (mappedSegmentStops.length == previewPoints.length
            ? mappedSegmentStops.map((s) => s.hasOfficialFare).toList()
            : null);
    final previewUnofficialCount = useFullRouteMap
        ? previewFullStops.where((s) => !s.isOfficial).length
        : estimate.segmentStops.where((s) => !s.isOfficial).length;
    final previewStopCount = useFullRouteMap
        ? previewFullStops.length
        : estimate.segmentStops.length;

    final List<dynamic> timelineStops =
        visibleFullStops.length >= 2 ? visibleFullStops : estimate.segmentStops;
    final matchedRouteLabel = isBn
        ? (estimate.matchedRouteNameBn ?? '')
        : (estimate.matchedRouteNameEn ?? estimate.matchedRouteNameBn ?? '');

    final feedbackStops = visibleFullStops.isNotEmpty
        ? visibleFullStops
            .map(
              (s) => FeedbackStopOption(
                stopId: s.stopId,
                nameBn: s.nameBn,
                nameEn: s.nameEn,
                lat: s.lat,
                lng: s.lng,
                isOfficial: s.isOfficial,
              ),
            )
            .toList(growable: false)
        : estimate.segmentStops
            .map(
              (s) => FeedbackStopOption(
                stopId: s.stopId,
                nameBn: s.nameBn,
                nameEn: s.nameEn,
                lat: s.lat,
                lng: s.lng,
                isOfficial: s.isOfficial,
              ),
            )
            .toList(growable: false);
    final feedbackContext = FeedbackContext(
      sourceScreen: 'estimated_fare_details',
      region: ref.watch(settingsProvider).selectedRegion.value,
      routeId: routeId,
      routeCode: estimate.matchedRouteCode,
      routeNameBn: estimate.matchedRouteNameBn,
      routeNameEn: estimate.matchedRouteNameEn,
      originStopId: estimate.origin.id,
      destStopId: estimate.destination.id,
      routeStops: feedbackStops,
      polylinePoints: expandPolylinePoints,
    );

    final outer = estimate.bracketingOuterFare;
    final inner = estimate.bracketingInnerFare;
    final hasBracketProof = outer != null || inner != null;
    final proofList = hasBracketProof
        ? [
            if (inner != null) (fare: inner, label: isBn ? 'ছোট সরকারি দূরত্ব' : 'Shorter official trip'),
            if (outer != null) (fare: outer, label: isBn ? 'বড় সরকারি দূরত্ব' : 'Longer official trip'),
          ]
        : estimate.nearbyGazetteFares
            .map((f) => (fare: f, label: null as String?))
            .toList();

    final bookmarksAsync = ref.watch(bookmarksProvider);
    final isSaved = bookmarksAsync.maybeWhen(
      data: (items) => items.any((item) => item.id == estimate.bookmarkId),
      orElse: () => false,
    );

    return FeedbackContextScope(
      resolver: () => feedbackContext,
      child: Scaffold(
      body: CustomScrollView(
        slivers: [
          CustomAppBar(
            title: l10n.fareDetailsTitle,
            actions: [
              IconButton(
                icon: Icon(
                  isSaved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_outline_rounded,
                  color: isSaved
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurface,
                ),
                onPressed: () {
                  final bookmarksNotifier = ref.read(
                    bookmarksProvider.notifier,
                  );
                  if (isSaved) {
                    bookmarksNotifier.removeBookmark(estimate.bookmarkId);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isBn
                              ? 'ভাড়ার বিবরণ বুকমার্ক থেকে মুছে ফেলা হয়েছে'
                              : 'Fare details removed from bookmarks',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  } else {
                    bookmarksNotifier.addEstimatedFareBookmark(
                      estimate,
                      fullRoute,
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isBn
                              ? 'ভাড়ার বিবরণ বুকমার্ক করা হয়েছে'
                              : 'Fare details added to bookmarks',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: accentColor.withValues(alpha: 0.55)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF2E2712)
                                    : AppColors.tertiaryFixed.withValues(alpha: 0.45),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                estimate.isOfflineEstimate
                                    ? (isBn ? 'আনুমানিক (অফলাইন)' : 'Estimated (Offline)')
                                    : (isBn ? 'আনুমানিক ভাড়া' : 'Estimated Fare'),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: isDark
                                      ? AppColors.tertiaryFixed
                                      : AppColors.onTertiaryFixed,
                                ),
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
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              )
                            else
                              Text(
                                '${estimate.distanceKm.toStringAsFixed(1)} ${l10n.km}',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Text(
                                '$originName ➔ $destName',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontFamily: isBn ? 'HindSiliguri' : null,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              heroPrice,
                              style: theme.textTheme.headlineMedium?.copyWith(
                                color: accentColor,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                        if (estimate.hasRouteContext) ...[
                          const SizedBox(height: 6),
                          Text(
                            _formattedRouteLine(isBn, matchedRouteLabel),
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontFamily: isBn ? 'HindSiliguri' : null,
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  '${estimate.distanceKm.toStringAsFixed(1)} ${l10n.km} × ${l10n.currencySign}${estimate.baseRatePerKm} = ${l10n.currencySign}${estimate.rawFare.toStringAsFixed(2)}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                _sourceLabel(isBn),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (proofList.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    Text(
                      hasBracketProof
                          ? (isBn ? 'নিকটস্থ সরকারি গেজেট প্রমাণ' : 'Nearest Official BRTA Proof')
                          : (isBn ? 'কাছাকাছি সরকারি গেজেট প্রমাণ' : 'Nearby Official Gazette Proof'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: theme.colorScheme.outlineVariant),
                      ),
                      child: Column(
                        children: [
                          for (var i = 0; i < proofList.length; i++) ...[
                            if (i > 0)
                              Divider(height: 1, color: theme.colorScheme.outlineVariant),
                            _ProofRow(
                              fare: proofList[i].fare,
                              tag: proofList[i].label,
                              isBn: isBn,
                              l10n: l10n,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                  if (previewPoints.length >= 2) ...[
                    const SizedBox(height: 22),
                    Builder(
                      builder: (context) {
                        void openRouteMap({bool autoStartTracking = false}) {
                          context.push(
                            AppRoutes.routeMap,
                            extra: RouteMapArgs(
                              title: estimate.hasRouteContext
                                  ? '${estimate.matchedRouteCode} • ${isBn ? 'রুট ম্যাপ' : 'Route Map'}'
                                  : '$originName → $destName',
                              subtitle: '$originName → $destName ($heroPrice • ${estimate.distanceKm.toStringAsFixed(1)} ${l10n.km})',
                              polylinePoints: expandPolylinePoints,
                              stops: markers,
                              steps: useFullRouteMap
                                  ? const []
                                  : (estimate.routeGeometry?.steps ?? const []),
                              isOfflineEstimate: estimate.isOfflineEstimate,
                              startStopId: useFullRouteMap ? estimate.origin.id : null,
                              endStopId: useFullRouteMap ? estimate.destination.id : null,
                              autoStartTracking: autoStartTracking,
                              feedbackContext: feedbackContext,
                            ),
                          );
                        }

                        return RouteMapPreviewCard(
                          points: previewPoints,
                          swapEndpoints: swapEndpoints,
                          officialFlags: previewOfficialFlags,
                          officialFareFlags: previewOfficialFareFlags,
                          approxStopCount: previewUnofficialCount,
                          summaryText: estimate.hasRouteContext
                              ? (isBn
                                  ? '$previewStopCountটি স্টপ • ${estimate.matchedRouteCode}'
                                  : '$previewStopCount stops • ${estimate.matchedRouteCode}')
                              : (estimate.isOfflineEstimate
                                  ? (isBn ? 'অফলাইন রুট প্রিভিউ' : 'Offline route preview')
                                  : (isBn ? 'সড়ক রুট প্রিভিউ' : 'Road route preview')),
                          expandLabel: isBn ? 'বড় ম্যাপ' : 'Expand Map',
                          trackLabel: isBn ? 'ট্র্যাক করুন' : 'Track',
                          onExpand: () => openRouteMap(),
                          onTrack: () => openRouteMap(autoStartTracking: true),
                        );
                      },
                    ),
                  ],
                  if (timelineStops.length >= 2) ...[
                    const SizedBox(height: 22),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l10n.routeStoppages, style: theme.textTheme.titleMedium),
                              if (estimate.hasRouteContext) ...[
                                const SizedBox(height: 2),
                                Text(
                                  _formattedRouteLine(isBn, matchedRouteLabel),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontFamily: isBn ? 'HindSiliguri' : null,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (routeId != null && estimate.matchedRouteCode != null)
                          TextButton(
                            onPressed: () => context.push(
                              '${AppRoutes.routeDetails}/$routeId?code=${estimate.matchedRouteCode}',
                            ),
                            child: Text(isBn ? 'পুরো রুট →' : 'View full route →'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    RouteTimeline(
                      stops: timelineStops,
                      startStopId: estimate.origin.id,
                      endStopId: estimate.destination.id,
                    ),
                  ],
                  const SizedBox(height: 20),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${isBn ? 'ভাড়ার হার' : 'Rate'}: ${l10n.currencySign}${estimate.baseRatePerKm}/${l10n.km}  •  '
                          '${isBn ? 'সর্বনিম্ন ভাড়া' : 'Min'}: ${l10n.currencySign}${estimate.minimumFare}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isBn
                              ? 'বিঃদ্রঃ এই স্টপটি সরকারি গেজেটে সরাসরি নেই। কাছাকাছি সরকারি বিআরটিএ স্টপ ও প্রতি কি.মি. রেটের ভিত্তিতে এই আনুমানিক ভাড়া হিসাব করা হয়েছে।'
                              : 'Note: This stop pair is not listed directly in the BRTA PDF. The fare is estimated from the active per-km rate and bounded by the nearest official checkpoints above.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  ReportFixCard(feedbackContext: feedbackContext),
                  const SizedBox(height: 36),
                ],
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }

  String _formattedRouteLine(bool isBn, String routeName) {
    final prefix = isBn ? 'রুট' : 'Route';
    final code = estimate.matchedRouteCode ?? '';
    return routeName.isNotEmpty
        ? '$prefix: $code - $routeName'
        : '$prefix: $code';
  }

  List<RouteStop> _visibleFullStops(
    List<RouteStop> fullStops, {
    required bool showUnofficial,
    required String originId,
    required String destId,
  }) {
    if (showUnofficial) return fullStops;
    return fullStops
        .where((s) => s.isOfficial || s.stopId == originId || s.stopId == destId)
        .toList(growable: false);
  }

  String _sourceLabel(bool isBn) {
    return switch (estimate.source) {
      RouteSource.gazetteCumulative => isBn ? 'রুট দূরত্ব' : 'Route dist.',
      RouteSource.offlineHaversine => isBn ? 'আনুমানিক দূরত্ব' : 'Approx. dist.',
      _ => isBn ? 'সড়ক দূরত্ব' : 'Road dist.',
    };
  }

  List<GeoPoint> _resolvePoints() {
    final geoPoints = estimate.routeGeometry?.points;
    if (geoPoints != null && geoPoints.length >= 2) return geoPoints;
    final segPts = estimate.segmentStops
        .where((s) => s.hasCoordinates)
        .map((s) => GeoPoint(s.lat!, s.lng!))
        .toList();
    if (segPts.length >= 2) return segPts;
    final o = estimate.origin.geoPoint;
    final d = estimate.destination.geoPoint;
    if (o != null && d != null) return [o, d];
    return const [];
  }
}

class _ProofRow extends StatelessWidget {
  final FareResultEntity fare;
  final String? tag;
  final bool isBn;
  final AppLocalizations l10n;

  const _ProofRow({
    required this.fare,
    required this.tag,
    required this.isBn,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final from = isBn
        ? (fare.originNameBn ?? fare.originNameEn ?? '')
        : (fare.originNameEn ?? fare.originNameBn ?? '');
    final to = isBn
        ? (fare.destinationNameBn ?? fare.destinationNameEn ?? '')
        : (fare.destinationNameEn ?? fare.destinationNameBn ?? '');

    return ListTile(
      dense: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      onTap: () => context.push(AppRoutes.fareDetails, extra: fare),
      title: Text(
        '$from ➔ $to',
        style: theme.textTheme.bodyMedium?.copyWith(
          fontFamily: isBn ? 'HindSiliguri' : null,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        [
          ?tag,
          fare.routeCode,
          '${fare.travelDistanceKm} ${l10n.km}',
          if (fare.pdfPage != null) '${l10n.page} ${fare.pdfPage}',
        ].join(' • '),
        style: theme.textTheme.labelSmall,
      ),
      trailing: Text(
        '${l10n.currencySign}${fare.fareAmount.toInt()}',
        style: theme.textTheme.titleMedium?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
