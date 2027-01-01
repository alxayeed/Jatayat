// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bus_route_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_RouteStopModel _$RouteStopModelFromJson(Map<String, dynamic> json) =>
    _RouteStopModel(
      stopId: json['stop_id'] as String,
      nameBn: json['name_bn'] as String,
      sequenceOrder: (json['sequence_order'] as num).toInt(),
      cumulativeDistanceKm: (json['cumulative_distance_km'] as num).toDouble(),
      nameEn: json['name_en'] as String?,
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
      coordConfidence: json['coord_confidence'] as String?,
      coordSource: json['coord_source'] as String?,
      isOfficial: json['is_official'] as bool? ?? true,
      hasOfficialFare: json['has_official_fare'] as bool? ?? true,
    );

Map<String, dynamic> _$RouteStopModelToJson(_RouteStopModel instance) =>
    <String, dynamic>{
      'stop_id': instance.stopId,
      'name_bn': instance.nameBn,
      'sequence_order': instance.sequenceOrder,
      'cumulative_distance_km': instance.cumulativeDistanceKm,
      'name_en': instance.nameEn,
      'lat': instance.lat,
      'lng': instance.lng,
      'coord_confidence': instance.coordConfidence,
      'coord_source': instance.coordSource,
      'is_official': instance.isOfficial,
      'has_official_fare': instance.hasOfficialFare,
    };

_BusRouteModel _$BusRouteModelFromJson(Map<String, dynamic> json) =>
    _BusRouteModel(
      id: json['id'] as String,
      routeCode: json['route_code'] as String,
      nameBn: json['name_bn'] as String,
      nameEn: json['name_en'] as String?,
      totalDistanceKm: (json['total_distance_km'] as num).toDouble(),
      totalStops: (json['total_stops'] as num).toInt(),
      officialStopCount: (json['official_stop_count'] as num?)?.toInt(),
      unofficialStopCount: (json['unofficial_stop_count'] as num?)?.toInt(),
      region: json['region'] as String,
      pdfPageNumber: (json['pdf_page_number'] as num?)?.toInt(),
      pdfUrl: json['pdf_url'] as String?,
      btrcUrl: json['btrc_url'] as String?,
      baseFarePerKm: (json['base_fare_per_km'] as num?)?.toDouble(),
      minimumFare: (json['minimum_fare'] as num?)?.toInt(),
      issuedDate: json['issued_date'] == null
          ? null
          : DateTime.parse(json['issued_date'] as String),
      stops:
          (json['stops'] as List<dynamic>?)
              ?.map((e) => RouteStopModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );

Map<String, dynamic> _$BusRouteModelToJson(_BusRouteModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'route_code': instance.routeCode,
      'name_bn': instance.nameBn,
      'name_en': instance.nameEn,
      'total_distance_km': instance.totalDistanceKm,
      'total_stops': instance.totalStops,
      'official_stop_count': instance.officialStopCount,
      'unofficial_stop_count': instance.unofficialStopCount,
      'region': instance.region,
      'pdf_page_number': instance.pdfPageNumber,
      'pdf_url': instance.pdfUrl,
      'btrc_url': instance.btrcUrl,
      'base_fare_per_km': instance.baseFarePerKm,
      'minimum_fare': instance.minimumFare,
      'issued_date': instance.issuedDate?.toIso8601String(),
      'stops': instance.stops,
    };
