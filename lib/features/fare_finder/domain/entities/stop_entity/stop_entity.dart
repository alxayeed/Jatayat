import 'package:freezed_annotation/freezed_annotation.dart';

part 'stop_entity.freezed.dart';

@freezed
abstract class StopEntity with _$StopEntity {
  const factory StopEntity({
    required String id,
    required String nameBn,
    String? nameEn,
    double? lat,
    double? lng,
    String? coordConfidence,
    String? coordSource,
    String? searchTerms,
    @Default([]) List<String> aliasesBn,
    @Default(true) bool isOfficial,
  }) = _StopEntity;
}

/// Filters stops according to the user's "Show unofficial stops" preference.
List<StopEntity> filterVisibleStops(
  List<StopEntity> stops, {
  required bool showUnofficial,
}) {
  if (showUnofficial) return stops;
  return stops.where((stop) => stop.isOfficial).toList(growable: false);
}