import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../../../core/config/map_config.dart';
import '../../../../core/geo/geo_point.dart';
import '../../../../core/routing/route_polyline_loader.dart';

/// Compact rounded card displaying a real zoomed-out MapLibre preview fitted
/// to the journey's origin and destination stops, snapped along real roads
/// via `RoutePolylineLoader` with straight-line offline fallback.
///
/// All map gestures are disabled inside scroll views so vertical scrolling
/// stays smooth; tapping anywhere on the preview or the action bar opens the
/// full interactive `RouteMapScreen`.
class RouteMapPreviewCard extends StatefulWidget {
  final List<GeoPoint> points;
  final String summaryText;
  final String expandLabel;
  final String trackLabel;
  final VoidCallback onExpand;
  final int approxStopCount;
  final bool swapEndpoints;
  final List<bool>? officialFlags;
  final List<bool>? officialFareFlags;

  const RouteMapPreviewCard({
    super.key,
    required this.points,
    required this.summaryText,
    required this.expandLabel,
    required this.trackLabel,
    required this.onExpand,
    this.approxStopCount = 0,
    this.swapEndpoints = false,
    this.officialFlags,
    this.officialFareFlags,
  });

  @override
  State<RouteMapPreviewCard> createState() => _RouteMapPreviewCardState();
}

class _RouteMapPreviewCardState extends State<RouteMapPreviewCard> {
  MapLibreMapController? _controller;
  bool _styleLoaded = false;
  List<GeoPoint>? _snappedPolyline;

  @override
  void initState() {
    super.initState();
    _initRoadPolyline();
  }

  void _initRoadPolyline() {
    final pts = widget.points;
    final cached = RoutePolylineLoader.shared.getCached(pts);
    if (cached != null) {
      _snappedPolyline = cached;
    } else if (pts.length >= 2 && pts.length <= 60) {
      _loadRoadPolyline(pts);
    }
  }

  Future<void> _loadRoadPolyline(List<GeoPoint> stopPoints) async {
    final road = await RoutePolylineLoader.shared.loadRoadPolyline(stopPoints);
    if (!mounted || identical(road, stopPoints)) return;
    _snappedPolyline = road;
    if (_styleLoaded) {
      await _renderRoutePreview();
    }
  }

  @override
  void dispose() {
    _controller = null;
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant RouteMapPreviewCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points != widget.points) {
      _snappedPolyline = null;
      _initRoadPolyline();
      if (_styleLoaded) {
        _renderRoutePreview();
      }
    }
  }

  CameraPosition _initialCameraPosition() {
    if (widget.points.isEmpty) {
      return const CameraPosition(
        target: LatLng(23.7574, 90.3899),
        zoom: 12,
      );
    }

    var minLat = widget.points.first.lat;
    var maxLat = widget.points.first.lat;
    var minLng = widget.points.first.lng;
    var maxLng = widget.points.first.lng;
    for (final p in widget.points) {
      if (p.lat < minLat) minLat = p.lat;
      if (p.lat > maxLat) maxLat = p.lat;
      if (p.lng < minLng) minLng = p.lng;
      if (p.lng > maxLng) maxLng = p.lng;
    }

    return CameraPosition(
      target: LatLng((minLat + maxLat) / 2, (minLng + maxLng) / 2),
      zoom: 12,
    );
  }

  void _onMapCreated(MapLibreMapController controller) {
    _controller = controller;
  }

  Future<void> _onStyleLoaded() async {
    _styleLoaded = true;
    await _renderRoutePreview();
  }

  Future<void> _renderRoutePreview() async {
    final controller = _controller;
    final pts = widget.points;
    final linePts = _snappedPolyline ?? pts;
    if (controller == null || !_styleLoaded || pts.isEmpty) return;

    try {
      await controller.clearLines();
      await controller.clearCircles();

      if (linePts.length >= 2) {
        final geometry = linePts.map((p) => LatLng(p.lat, p.lng)).toList();
        // Outer casing + vibrant inner stroke for crisp Google-Maps-like contrast.
        await controller.addLine(
          LineOptions(
            geometry: geometry,
            lineColor: '#00330A',
            lineWidth: 7.5,
            lineOpacity: 0.38,
            lineJoin: 'round',
          ),
        );
        await controller.addLine(
          LineOptions(
            geometry: geometry,
            lineColor: '#0F7B2D',
            lineWidth: 4.5,
            lineOpacity: 0.98,
            lineJoin: 'round',
          ),
        );
      }

      if (pts.length > 2 && pts.length <= 60) {
        final flags = widget.officialFlags;
        final fareFlags = widget.officialFareFlags;
        for (var i = 1; i < pts.length - 1; i++) {
          final isOfficial =
              flags != null && i < flags.length ? flags[i] : true;
          final hasOfficialFare =
              fareFlags != null && i < fareFlags.length ? fareFlags[i] : true;
          final isOfficialInPdf = isOfficial && hasOfficialFare;
          await controller.addCircle(
            CircleOptions(
              geometry: LatLng(pts[i].lat, pts[i].lng),
              circleRadius: isOfficial ? 3.8 : 4.2,
              circleColor: !isOfficial
                  ? '#FFD600'
                  : (isOfficialInPdf ? '#0F7B2D' : '#FFFFFF'),
              circleStrokeColor: !isOfficial ? '#8B6F00' : '#0F7B2D',
              circleStrokeWidth: 2.0,
            ),
          );
        }
      }

      final startPt = widget.swapEndpoints ? pts.last : pts.first;
      final endPt = widget.swapEndpoints ? pts.first : pts.last;
      final flags = widget.officialFlags;
      final startOfficial = flags != null && flags.isNotEmpty
          ? (widget.swapEndpoints ? flags.last : flags.first)
          : true;
      final endOfficial = flags != null && flags.length >= 2
          ? (widget.swapEndpoints ? flags.first : flags.last)
          : true;

      // Start stop (green; yellow ring when unofficial)
      await controller.addCircle(
        CircleOptions(
          geometry: LatLng(startPt.lat, startPt.lng),
          circleRadius: 7.5,
          circleColor: '#0F7B2D',
          circleStrokeColor: startOfficial ? '#FFFFFF' : '#FFD600',
          circleStrokeWidth: 2.8,
        ),
      );

      // End stop (red; yellow ring when unofficial)
      if (pts.length >= 2) {
        await controller.addCircle(
          CircleOptions(
            geometry: LatLng(endPt.lat, endPt.lng),
            circleRadius: 7.5,
            circleColor: '#D93025',
            circleStrokeColor: endOfficial ? '#FFFFFF' : '#FFD600',
            circleStrokeWidth: 2.8,
          ),
        );
      }

      await _fitBounds(controller, linePts);
    } catch (_) {
      // Ignore transient map teardown errors when user pops immediately.
    }
  }

  Future<void> _fitBounds(
    MapLibreMapController controller,
    List<GeoPoint> pts,
  ) async {
    var minLat = pts.first.lat;
    var maxLat = pts.first.lat;
    var minLng = pts.first.lng;
    var maxLng = pts.first.lng;
    for (final p in pts) {
      if (p.lat < minLat) minLat = p.lat;
      if (p.lat > maxLat) maxLat = p.lat;
      if (p.lng < minLng) minLng = p.lng;
      if (p.lng > maxLng) maxLng = p.lng;
    }

    if ((maxLat - minLat).abs() < 0.0005 && (maxLng - minLng).abs() < 0.0005) {
      await controller.moveCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(target: LatLng(minLat, minLng), zoom: 14.5),
        ),
      );
      return;
    }

    final bounds = LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );
    await controller.moveCamera(
      CameraUpdate.newLatLngBounds(
        bounds,
        left: 36,
        right: 36,
        top: 32,
        bottom: 32,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          SizedBox(
            height: 188,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                IgnorePointer(
                  child: MapLibreMap(
                    styleString: resolveMapStyleString(),
                    initialCameraPosition: _initialCameraPosition(),
                    onMapCreated: _onMapCreated,
                    onStyleLoadedCallback: _onStyleLoaded,
                    myLocationEnabled: false,
                    compassEnabled: false,
                    scrollGesturesEnabled: false,
                    zoomGesturesEnabled: false,
                    rotateGesturesEnabled: false,
                    tiltGesturesEnabled: false,
                    doubleClickZoomEnabled: false,
                  ),
                ),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: widget.onExpand,
                    splashColor: theme.colorScheme.primary.withValues(alpha: 0.08),
                    highlightColor: Colors.transparent,
                  ),
                ),
                Positioned(
                  right: 10,
                  bottom: 10,
                  child: Material(
                    color: theme.colorScheme.surfaceContainerLowest,
                    elevation: 2,
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      onTap: widget.onExpand,
                      borderRadius: BorderRadius.circular(999),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.open_in_full_rounded,
                              size: 14,
                              color: theme.colorScheme.onSurface,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              widget.expandLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: widget.onExpand,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: theme.colorScheme.outlineVariant,
                    width: 0.7,
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      widget.summaryText,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    widget.trackLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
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
