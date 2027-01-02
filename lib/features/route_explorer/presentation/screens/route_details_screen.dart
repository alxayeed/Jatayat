import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:jatayat/core/ui/widgets/custom_app_bar.dart';

import 'package:url_launcher/url_launcher.dart';

import '../../../../core/geo/geo_point.dart';
import '../../../../core/providers/settings_provider.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/ui/widgets/reference_action_button.dart';
import '../../../../core/ui/widgets/responsive_content.dart';
import '../../../../core/ui/widgets/route_timeline.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../bookmarks/presentation/providers/bookmarks_provider.dart';
import '../../../fare_finder/presentation/screens/route_map_screen.dart';
import '../../../fare_finder/presentation/widgets/route_map_preview_card.dart';
import '../../../feedback/domain/entities/feedback_submission.dart';
import '../../../feedback/presentation/providers/feedback_providers.dart';
import '../../../feedback/presentation/widgets/report_fix_entry.dart';
import '../../domain/entities/bus_route/bus_route.dart';
import '../providers/route_explorer_provider.dart';
import '../providers/route_network_provider.dart';
import '../widgets/route_card.dart';
import '../widgets/route_details_shimmer.dart';

class RouteDetailsScreen extends ConsumerWidget {
  final String routeId;
  final String routeCode;

  const RouteDetailsScreen({
    super.key,
    required this.routeId,
    required this.routeCode,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final asyncDetailedRoute = ref.watch(routeDetailsProvider(routeId));
    final theme = Theme.of(context);

    return Scaffold(
      body: ResponsiveContent(
        maxWidth: 1040,
        child: asyncDetailedRoute.when(
          loading: () => const RouteDetailsShimmer(),
          error: (error, stackTrace) => _buildErrorView(ref, error, l10n, theme),
          data: (route) => _buildRouteContent(context, ref, route, l10n, theme),
        ),
      ),
    );
  }

  Widget _buildRouteContent(
    BuildContext context,
    WidgetRef ref,
    BusRoute route,
    AppLocalizations l10n,
    ThemeData theme,
  ) {
    final bookmarksAsync = ref.watch(bookmarksProvider);
    final isSaved = bookmarksAsync.maybeWhen(
      data: (items) => items.any((item) => item.id == route.id),
      orElse: () => false,
    );

    final currentLocale = ref.watch(settingsProvider).locale;
    final showUnofficial = ref.watch(
      settingsProvider.select((s) => s.showUnofficialStops),
    );
    final isBn = currentLocale.languageCode == 'bn';
    final visibleStops = filterVisibleRouteStops(
      route.stops,
      showUnofficial: showUnofficial,
    );
    final routeFeedbackContext = FeedbackContext(
      sourceScreen: 'route_details',
      region: route.region,
      routeId: route.id,
      routeCode: route.routeCode,
      routeNameBn: route.nameBn,
      routeNameEn: route.nameEn,
      routeStops: visibleStops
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
          .toList(growable: false),
      polylinePoints: visibleStops
          .where(
            (s) =>
                s.lat != null &&
                s.lng != null &&
                GeoPoint(s.lat!, s.lng!).isValid,
          )
          .map((s) => GeoPoint(s.lat!, s.lng!))
          .toList(growable: false),
    );

    return FeedbackContextScope(
      resolver: () => routeFeedbackContext,
      child: CustomScrollView(
      slivers: [
        CustomAppBar(
          title: '${l10n.routePrefix} $routeCode',
          actions: [
            IconButton(
              tooltip: isBn ? 'সম্পূর্ণ নেটওয়ার্ক' : 'Full Network',
              icon: Icon(
                Icons.hub_outlined,
                color: theme.colorScheme.onSurface,
              ),
              onPressed: () {
                ref.read(selectedNetworkRouteIdProvider.notifier).state =
                    route.id;
                ref.read(routeExplorerShowMapProvider.notifier).state = true;
                context.go(AppRoutes.routeExplorer);
              },
            ),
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
                final bookmarksNotifier = ref.read(bookmarksProvider.notifier);
                if (isSaved) {
                  bookmarksNotifier.removeBookmark(route.id);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isBn
                            ? 'রুটটি বুকমার্ক থেকে মুছে ফেলা হয়েছে'
                            : 'Route removed from bookmarks',
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                } else {
                  bookmarksNotifier.addRouteBookmark(route);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isBn
                            ? 'রুটটি বুকমার্ক করা হয়েছে'
                            : 'Route added to bookmarks',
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
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                RouteCard(route: route, isClickable: false),
                Row(
                  children: [
                    Expanded(
                      child: ReferenceActionButton(
                        label: l10n.viewProof,
                        icon: Icons.picture_as_pdf_rounded,
                        color: theme.colorScheme.onSurfaceVariant,
                        onTap: () {
                          if (route.pdfUrl != null) {
                            context.push(
                              AppRoutes.pdfViewer,
                              extra: {
                                'url': route.pdfUrl,
                                'page': route.pdfPageNumber ?? 1,
                                'title':
                                    '${route.routeCode} - ${l10n.fareList}',
                              },
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(l10n.noPdfAvailable)),
                            );
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ReferenceActionButton(
                        label: l10n.brtaLink,
                        icon: Icons.open_in_new_rounded,
                        color: theme.colorScheme.onSurfaceVariant,
                        onTap: () async {
                          if (route.btrcUrl != null &&
                              route.btrcUrl!.isNotEmpty) {
                            final uri = Uri.parse(route.btrcUrl!);
                            if (await canLaunchUrl(uri)) {
                              await launchUrl(uri, mode: LaunchMode.externalApplication);
                            } else {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(l10n.noBrtaLink)),
                                );
                              }
                            }
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(l10n.noBrtaLink)),
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 0, 16.0, 8.0),
            child: _buildMapPreview(context, route, visibleStops, isBn),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          sliver: SliverToBoxAdapter(child: RouteTimeline(stops: visibleStops)),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 40.0),
          sliver: SliverToBoxAdapter(
            child: ReportFixCard(
              feedbackContext: FeedbackContext(
                sourceScreen: 'route_details',
                region: route.region,
                routeId: route.id,
                routeCode: route.routeCode,
                routeNameBn: route.nameBn,
                routeNameEn: route.nameEn,
                routeStops: visibleStops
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
                    .toList(growable: false),
                polylinePoints: visibleStops
                    .where(
                      (s) =>
                          s.lat != null &&
                          s.lng != null &&
                          GeoPoint(s.lat!, s.lng!).isValid,
                    )
                    .map((s) => GeoPoint(s.lat!, s.lng!))
                    .toList(growable: false),
              ),
            ),
          ),
        ),
      ],
      ),
    );
  }

  Widget _buildMapPreview(
    BuildContext context,
    BusRoute route,
    List<RouteStop> visibleStops,
    bool isBn,
  ) {
    final mappedStops = visibleStops.where((s) {
      if (s.lat == null || s.lng == null) return false;
      return GeoPoint(s.lat!, s.lng!).isValid;
    }).toList();

    if (mappedStops.length < 2) {
      final theme = Theme.of(context);
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.map_outlined,
                  size: 20,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isBn ? 'রুট ম্যাপ এখনও যুক্ত হয়নি' : 'Route map not available yet',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isBn
                          ? 'এই রুটের স্টপগুলোর লোকেশন কো-অর্ডিনেট এখনও যোগ করা হয়নি।'
                          : 'Stop coordinates for this route have not been added yet.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final pts = mappedStops.map((s) => GeoPoint(s.lat!, s.lng!)).toList();
    final markers = mappedStops
        .map(
          (s) => MapStopMarker(
            name: isBn ? s.nameBn : (s.nameEn ?? s.nameBn),
            point: GeoPoint(s.lat!, s.lng!),
            cumulativeKm: s.cumulativeDistanceKm,
            isVerified:
                s.coordConfidence == 'verified' ||
                s.coordConfidence == 'auto_matched',
            isOfficial: s.isOfficial,
            hasOfficialFare: s.hasOfficialFare,
          ),
        )
        .toList();
    final officialFlags = mappedStops.map((s) => s.isOfficial).toList();
    final officialFareFlags = mappedStops.map((s) => s.hasOfficialFare).toList();
    final unofficialCount = markers.where((m) => !m.isOfficial).length;

    void openRouteMap({bool autoStartTracking = false}) {
      context.push(
        AppRoutes.routeMap,
        extra: RouteMapArgs(
          title: '${route.routeCode} • ${isBn ? 'রুট ম্যাপ' : 'Route Map'}',
          subtitle: isBn
              ? route.nameBn
              : (route.nameEn ?? route.nameBn),
          polylinePoints: pts,
          stops: markers,
          autoStartTracking: autoStartTracking,
          feedbackContext: FeedbackContext(
            sourceScreen: 'route_details',
            region: route.region,
            routeId: route.id,
            routeCode: route.routeCode,
            routeNameBn: route.nameBn,
            routeNameEn: route.nameEn,
            routeStops: visibleStops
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
                .toList(growable: false),
            polylinePoints: pts,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: RouteMapPreviewCard(
        points: pts,
        approxStopCount: unofficialCount,
        officialFlags: officialFlags,
        officialFareFlags: officialFareFlags,
        summaryText: unofficialCount > 0
            ? (isBn
                ? '${mappedStops.length}টি স্টপ • $unofficialCountটি আনঅফিশিয়াল'
                : '${mappedStops.length} stops • $unofficialCount unofficial')
            : (isBn
                ? '${mappedStops.length}টি স্টপ ম্যাপে যুক্ত'
                : '${mappedStops.length} stops mapped'),
        expandLabel: isBn ? 'বড় ম্যাপ' : 'Expand Map',
        trackLabel: isBn ? 'ট্র্যাক করুন' : 'Track',
        onExpand: () => openRouteMap(),
        onTrack: () => openRouteMap(autoStartTracking: true),
      ),
    );
  }

  Widget _buildErrorView(
    WidgetRef ref,
    Object error,
    AppLocalizations l10n,
    ThemeData theme,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, color: theme.colorScheme.error, size: 48),
            const SizedBox(height: 16),
            Text(
              '${l10n.failedToLoadRouteDetails}\n${error.toString()}',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => ref.invalidate(routeDetailsProvider(routeId)),
              child: Text(l10n.retry),
            ),
          ],
        ),
      ),
    );
  }
}
