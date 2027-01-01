import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../../../core/config/map_config.dart';
import '../../../../core/di/routing_providers.dart';
import '../../../../core/geo/geo_point.dart';
import '../../../../core/geo/location_helper.dart';
import '../../../../core/geo/reverse_geocoder.dart';
import '../../../../core/providers/settings_provider.dart';
import '../../../../core/styles/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/stop_entity/stop_entity.dart';
import '../../domain/entities/stop_entity/stop_location.dart';

/// Lightweight modal helper that lets a commuter drop a pin anywhere on the
/// map, jump to their GPS location, see the real reverse-geocoded place name,
/// and either snap to the nearest official stop or keep the custom pin.
class MapStopPickerScreen extends ConsumerStatefulWidget {
  final String title;
  final String region;
  final bool autoLocate;

  const MapStopPickerScreen({
    super.key,
    required this.title,
    required this.region,
    this.autoLocate = false,
  });

  @override
  ConsumerState<MapStopPickerScreen> createState() => _MapStopPickerScreenState();
}

class _MapStopPickerScreenState extends ConsumerState<MapStopPickerScreen> {
  final ReverseGeocoder _reverseGeocoder = ReverseGeocoder();

  MapLibreMapController? _controller;
  bool _styleLoaded = false;
  GeoPoint _center = const GeoPoint(23.7574, 90.3899);
  ({StopEntity stop, double distanceKm})? _nearestStop;
  String? _resolvedPlaceName;
  bool _isSearching = false;
  bool _isResolvingName = false;
  bool _isLocating = false;
  int _lookupSeq = 0;

  @override
  void initState() {
    super.initState();
    _center = widget.region.toUpperCase().contains('CTG')
        ? const GeoPoint(22.3569, 91.7832)
        : const GeoPoint(23.7574, 90.3899);
    Future.microtask(() {
      if (widget.autoLocate) {
        _locateUser();
      } else {
        _lookupPoint();
      }
    });
  }

  @override
  void dispose() {
    _controller = null;
    super.dispose();
  }

  void _onMapCreated(MapLibreMapController controller) {
    _controller = controller;
  }

  void _onStyleLoaded() {
    _styleLoaded = true;
    _updateNearestStopMarker();
  }

  Future<void> _updateNearestStopMarker() async {
    final controller = _controller;
    if (controller == null || !_styleLoaded) return;
    try {
      await controller.clearCircles();
      final nearest = _nearestStop;
      if (nearest != null && nearest.stop.hasCoordinates) {
        final isOfficial = nearest.stop.isOfficial;
        await controller.addCircle(
          CircleOptions(
            geometry: LatLng(nearest.stop.lat!, nearest.stop.lng!),
            circleRadius: 8,
            circleColor: isOfficial ? '#2E7D32' : '#FFD600',
            circleStrokeColor: isOfficial ? '#FFFFFF' : '#8B6F00',
            circleStrokeWidth: 2.5,
          ),
        );
      }
    } catch (_) {
      // Ignore transient map teardown errors.
    }
  }

  Future<void> _lookupPoint() async {
    if (!mounted) return;
    final seq = ++_lookupSeq;
    final target = _center;
    final isBn = Localizations.localeOf(context).languageCode == 'bn';

    setState(() {
      _isSearching = true;
      _isResolvingName = true;
    });

    final showUnofficial = ref.read(settingsProvider).showUnofficialStops;
    final spatial = ref.read(spatialFareLocalDataSourceProvider);

    final stopFuture = spatial
        .findNearbyStops(
          target: target,
          radiusKm: 1.5,
          region: widget.region,
          limit: showUnofficial ? 1 : 8,
        )
        .catchError((_) => const <({StopEntity stop, double distanceKm})>[]);

    final nameFuture = _reverseGeocoder.lookupPlaceName(
      target,
      preferBangla: isBn,
    );

    final results = await stopFuture;
    final visibleResults = showUnofficial
        ? results
        : results.where((r) => r.stop.isOfficial).toList(growable: false);
    if (!mounted || seq != _lookupSeq) return;
    setState(() {
      _nearestStop = visibleResults.isNotEmpty ? visibleResults.first : null;
      _isSearching = false;
    });
    _updateNearestStopMarker();

    final placeName = await nameFuture;
    if (!mounted || seq != _lookupSeq) return;
    setState(() {
      _resolvedPlaceName = placeName;
      _isResolvingName = false;
    });
  }

  Future<void> _locateUser() async {
    if (_isLocating || !mounted) return;
    final isBn = Localizations.localeOf(context).languageCode == 'bn';
    setState(() => _isLocating = true);

    try {
      final result = await requestCurrentLocation();
      if (!mounted) return;
      final point = result.point;
      if (point == null) {
        final reason = result.failure ?? LocationFailureReason.unavailable;
        _showMessage(locationFailureMessage(reason, isBn: isBn));
        return;
      }

      _center = point;
      final controller = _controller;
      if (controller != null) {
        await controller.animateCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(
              target: LatLng(point.lat, point.lng),
              zoom: 16,
            ),
          ),
        );
      }
      await _lookupPoint();
    } catch (_) {
      _showMessage(
        locationFailureMessage(LocationFailureReason.unavailable, isBn: isBn),
      );
    } finally {
      if (mounted) {
        setState(() => _isLocating = false);
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    final theme = Theme.of(context);
    final isBn = Localizations.localeOf(context).languageCode == 'bn';
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            fontFamily: isBn ? 'HindSiliguri' : null,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: theme.colorScheme.errorContainer,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _useCustomPin() {
    final isBn = Localizations.localeOf(context).languageCode == 'bn';
    final nearest = _nearestStop;
    final nearestLabel = nearest != null
        ? (isBn ? nearest.stop.nameBn : (nearest.stop.nameEn ?? nearest.stop.nameBn))
        : null;
    final resolved = _resolvedPlaceName?.trim();
    final fallback = isBn ? 'নির্বাচিত স্থান' : 'Selected location';

    final baseName = (resolved != null && resolved.isNotEmpty)
        ? resolved
        : (nearestLabel != null && nearestLabel.isNotEmpty ? nearestLabel : fallback);

    // Keep exact map pins unmistakably distinct from official stops so users
    // never wonder why an official fare wasn't matched directly.
    final matchesNearest = nearestLabel != null &&
        baseName.toLowerCase() == nearestLabel.toLowerCase();
    final displayName = matchesNearest
        ? (isBn ? '$nearestLabel-এর কাছে পিন' : 'Pin near $nearestLabel')
        : baseName;

    context.pop(
      StopEntity(
        id: 'pin:${_center.toCacheKey(precision: 5)}',
        nameBn: displayName,
        nameEn: displayName,
        lat: _center.lat,
        lng: _center.lng,
        coordConfidence: 'verified',
        coordSource: 'manual',
        isOfficial: false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isBn = l10n.localeName == 'bn';
    final nearest = _nearestStop;

    final contentColor =
        theme.appBarTheme.foregroundColor ?? theme.colorScheme.onSurface;

    final nearestName = nearest == null
        ? null
        : (isBn
            ? nearest.stop.nameBn
            : (nearest.stop.nameEn ?? nearest.stop.nameBn));

    final selectedPointLabel = _resolvedPlaceName ??
        nearestName ??
        (isBn ? 'মানচিত্রে নির্বাচিত স্থান' : 'Selected map location');

    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: theme.iconTheme.copyWith(color: contentColor),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/icon/transparent_app_logo.png',
              width: 32,
              height: 32,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.title,
                style: theme.appBarTheme.titleTextStyle?.copyWith(
                  fontSize: 18,
                  color: contentColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                MapLibreMap(
                  styleString: resolveMapStyleString(),
                  initialCameraPosition: CameraPosition(
                    target: LatLng(_center.lat, _center.lng),
                    zoom: 14,
                  ),
                  myLocationEnabled: true,
                  myLocationRenderMode: MyLocationRenderMode.normal,
                  trackCameraPosition: true,
                  onMapCreated: _onMapCreated,
                  onStyleLoadedCallback: _onStyleLoaded,
                  onCameraMove: (pos) {
                    _center = GeoPoint(pos.target.latitude, pos.target.longitude);
                  },
                  onCameraIdle: _lookupPoint,
                ),
                IgnorePointer(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 34),
                    child: Icon(
                      Icons.location_pin,
                      size: 44,
                      color: AppColors.error,
                    ),
                  ),
                ),
                Positioned(
                  right: 16,
                  bottom: 16,
                  child: FloatingActionButton.small(
                    heroTag: 'map_picker_gps_fab',
                    onPressed: _isLocating ? null : _locateUser,
                    backgroundColor: theme.colorScheme.surfaceContainerLowest,
                    foregroundColor: theme.colorScheme.primary,
                    tooltip: isBn ? 'আমার অবস্থান' : 'Use my location',
                    child: _isLocating
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: theme.colorScheme.primary,
                            ),
                          )
                        : const Icon(Icons.my_location_rounded, size: 20),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLowest,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(top: BorderSide(color: theme.colorScheme.outlineVariant)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Icon(
                        Icons.place_rounded,
                        size: 18,
                        color: AppColors.error,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _isResolvingName
                              ? (isBn ? 'স্থানের নাম খোঁজা হচ্ছে…' : 'Finding place name…')
                              : selectedPointLabel,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontFamily: isBn ? 'HindSiliguri' : null,
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.onSurface,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_isSearching)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: LinearProgressIndicator(minHeight: 2),
                    )
                  else if (nearest != null)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  nearest.stop.isOfficial
                                      ? (isBn ? 'নিকটতম সরকারি স্টপেজ' : 'Nearest official stop')
                                      : (isBn ? 'নিকটতম আনঅফিশিয়াল স্টপেজ' : 'Nearest unofficial stop'),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSecondaryContainer,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '$nearestName • ${(nearest.distanceKm * 1000).round()} m',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontFamily: isBn ? 'HindSiliguri' : null,
                                    fontWeight: FontWeight.w800,
                                    color: theme.colorScheme.onSecondaryContainer,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  nearest.stop.isOfficial
                                      ? Icons.check_rounded
                                      : Icons.place_outlined,
                                  size: 13,
                                  color: nearest.stop.isOfficial
                                      ? AppColors.primary
                                      : AppColors.tertiary,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  nearest.stop.isOfficial
                                      ? (isBn ? 'সরকারি' : 'Official')
                                      : (isBn ? 'আনঅফিশিয়াল' : 'Unofficial'),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: nearest.stop.isOfficial
                                        ? AppColors.primary
                                        : AppColors.tertiary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        isBn
                            ? 'কাছে ম্যাপে যুক্ত কোনো স্টপেজ নেই। সঠিক পিনটি রেফারেন্স হিসেবে ব্যবহার করা হবে।'
                            : 'No mapped bus stops nearby yet. Your exact pin will be used for reference.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: isBn ? 'HindSiliguri' : null,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isResolvingName ? null : _useCustomPin,
                          child: Text(
                            isBn ? 'পিনটি নিন' : 'Use exact pin',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      if (nearest != null) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed: () => context.pop(nearest.stop),
                            child: Text(
                              isBn
                                  ? '$nearestName নিন'
                                  : 'Use $nearestName',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
