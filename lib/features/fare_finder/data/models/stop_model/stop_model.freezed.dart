// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'stop_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$StopModel {

 String get id; String get nameBn; String? get nameEn; double? get lat; double? get lng; String? get coordConfidence; String? get coordSource; String? get searchTerms; List<String> get aliasesBn; bool get isOfficial;
/// Create a copy of StopModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StopModelCopyWith<StopModel> get copyWith => _$StopModelCopyWithImpl<StopModel>(this as StopModel, _$identity);

  /// Serializes this StopModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StopModel&&(identical(other.id, id) || other.id == id)&&(identical(other.nameBn, nameBn) || other.nameBn == nameBn)&&(identical(other.nameEn, nameEn) || other.nameEn == nameEn)&&(identical(other.lat, lat) || other.lat == lat)&&(identical(other.lng, lng) || other.lng == lng)&&(identical(other.coordConfidence, coordConfidence) || other.coordConfidence == coordConfidence)&&(identical(other.coordSource, coordSource) || other.coordSource == coordSource)&&(identical(other.searchTerms, searchTerms) || other.searchTerms == searchTerms)&&const DeepCollectionEquality().equals(other.aliasesBn, aliasesBn)&&(identical(other.isOfficial, isOfficial) || other.isOfficial == isOfficial));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,nameBn,nameEn,lat,lng,coordConfidence,coordSource,searchTerms,const DeepCollectionEquality().hash(aliasesBn),isOfficial);

@override
String toString() {
  return 'StopModel(id: $id, nameBn: $nameBn, nameEn: $nameEn, lat: $lat, lng: $lng, coordConfidence: $coordConfidence, coordSource: $coordSource, searchTerms: $searchTerms, aliasesBn: $aliasesBn, isOfficial: $isOfficial)';
}


}

/// @nodoc
abstract mixin class $StopModelCopyWith<$Res>  {
  factory $StopModelCopyWith(StopModel value, $Res Function(StopModel) _then) = _$StopModelCopyWithImpl;
@useResult
$Res call({
 String id, String nameBn, String? nameEn, double? lat, double? lng, String? coordConfidence, String? coordSource, String? searchTerms, List<String> aliasesBn, bool isOfficial
});




}
/// @nodoc
class _$StopModelCopyWithImpl<$Res>
    implements $StopModelCopyWith<$Res> {
  _$StopModelCopyWithImpl(this._self, this._then);

  final StopModel _self;
  final $Res Function(StopModel) _then;

/// Create a copy of StopModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? nameBn = null,Object? nameEn = freezed,Object? lat = freezed,Object? lng = freezed,Object? coordConfidence = freezed,Object? coordSource = freezed,Object? searchTerms = freezed,Object? aliasesBn = null,Object? isOfficial = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,nameBn: null == nameBn ? _self.nameBn : nameBn // ignore: cast_nullable_to_non_nullable
as String,nameEn: freezed == nameEn ? _self.nameEn : nameEn // ignore: cast_nullable_to_non_nullable
as String?,lat: freezed == lat ? _self.lat : lat // ignore: cast_nullable_to_non_nullable
as double?,lng: freezed == lng ? _self.lng : lng // ignore: cast_nullable_to_non_nullable
as double?,coordConfidence: freezed == coordConfidence ? _self.coordConfidence : coordConfidence // ignore: cast_nullable_to_non_nullable
as String?,coordSource: freezed == coordSource ? _self.coordSource : coordSource // ignore: cast_nullable_to_non_nullable
as String?,searchTerms: freezed == searchTerms ? _self.searchTerms : searchTerms // ignore: cast_nullable_to_non_nullable
as String?,aliasesBn: null == aliasesBn ? _self.aliasesBn : aliasesBn // ignore: cast_nullable_to_non_nullable
as List<String>,isOfficial: null == isOfficial ? _self.isOfficial : isOfficial // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [StopModel].
extension StopModelPatterns on StopModel {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StopModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StopModel() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StopModel value)  $default,){
final _that = this;
switch (_that) {
case _StopModel():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StopModel value)?  $default,){
final _that = this;
switch (_that) {
case _StopModel() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String nameBn,  String? nameEn,  double? lat,  double? lng,  String? coordConfidence,  String? coordSource,  String? searchTerms,  List<String> aliasesBn,  bool isOfficial)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StopModel() when $default != null:
return $default(_that.id,_that.nameBn,_that.nameEn,_that.lat,_that.lng,_that.coordConfidence,_that.coordSource,_that.searchTerms,_that.aliasesBn,_that.isOfficial);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String nameBn,  String? nameEn,  double? lat,  double? lng,  String? coordConfidence,  String? coordSource,  String? searchTerms,  List<String> aliasesBn,  bool isOfficial)  $default,) {final _that = this;
switch (_that) {
case _StopModel():
return $default(_that.id,_that.nameBn,_that.nameEn,_that.lat,_that.lng,_that.coordConfidence,_that.coordSource,_that.searchTerms,_that.aliasesBn,_that.isOfficial);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String nameBn,  String? nameEn,  double? lat,  double? lng,  String? coordConfidence,  String? coordSource,  String? searchTerms,  List<String> aliasesBn,  bool isOfficial)?  $default,) {final _that = this;
switch (_that) {
case _StopModel() when $default != null:
return $default(_that.id,_that.nameBn,_that.nameEn,_that.lat,_that.lng,_that.coordConfidence,_that.coordSource,_that.searchTerms,_that.aliasesBn,_that.isOfficial);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _StopModel extends StopModel {
  const _StopModel({required this.id, required this.nameBn, this.nameEn, this.lat, this.lng, this.coordConfidence, this.coordSource, this.searchTerms, final  List<String> aliasesBn = const [], this.isOfficial = true}): _aliasesBn = aliasesBn,super._();
  factory _StopModel.fromJson(Map<String, dynamic> json) => _$StopModelFromJson(json);

@override final  String id;
@override final  String nameBn;
@override final  String? nameEn;
@override final  double? lat;
@override final  double? lng;
@override final  String? coordConfidence;
@override final  String? coordSource;
@override final  String? searchTerms;
 final  List<String> _aliasesBn;
@override@JsonKey() List<String> get aliasesBn {
  if (_aliasesBn is EqualUnmodifiableListView) return _aliasesBn;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_aliasesBn);
}

@override@JsonKey() final  bool isOfficial;

/// Create a copy of StopModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StopModelCopyWith<_StopModel> get copyWith => __$StopModelCopyWithImpl<_StopModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StopModelToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _StopModel&&(identical(other.id, id) || other.id == id)&&(identical(other.nameBn, nameBn) || other.nameBn == nameBn)&&(identical(other.nameEn, nameEn) || other.nameEn == nameEn)&&(identical(other.lat, lat) || other.lat == lat)&&(identical(other.lng, lng) || other.lng == lng)&&(identical(other.coordConfidence, coordConfidence) || other.coordConfidence == coordConfidence)&&(identical(other.coordSource, coordSource) || other.coordSource == coordSource)&&(identical(other.searchTerms, searchTerms) || other.searchTerms == searchTerms)&&const DeepCollectionEquality().equals(other._aliasesBn, _aliasesBn)&&(identical(other.isOfficial, isOfficial) || other.isOfficial == isOfficial));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,nameBn,nameEn,lat,lng,coordConfidence,coordSource,searchTerms,const DeepCollectionEquality().hash(_aliasesBn),isOfficial);

@override
String toString() {
  return 'StopModel(id: $id, nameBn: $nameBn, nameEn: $nameEn, lat: $lat, lng: $lng, coordConfidence: $coordConfidence, coordSource: $coordSource, searchTerms: $searchTerms, aliasesBn: $aliasesBn, isOfficial: $isOfficial)';
}


}

/// @nodoc
abstract mixin class _$StopModelCopyWith<$Res> implements $StopModelCopyWith<$Res> {
  factory _$StopModelCopyWith(_StopModel value, $Res Function(_StopModel) _then) = __$StopModelCopyWithImpl;
@override @useResult
$Res call({
 String id, String nameBn, String? nameEn, double? lat, double? lng, String? coordConfidence, String? coordSource, String? searchTerms, List<String> aliasesBn, bool isOfficial
});




}
/// @nodoc
class __$StopModelCopyWithImpl<$Res>
    implements _$StopModelCopyWith<$Res> {
  __$StopModelCopyWithImpl(this._self, this._then);

  final _StopModel _self;
  final $Res Function(_StopModel) _then;

/// Create a copy of StopModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? nameBn = null,Object? nameEn = freezed,Object? lat = freezed,Object? lng = freezed,Object? coordConfidence = freezed,Object? coordSource = freezed,Object? searchTerms = freezed,Object? aliasesBn = null,Object? isOfficial = null,}) {
  return _then(_StopModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,nameBn: null == nameBn ? _self.nameBn : nameBn // ignore: cast_nullable_to_non_nullable
as String,nameEn: freezed == nameEn ? _self.nameEn : nameEn // ignore: cast_nullable_to_non_nullable
as String?,lat: freezed == lat ? _self.lat : lat // ignore: cast_nullable_to_non_nullable
as double?,lng: freezed == lng ? _self.lng : lng // ignore: cast_nullable_to_non_nullable
as double?,coordConfidence: freezed == coordConfidence ? _self.coordConfidence : coordConfidence // ignore: cast_nullable_to_non_nullable
as String?,coordSource: freezed == coordSource ? _self.coordSource : coordSource // ignore: cast_nullable_to_non_nullable
as String?,searchTerms: freezed == searchTerms ? _self.searchTerms : searchTerms // ignore: cast_nullable_to_non_nullable
as String?,aliasesBn: null == aliasesBn ? _self._aliasesBn : aliasesBn // ignore: cast_nullable_to_non_nullable
as List<String>,isOfficial: null == isOfficial ? _self.isOfficial : isOfficial // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
