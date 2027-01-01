import 'package:freezed_annotation/freezed_annotation.dart';

part 'bus_route.freezed.dart';
part 'bus_route.g.dart';

// 1. The Stop Entity (Represents the sequential stops)
@freezed
abstract class RouteStop with _$RouteStop {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory RouteStop({
    required String stopId,
    required String nameBn,
    required int sequenceOrder,
    required double cumulativeDistanceKm,
    String? nameEn,
    double? lat,
    double? lng,
    String? coordConfidence,
    String? coordSource,
    @Default(true) bool isOfficial,
    @Default(true) bool hasOfficialFare,
  }) = _RouteStop;

  factory RouteStop.fromJson(Map<String, dynamic> json) => _$RouteStopFromJson(json);
}

// 2. The Main Route Entity
@freezed
abstract class BusRoute with _$BusRoute {
  const BusRoute._();

  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory BusRoute({
    required String id, // Strongly recommended to keep for DB lookups
    required String routeCode,
    required String nameBn,
    String? nameEn,
    required double totalDistanceKm,
    required int totalStops,
    int? officialStopCount,
    int? unofficialStopCount,
    required String region,

    int? pdfPageNumber,
    String? pdfUrl,
    String? btrcUrl,
    double? baseFarePerKm,
    int? minimumFare,
    DateTime? issuedDate,

    // The missing stops! Defaults to empty for the summary list view.
    @Default([]) List<RouteStop> stops,
  }) = _BusRoute;

  factory BusRoute.fromJson(Map<String, dynamic> json) => _$BusRouteFromJson(json);

  /// Returns the stop count matching the user's unofficial-stop visibility setting.
  int stopCountFor({required bool showUnofficial}) =>
      showUnofficial ? totalStops : (officialStopCount ?? totalStops);
}

/// Filters route stops according to the user's "Show unofficial stops" preference.
/// Official stops missing from this route's PDF (`isOfficial == true, hasOfficialFare == false`)
/// stay visible because they are official BRTA stops globally.
List<RouteStop> filterVisibleRouteStops(
  List<RouteStop> stops, {
  required bool showUnofficial,
}) {
  if (showUnofficial) return stops;
  return stops.where((stop) => stop.isOfficial).toList(growable: false);
}