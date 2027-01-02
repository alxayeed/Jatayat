import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../features/fare_finder/domain/entities/estimated_fare_result.dart';
import '../../../features/route_explorer/domain/entities/bus_route/bus_route.dart';
import '../../../features/route_explorer/presentation/widgets/route_stop_item.dart';

class RouteTimeline extends StatelessWidget {
  final List<dynamic> stops; // Works with RouteStop, EstimatedSegmentStop, etc.
  final String? startStopId;
  final String? endStopId;

  const RouteTimeline({
    super.key,
    required this.stops,
    this.startStopId,
    this.endStopId,
  });

  bool _hasOfficialFare(dynamic stop) {
    if (stop is RouteStop) return stop.hasOfficialFare;
    if (stop is EstimatedSegmentStop) return stop.hasOfficialFare;
    return true;
  }

  bool _isGloballyOfficial(dynamic stop) {
    if (stop is RouteStop) return stop.isOfficial;
    if (stop is EstimatedSegmentStop) return stop.isOfficial;
    return true;
  }

  double? _lat(dynamic stop) {
    if (stop is RouteStop) return stop.lat;
    if (stop is EstimatedSegmentStop) return stop.lat;
    return null;
  }

  double? _lng(dynamic stop) {
    if (stop is RouteStop) return stop.lng;
    if (stop is EstimatedSegmentStop) return stop.lng;
    return null;
  }

  /// Projects each stop's real `(lat, lng)` onto the perpendicular axis of the
  /// route's start→end chord so the timeline curves left/right matching the
  /// route's actual geographic shape on the map (capped smoothly to `±14px`).
  List<double> _computeCurveOffsets() {
    final n = stops.length;
    if (n < 3) return List<double>.filled(n, 0.0);

    final lats = List<double?>.generate(n, (i) => _lat(stops[i]));
    final lngs = List<double?>.generate(n, (i) => _lng(stops[i]));

    int firstValid = -1;
    int lastValid = -1;
    for (var i = 0; i < n; i++) {
      if (lats[i] != null && lngs[i] != null) {
        if (firstValid == -1) firstValid = i;
        lastValid = i;
      }
    }
    if (firstValid == -1 || lastValid <= firstValid) {
      return List<double>.filled(n, 0.0);
    }

    final refLatRad = lats[firstValid]! * math.pi / 180.0;
    final cosLat = math.cos(refLatRad);

    double toX(int i) => (lngs[i]! - lngs[firstValid]!) * cosLat;
    double toY(int i) => lats[i]! - lats[firstValid]!;

    final chordX = toX(lastValid);
    final chordY = toY(lastValid);
    final chordLen = math.sqrt(chordX * chordX + chordY * chordY);
    if (chordLen < 1e-5) {
      return List<double>.filled(n, 0.0);
    }

    // Unit vector perpendicular to start→end chord.
    final perpX = chordY / chordLen;
    final perpY = -chordX / chordLen;

    final raw = List<double>.filled(n, 0.0);
    double maxAbs = 0.0;
    for (var i = 0; i < n; i++) {
      if (lats[i] != null && lngs[i] != null) {
        final dev = toX(i) * perpX + toY(i) * perpY;
        raw[i] = dev;
        final absDev = dev.abs();
        if (absDev > maxAbs) maxAbs = absDev;
      }
    }

    // Interpolate missing coordinates linearly between neighbors.
    for (var i = 0; i < n; i++) {
      if (lats[i] != null && lngs[i] != null) continue;
      if (i > 0 && i < n - 1) {
        raw[i] = (raw[i - 1] + raw[i + 1]) / 2;
      }
    }

    // Keep subtle, readable sway proportional to how curved the route really is.
    const maxSwayPx = 14.0;
    final effectiveScale = maxAbs < 1e-4
        ? 0.0
        : (maxSwayPx / math.max(maxAbs, chordLen * 0.14));

    final smoothed = List<double>.filled(n, 0.0);
    for (var i = 0; i < n; i++) {
      final v = (raw[i] * effectiveScale).clamp(-maxSwayPx, maxSwayPx);
      smoothed[i] = v;
    }

    // One light smoothing pass so GPS jitter never creates sharp zig-zags.
    final out = List<double>.from(smoothed);
    for (var i = 1; i < n - 1; i++) {
      out[i] = smoothed[i - 1] * 0.22 + smoothed[i] * 0.56 + smoothed[i + 1] * 0.22;
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isBn = l10n.localeName == 'bn';

    final int startIndex = startStopId != null
        ? stops.indexWhere((s) => s.stopId == startStopId)
        : 0;
    final int endIndex = endStopId != null
        ? stops.indexWhere((s) => s.stopId == endStopId)
        : stops.length - 1;

    final int lo = (startIndex != -1 && endIndex != -1)
        ? math.min(startIndex, endIndex)
        : -1;
    final int hi = (startIndex != -1 && endIndex != -1)
        ? math.max(startIndex, endIndex)
        : -1;

    final offsets = _computeCurveOffsets();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: stops.length,
        itemBuilder: (context, index) {
          final stop = stops[index];
          final bool isSelected = lo != -1 && index >= lo && index <= hi;
          final bool topSelected = lo != -1 && index > lo && index <= hi;
          final bool bottomSelected = lo != -1 && index >= lo && index < hi;

          final bool isTripStart =
              startStopId != null && stop.stopId == startStopId;
          final bool isTripEnd = endStopId != null && stop.stopId == endStopId;
          final bool isEdge = index == 0 || index == stops.length - 1;
          final bool hasOfficialFare = _hasOfficialFare(stop);
          final bool isGloballyOfficial = _isGloballyOfficial(stop);
          final String? badgeText = !isGloballyOfficial
              ? (isBn ? 'আনঅফিশিয়াল' : 'Unofficial')
              : (!hasOfficialFare ? (isBn ? 'আনু.' : 'Est.') : null);

          final nodeX = offsets[index];
          final topX = index > 0 ? (offsets[index - 1] + nodeX) / 2 : nodeX;
          final botX = index < stops.length - 1
              ? (nodeX + offsets[index + 1]) / 2
              : nodeX;

          return RouteStopItem(
            stopName: isBn ? stop.nameBn : (stop.nameEn ?? stop.nameBn),
            isFirst: index == 0,
            isLast: index == stops.length - 1,
            isSelected: isSelected,
            isSpecial: startStopId != null ? (isTripStart || isTripEnd) : isEdge,
            isTripStart: isTripStart,
            isTripEnd: isTripEnd,
            isOfficialCheckpoint: hasOfficialFare,
            isUnofficial: !isGloballyOfficial,
            badgeText: badgeText,
            topOffset: topX,
            nodeOffset: nodeX,
            bottomOffset: botX,
            topSelected: topSelected,
            bottomSelected: bottomSelected,
          );
        },
      ),
    );
  }
}
