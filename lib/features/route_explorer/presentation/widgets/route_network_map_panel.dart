import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../../../core/config/map_config.dart';
import '../../../../core/geo/geo_point.dart';
import '../../../../core/geo/map_camera_bounds.dart';
import '../../../../core/providers/settings_provider.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/routing/route_polyline_loader.dart';
import '../../../../core/styles/app_colors.dart';
import '../../../feedback/presentation/providers/feedback_providers.dart';
import '../providers/route_network_provider.dart';

/// Embeddable interactive full-network route map panel used inside
/// `RouteListScreen`. Clicking any line on the map notifies [onSelectRoute]
/// with that route's ID; clicking empty map clears the selection.
///
/// Interactive controls (`Dim others` / `Hide others`, `Fit`, `Details →`,
/// `Clear`) live in a crisp bar *outside* the `MapLibreMap` widget so WebGL
/// `HtmlElementView` never intercepts button clicks on Flutter Web.
class RouteNetworkMapPanel extends ConsumerStatefulWidget {
  final List<RouteNetworkItem> routes;
  final String? selectedRouteId;
  final int fitNonce;
  final bool? hideUnselected;
  final ValueChanged<bool>? onHideUnselectedChanged;
  final bool showToolbar;
  final bool framed;
  final double bottomMapPadding;
  final VoidCallback? onRotateTap;
  final bool isLandscape;
  final void Function(String? routeId, {required bool fromMap}) onSelectRoute;

  const RouteNetworkMapPanel({
    super.key,
    required this.routes,
    required this.selectedRouteId,
    this.fitNonce = 0,
    this.hideUnselected,
    this.onHideUnselectedChanged,
    this.showToolbar = true,
    this.framed = true,
    this.bottomMapPadding = 36,
    this.onRotateTap,
    this.isLandscape = false,
    required this.onSelectRoute,
  });

  @override
  ConsumerState<RouteNetworkMapPanel> createState() =>
      _RouteNetworkMapPanelState();
}

class _RouteNetworkMapPanelState extends ConsumerState<RouteNetworkMapPanel> {
  static const _routesSourceId = 'network-routes-source';
  static const _routesLayerId = 'network-routes-layer';
  static const _hitLayerId = 'network-routes-hit-layer';
  static const _selectedSourceId = 'network-selected-source';
  static const _selectedCasingLayerId = 'network-selected-casing-layer';
  static const _selectedLineLayerId = 'network-selected-line-layer';
  static const _stopsSourceId = 'network-selected-stops-source';
  static const _stopsLayerId = 'network-selected-stops-layer';

  final GlobalKey _mapKey = GlobalKey();
  final Object _snapshotToken = Object();
  late LiveMapSnapshotRegistry _snapshotRegistry;

  MapLibreMapController? _controller;
  bool _styleLoaded = false;
  bool _layersAdded = false;
  bool _internalHideUnselected = false;
  bool _hydratingMissing = false;
  List<GeoPoint>? _selectedSnappedPolyline;
  String? _snappedForRouteId;

  @override
  void initState() {
    super.initState();
    _snapshotRegistry = ref.read(liveMapSnapshotRegistryProvider);
    _snapshotRegistry.register(_snapshotToken, _captureLiveSnapshot);
  }

  Future<LiveMapSnapshot?> _captureLiveSnapshot() async {
    final controller = _controller;
    if (!mounted || controller == null || !_styleLoaded) return null;
    if (ModalRoute.of(context)?.isCurrent == false) return null;
    final box = _mapKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize || box.size.isEmpty) return null;
    try {
      if (kIsWeb) {
        await ensureWebMapResized(controller);
      }
      final bytes = await controller.takeSnapshot();
      if (bytes.isEmpty) return null;
      ({double north, double south, double east, double west})? visibleBounds;
      try {
        final bearing = controller.cameraPosition?.bearing ?? 0.0;
        // Only emit axis-aligned bounds when north-up so projected GeoJSON
        // strokes match the rendered map without rotation skew.
        if (bearing.abs() < 1.0 || (bearing.abs() - 360.0).abs() < 1.0) {
          final region = await controller.getVisibleRegion();
          visibleBounds = (
            north: region.northeast.latitude,
            south: region.southwest.latitude,
            east: region.northeast.longitude,
            west: region.southwest.longitude,
          );
        }
      } catch (_) {
        // Keep screenshot even if bounds lookup fails transiently.
      }
      final borderRadius = widget.framed
          ? (widget.showToolbar
                ? const BorderRadius.vertical(top: Radius.circular(17))
                : BorderRadius.circular(17))
          : BorderRadius.zero;
      final camPos = controller.cameraPosition;
      final cameraCenter = camPos == null
          ? null
          : GeoPoint(camPos.target.latitude, camPos.target.longitude);
      final cameraZoom = camPos?.zoom;
      return LiveMapSnapshot(
        globalRect: box.localToGlobal(Offset.zero) & box.size,
        bytes: bytes,
        borderRadius: borderRadius,
        visibleBounds: visibleBounds,
        cameraCenter: cameraCenter,
        cameraZoom: cameraZoom,
      );
    } catch (_) {
      return null;
    }
  }

  bool get _hideUnselected => widget.hideUnselected ?? _internalHideUnselected;

  void _setHideUnselected(bool value) {
    if (widget.onHideUnselectedChanged != null) {
      widget.onHideUnselectedChanged!(value);
    } else {
      setState(() => _internalHideUnselected = value);
    }
    _applySelectionStyle();
  }

  RouteNetworkItem? get _selectedRoute {
    final id = widget.selectedRouteId;
    if (id == null) return null;
    for (final r in widget.routes) {
      if (r.id == id) return r;
    }
    return null;
  }

  @override
  void didUpdateWidget(covariant RouteNetworkMapPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final routesChanged = !identical(oldWidget.routes, widget.routes);
    final selectionChanged =
        oldWidget.selectedRouteId != widget.selectedRouteId;
    final hideChanged = oldWidget.hideUnselected != widget.hideUnselected;
    final shouldFit = oldWidget.fitNonce != widget.fitNonce;

    if (selectionChanged && widget.selectedRouteId != _snappedForRouteId) {
      _selectedSnappedPolyline = null;
      _snappedForRouteId = null;
    }

    if (!_styleLoaded) return;

    if (routesChanged) {
      _syncLayers().then((_) {
        if (selectionChanged || shouldFit || oldWidget.routes.isEmpty) {
          _fitSelectedOrAll();
        }
      });
    } else if (selectionChanged || hideChanged) {
      _applySelectionStyle().then((_) async {
        final sel = _selectedRoute;
        if (shouldFit) {
          await _fitSelectedOrAll();
        }
        if (selectionChanged && sel != null) {
          await _loadSnappedPolyline(sel);
        }
      });
    } else if (shouldFit) {
      _fitSelectedOrAll();
    }
  }

  @override
  void dispose() {
    _snapshotRegistry.unregister(_snapshotToken);
    _controller?.onFeatureTapped.remove(_onFeatureTapped);
    _controller = null;
    super.dispose();
  }

  Future<void> _onMapCreated(MapLibreMapController controller) async {
    _controller = controller;
    controller.onFeatureTapped.add(_onFeatureTapped);
    await ensureWebMapResized(controller);
  }

  Future<void> _onStyleLoaded() async {
    _styleLoaded = true;
    _layersAdded = false;
    final controller = _controller;
    if (controller != null) {
      await ensureWebMapResized(controller);
    }
    // Load precomputed road-snapped polylines before first paint so the
    // combined network view and individual selected route match immediately.
    await RoutePolylineLoader.shared.ensureBundledLoaded();
    if (!mounted) return;
    await _syncLayers();
    final sel = _selectedRoute;
    if (sel != null) {
      await _loadSnappedPolyline(sel);
    }
    await _fitSelectedOrAll();
    _hydrateMissingPolylines(widget.routes);
  }

  Map<String, dynamic> _buildRoutesGeoJson(List<RouteNetworkItem> items) {
    return {
      'type': 'FeatureCollection',
      'features': [
        for (final r in items)
          {
            'type': 'Feature',
            'id': r.id,
            'properties': {
              'route_id': r.id,
              'route_code': r.routeCode,
              'color': r.colorHex,
            },
            'geometry': {
              'type': 'LineString',
              'coordinates': [
                for (final p
                    in (RoutePolylineLoader.shared.getCached(r.points) ??
                        r.points))
                  [p.lng, p.lat],
              ],
            },
          },
      ],
    };
  }

  Map<String, dynamic> _buildSelectedGeoJson(RouteNetworkItem? route) {
    if (route == null) {
      return {'type': 'FeatureCollection', 'features': const []};
    }
    final pts =
        (_snappedForRouteId == route.id && _selectedSnappedPolyline != null)
        ? _selectedSnappedPolyline!
        : (RoutePolylineLoader.shared.getCached(route.points) ?? route.points);
    if (pts.length < 2) {
      return {'type': 'FeatureCollection', 'features': const []};
    }
    return {
      'type': 'FeatureCollection',
      'features': [
        {
          'type': 'Feature',
          'properties': {'route_id': route.id, 'color': route.colorHex},
          'geometry': {
            'type': 'LineString',
            'coordinates': [
              for (final p in pts) [p.lng, p.lat],
            ],
          },
        },
      ],
    };
  }

  Map<String, dynamic> _buildStopsGeoJson(RouteNetworkItem? route) {
    if (route == null) {
      return {'type': 'FeatureCollection', 'features': const []};
    }
    final n = route.stops.length;
    return {
      'type': 'FeatureCollection',
      'features': [
        for (var i = 0; i < n; i++)
          {
            'type': 'Feature',
            'properties': {
              'stop_id': route.stops[i].stopId,
              'color': i == 0
                  ? '#0F7B2D'
                  : (i == n - 1
                        ? '#D93025'
                        : (route.stops[i].isOfficial ? '#FFFFFF' : '#FFD600')),
              'stroke': i == 0 || i == n - 1
                  ? '#FFFFFF'
                  : (route.stops[i].isOfficial ? route.colorHex : '#8B6F00'),
              'radius': (i == 0 || i == n - 1) ? 7.0 : 4.5,
            },
            'geometry': {
              'type': 'Point',
              'coordinates': [route.stops[i].lng, route.stops[i].lat],
            },
          },
      ],
    };
  }

  Future<void> _syncLayers() async {
    final controller = _controller;
    if (controller == null || !_styleLoaded || widget.routes.isEmpty) return;

    try {
      if (!_layersAdded) {
        await controller.addGeoJsonSource(
          _routesSourceId,
          _buildRoutesGeoJson(widget.routes),
        );
        await controller.addLineLayer(
          _routesSourceId,
          _routesLayerId,
          const LineLayerProperties(
            lineColor: [Expressions.get, 'color'],
            lineWidth: 2.8,
            lineOpacity: 0.78,
            lineJoin: 'round',
            lineCap: 'round',
          ),
        );
        // Wide invisible hit layer makes thin transit lines easy to click on web & touch.
        await controller.addLineLayer(
          _routesSourceId,
          _hitLayerId,
          const LineLayerProperties(
            lineColor: '#000000',
            lineWidth: 16.0,
            lineOpacity: 0.01,
          ),
        );

        await controller.addGeoJsonSource(
          _selectedSourceId,
          _buildSelectedGeoJson(_selectedRoute),
        );
        await controller.addLineLayer(
          _selectedSourceId,
          _selectedCasingLayerId,
          const LineLayerProperties(
            lineColor: '#0B1F10',
            lineWidth: 9.0,
            lineOpacity: 0.42,
            lineJoin: 'round',
            lineCap: 'round',
          ),
          enableInteraction: false,
        );
        await controller.addLineLayer(
          _selectedSourceId,
          _selectedLineLayerId,
          const LineLayerProperties(
            lineColor: [Expressions.get, 'color'],
            lineWidth: 5.2,
            lineOpacity: 1.0,
            lineJoin: 'round',
            lineCap: 'round',
          ),
          enableInteraction: false,
        );

        await controller.addGeoJsonSource(
          _stopsSourceId,
          _buildStopsGeoJson(_selectedRoute),
        );
        await controller.addCircleLayer(
          _stopsSourceId,
          _stopsLayerId,
          const CircleLayerProperties(
            circleColor: [Expressions.get, 'color'],
            circleRadius: [Expressions.get, 'radius'],
            circleStrokeColor: [Expressions.get, 'stroke'],
            circleStrokeWidth: 2.0,
          ),
          enableInteraction: false,
        );
        _layersAdded = true;
      } else {
        await controller.setGeoJsonSource(
          _routesSourceId,
          _buildRoutesGeoJson(widget.routes),
        );
      }

      await _applySelectionStyle();
    } catch (_) {
      // Ignore transient teardown errors while navigating away.
    }
  }

  Future<void> _applySelectionStyle() async {
    final controller = _controller;
    if (controller == null || !_styleLoaded || !_layersAdded) return;

    final selected = _selectedRoute;
    try {
      if (selected == null) {
        await controller.setLayerProperties(
          _routesLayerId,
          const LineLayerProperties(
            lineColor: [Expressions.get, 'color'],
            lineWidth: 2.8,
            lineOpacity: 0.78,
          ),
        );
      } else {
        await controller.setLayerProperties(
          _routesLayerId,
          LineLayerProperties(
            lineColor: _hideUnselected ? [Expressions.get, 'color'] : '#8E9992',
            lineWidth: _hideUnselected ? 0.0 : 2.0,
            lineOpacity: _hideUnselected ? 0.0 : 0.28,
          ),
        );
      }

      await controller.setGeoJsonSource(
        _selectedSourceId,
        _buildSelectedGeoJson(selected),
      );
      await controller.setGeoJsonSource(
        _stopsSourceId,
        _buildStopsGeoJson(selected),
      );
    } catch (_) {
      // Ignore transient teardown errors.
    }
  }

  Future<void> _loadSnappedPolyline(RouteNetworkItem route) async {
    final cached = RoutePolylineLoader.shared.getCached(route.points);
    if (cached != null) {
      if (!mounted || widget.selectedRouteId != route.id) return;
      _snappedForRouteId = route.id;
      _selectedSnappedPolyline = cached;
      await _applySelectionStyle();
      return;
    }

    if (route.points.length < 2 || route.points.length > 80) return;
    final road = await RoutePolylineLoader.shared.loadRoadPolyline(
      route.points,
    );
    if (!mounted ||
        widget.selectedRouteId != route.id ||
        identical(road, route.points)) {
      return;
    }
    _snappedForRouteId = route.id;
    _selectedSnappedPolyline = road;
    // Keep the combined network layer in sync with the newly snapped route.
    await _refreshRoutesSource();
    await _applySelectionStyle();
  }

  Future<void> _refreshRoutesSource() async {
    final controller = _controller;
    if (controller == null || !_styleLoaded || !_layersAdded || !mounted) {
      return;
    }
    try {
      await controller.setGeoJsonSource(
        _routesSourceId,
        _buildRoutesGeoJson(widget.routes),
      );
    } catch (_) {
      // Ignore transient teardown errors.
    }
  }

  /// Lazily snaps any routes whose stop coordinates changed since the bundled
  /// asset was generated (usually 0 routes), keeping the combined view accurate
  /// automatically whenever DB routes are updated.
  Future<void> _hydrateMissingPolylines(List<RouteNetworkItem> routes) async {
    if (_hydratingMissing || routes.isEmpty) return;
    final missing = routes
        .where(
          (r) =>
              r.points.length >= 2 &&
              RoutePolylineLoader.shared.getCached(r.points) == null,
        )
        .toList(growable: false);
    if (missing.isEmpty) return;

    _hydratingMissing = true;
    try {
      var updatedAny = false;
      for (final route in missing) {
        if (!mounted || !_styleLoaded || !_layersAdded) return;
        final road = await RoutePolylineLoader.shared.loadRoadPolyline(
          route.points,
        );
        if (!identical(road, route.points)) {
          updatedAny = true;
          if (widget.selectedRouteId == route.id) {
            _snappedForRouteId = route.id;
            _selectedSnappedPolyline = road;
          }
        }
        // Gentle pacing avoids rate-limiting the public OSRM host when several
        // routes change at once before the bundled asset is regenerated.
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      if (updatedAny && mounted && _styleLoaded && _layersAdded) {
        await _refreshRoutesSource();
        if (widget.selectedRouteId != null) {
          await _applySelectionStyle();
        }
      }
    } finally {
      _hydratingMissing = false;
    }
  }

  void _onFeatureTapped(
    math.Point<double> point,
    LatLng coordinates,
    String id,
    String layerId,
    Annotation? annotation,
  ) {
    if (layerId != _routesLayerId && layerId != _hitLayerId) return;
    if (widget.routes.any((r) => r.id == id)) {
      final nextId = id == widget.selectedRouteId ? null : id;
      widget.onSelectRoute(nextId, fromMap: true);
    }
  }

  Future<void> _onMapClick(
    math.Point<double> point,
    LatLng coordinates,
  ) async {
    final controller = _controller;
    if (controller == null || !_layersAdded) return;
    try {
      final hitRect = Rect.fromCenter(
        center: Offset(point.x, point.y),
        width: 18,
        height: 18,
      );
      final features = await controller.queryRenderedFeaturesInRect(
        hitRect,
        const [_hitLayerId],
        null,
      );
      if (features.isEmpty) {
        if (widget.selectedRouteId != null) {
          widget.onSelectRoute(null, fromMap: true);
        }
        return;
      }

      String? hitRouteId;
      for (final f in features) {
        if (f is Map) {
          final props = f['properties'];
          if (props is Map && props['route_id'] is String) {
            hitRouteId = props['route_id'] as String;
            break;
          }
          if (f['id'] is String) {
            hitRouteId = f['id'] as String;
            break;
          }
        }
      }
      if (hitRouteId != null) {
        final nextId = hitRouteId == widget.selectedRouteId ? null : hitRouteId;
        widget.onSelectRoute(nextId, fromMap: true);
      }
    } catch (_) {
      // Ignore transient query errors.
    }
  }

  Future<void> _fitSelectedOrAll() async {
    final controller = _controller;
    if (controller == null) return;
    final selected = _selectedRoute;
    final pts = <GeoPoint>[
      if (selected != null)
        ...((_snappedForRouteId == selected.id &&
                    _selectedSnappedPolyline != null)
                ? _selectedSnappedPolyline!
                : selected.points)
      else
        for (final r in widget.routes) ...r.points,
    ];
    if (pts.isEmpty) return;

    await fitMapToPoints(
      controller,
      pts,
      viewportSize: MediaQuery.maybeSizeOf(context),
      padding: EdgeInsets.fromLTRB(32, 36, 32, widget.bottomMapPadding),
      animate: false,
    );
  }

  List<GeoPoint> _initialPoints() {
    final sel = _selectedRoute;
    if (sel != null) return sel.points;
    return [for (final r in widget.routes) ...r.points];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isBn = ref.watch(settingsProvider).locale.languageCode == 'bn';
    final selected = _selectedRoute;

    final mapView = KeyedSubtree(
      key: _mapKey,
      child: MapLibreMap(
        styleString: resolveMapStyleString(),
        initialCameraPosition: initialCameraPositionForPoints(
          _initialPoints(),
          viewportSize: MediaQuery.maybeSizeOf(context),
          padding: EdgeInsets.fromLTRB(32, 36, 32, widget.bottomMapPadding),
        ),
        onMapCreated: _onMapCreated,
        onStyleLoadedCallback: _onStyleLoaded,
        onMapClick: _onMapClick,
        trackCameraPosition: true,
      ),
    );

    if (!widget.showToolbar && !widget.framed) {
      return mapView;
    }

    return Container(
      decoration: widget.framed
          ? BoxDecoration(
              color: theme.colorScheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            )
          : null,
      clipBehavior: widget.framed ? Clip.antiAlias : Clip.none,
      child: Column(
        children: [
          Expanded(child: mapView),
          if (widget.showToolbar)
            // Crisp toolbar strip outside the WebGL canvas so buttons always
            // receive clicks cleanly on both Web and mobile.
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLowest,
                border: Border(
                  top: BorderSide(color: theme.colorScheme.outlineVariant),
                ),
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 3,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _ModeChip(
                              label: isBn ? 'হালকা' : 'Dim others',
                              selected: !_hideUnselected,
                              onTap: () {
                                if (!_hideUnselected) return;
                                _setHideUnselected(false);
                              },
                            ),
                            const SizedBox(width: 2),
                            _ModeChip(
                              label: isBn ? 'লুকান' : 'Hide others',
                              selected: _hideUnselected,
                              onTap: () {
                                if (_hideUnselected) return;
                                _setHideUnselected(true);
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        tooltip: isBn ? 'ফিট করুন' : 'Fit bounds',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.fit_screen_rounded, size: 18),
                        onPressed: _fitSelectedOrAll,
                      ),
                      if (widget.onRotateTap != null)
                        IconButton(
                          tooltip: widget.isLandscape
                              ? (isBn ? 'পোর্ট্রেট ভিউ' : 'Portrait view')
                              : (isBn ? 'ল্যান্ডস্কেপ ভিউ' : 'Landscape view'),
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            widget.isLandscape
                                ? Icons.stay_current_portrait_rounded
                                : Icons.stay_current_landscape_rounded,
                            size: 18,
                          ),
                          onPressed: widget.onRotateTap,
                        ),
                    ],
                  ),
                  if (selected != null)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: selected.color,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(
                            selected.routeCode,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 220),
                          child: Text(
                            isBn
                                ? selected.nameBn
                                : (selected.nameEn ?? selected.nameBn),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 2),
                        TextButton(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () => context.push(
                            '${AppRoutes.routeDetails}/${selected.id}'
                            '?code=${Uri.encodeComponent(selected.routeCode)}',
                          ),
                          child: Text(isBn ? 'বিস্তারিত →' : 'Details →'),
                        ),
                        IconButton(
                          tooltip: isBn ? 'সব দেখান' : 'Show all',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            widget.onSelectRoute(null, fromMap: false);
                          },
                        ),
                      ],
                    )
                  else
                    Text(
                      isBn
                          ? 'লাইন বা রুটে ক্লিক করে হাইলাইট করুন'
                          : 'Click any line or route below to highlight',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: selected ? Colors.white : theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
