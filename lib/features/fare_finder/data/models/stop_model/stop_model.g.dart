// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'stop_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_StopModel _$StopModelFromJson(Map<String, dynamic> json) => _StopModel(
  id: json['id'] as String,
  nameBn: json['name_bn'] as String,
  nameEn: json['name_en'] as String?,
  lat: (json['lat'] as num?)?.toDouble(),
  lng: (json['lng'] as num?)?.toDouble(),
  coordConfidence: json['coord_confidence'] as String?,
  coordSource: json['coord_source'] as String?,
  searchTerms: json['search_terms'] as String?,
  aliasesBn:
      (json['aliases_bn'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
  isOfficial: json['is_official'] as bool? ?? true,
);

Map<String, dynamic> _$StopModelToJson(_StopModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name_bn': instance.nameBn,
      'name_en': instance.nameEn,
      'lat': instance.lat,
      'lng': instance.lng,
      'coord_confidence': instance.coordConfidence,
      'coord_source': instance.coordSource,
      'search_terms': instance.searchTerms,
      'aliases_bn': instance.aliasesBn,
      'is_official': instance.isOfficial,
    };
