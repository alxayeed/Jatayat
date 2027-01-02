import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../../../core/config/map_config.dart';
import '../../../../core/geo/geo_point.dart';
import '../../../../core/geo/map_camera_bounds.dart';
import '../../../../core/styles/app_colors.dart';
import '../../domain/entities/feedback_admin_item.dart';
import '../providers/feedback_admin_providers.dart';

class FeedbackAdminMapPanel extends ConsumerStatefulWidget {
  final FeedbackAdminItem item;

  const FeedbackAdminMapPanel({super.key, required this.item});

  @override
  ConsumerState<FeedbackAdminMapPanel> createState() =>
      _FeedbackAdminMapPanelState();
}

class _FeedbackAdminMapPanelState extends ConsumerState<FeedbackAdminMapPanel> {
  MapLibreMapController? _controller;
  bool _styleLoaded = false;

  @override
  void didUpdateWidget(covariant FeedbackAdminMapPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.id != widget.item.id && _styleLoaded) {
      _redrawOverlays();
    }
  }

  LatLng get _initialCenter {
    final strokes = widget.item.drawnStrokes;
    if (strokes.isNotEmpty) {
      final pt = strokes.first.first;
      return LatLng(pt.lat, pt.lng);
    }
    if (widget.item.suggestedLat != null && widget.item.suggestedLng != null) {
      return LatLng(widget.item.suggestedLat!, widget.item.suggestedLng!);
    }
    if (widget.item.currentLat != null && widget.item.currentLng != null) {
      return LatLng(widget.item.currentLat!, widget.item.currentLng!);
    }
    return widget.item.region.toUpperCase().contains('CTG')
        ? const LatLng(22.3569, 91.7832)
        : const LatLng(23.7574, 90.3899);
  }

  Future<void> _redrawOverlays() async {
    final controller = _controller;
    if (controller == null || !_styleLoaded) return;

    await controller.clearLines();
    await controller.clearCircles();

    final boundsPoints = <GeoPoint>[];
    final item = widget.item;

    // 1. Draw route stops & straight sequence polyline if linked to a route.
    final routeId = item.routeId;
    if (routeId != null && routeId.isNotEmpty) {
      final stops =
          await ref.read(feedbackAdminRouteStopsProvider(routeId).future);
      if (!mounted) return;
      final mapped = stops.where((s) => s.hasCoordinates).toList();
      if (mapped.length >= 2) {
        final linePts = mapped.map((s) => LatLng(s.lat!, s.lng!)).toList();
        await controller.addLine(
          LineOptions(
            geometry: linePts,
            lineColor: '#00450D',
            lineWidth: 3.5,
            lineOpacity: 0.72,
          ),
        );
      }
      for (final stop in mapped) {
        boundsPoints.add(GeoPoint(stop.lat!, stop.lng!));
        final isFlagged = stop.id == item.stopId;
        await controller.addCircle(
          CircleOptions(
            geometry: LatLng(stop.lat!, stop.lng!),
            circleRadius: isFlagged ? 8.5 : (stop.isOfficial ? 5.0 : 4.2),
            circleColor: isFlagged
                ? '#D97706'
                : (stop.isOfficial ? '#00450D' : '#CA8A04'),
            circleStrokeColor: '#FFFFFF',
            circleStrokeWidth: isFlagged ? 2.5 : 1.5,
          ),
        );
      }
    }

    // 2. Draw user's reported path strokes prominently on top.
    for (final stroke in item.drawnStrokes) {
      boundsPoints.addAll(stroke);
      await controller.addLine(
        LineOptions(
          geometry: stroke.map((p) => LatLng(p.lat, p.lng)).toList(),
          lineColor: '#D92D20',
          lineWidth: 5.0,
          lineOpacity: 0.92,
        ),
      );
    }

    // 3. Draw current vs suggested stop pins when present.
    if (item.currentLat != null && item.currentLng != null) {
      final pt = GeoPoint(item.currentLat!, item.currentLng!);
      boundsPoints.add(pt);
      await controller.addCircle(
        CircleOptions(
          geometry: LatLng(pt.lat, pt.lng),
          circleRadius: 9,
          circleColor: '#D97706',
          circleStrokeColor: '#FFFFFF',
          circleStrokeWidth: 2.5,
        ),
      );
    }
    if (item.suggestedLat != null && item.suggestedLng != null) {
      final pt = GeoPoint(item.suggestedLat!, item.suggestedLng!);
      boundsPoints.add(pt);
      await controller.addCircle(
        CircleOptions(
          geometry: LatLng(pt.lat, pt.lng),
          circleRadius: 10,
          circleColor: '#16A34A',
          circleStrokeColor: '#FFFFFF',
          circleStrokeWidth: 2.5,
        ),
      );
    }

    // Fit camera to drawn correction if available, otherwise all route stops.
    final fitPoints = item.drawnStrokes.isNotEmpty
        ? item.drawnStrokes.expand((e) => e).toList()
        : boundsPoints;
    if (fitPoints.isNotEmpty) {
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      await fitMapToPoints(
        controller,
        fitPoints,
        viewportSize: box?.hasSize == true ? box!.size : const Size(720, 360),
        padding: const EdgeInsets.all(36),
        animate: false,
        singlePointZoom: 15.0,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final hasDrawn = widget.item.drawnStrokes.isNotEmpty;
    final hasPins = widget.item.suggestedLat != null || widget.item.currentLat != null;

    return Container(
      height: 360,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          MapLibreMap(
            key: ValueKey('admin-map-${widget.item.id}'),
            styleString: resolveMapStyleString(),
            initialCameraPosition: CameraPosition(
              target: _initialCenter,
              zoom: 13.0,
            ),
            onMapCreated: (controller) {
              _controller = controller;
            },
            onStyleLoadedCallback: () {
              _styleLoaded = true;
              _redrawOverlays();
            },
            compassEnabled: true,
            rotateGesturesEnabled: false,
            myLocationEnabled: false,
          ),
          Positioned(
            left: 12,
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: cs.surface.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: cs.outlineVariant.withValues(alpha: 0.5),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _LegendDot(color: AppColors.primary, label: 'Stops'),
                  if (hasDrawn) ...[
                    const SizedBox(width: 12),
                    const _LegendDot(color: Color(0xFFD92D20), label: 'Drawn Fix'),
                  ],
                  if (hasPins) ...[
                    const SizedBox(width: 12),
                    const _LegendDot(color: Color(0xFFD97706), label: 'Current'),
                    const SizedBox(width: 12),
                    const _LegendDot(color: Color(0xFF16A34A), label: 'Suggested'),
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

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}
