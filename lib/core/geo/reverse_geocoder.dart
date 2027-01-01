import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'geo_point.dart';

/// Lightweight reverse-geocoding helper backed by OpenStreetMap Nominatim.
///
/// Formats a concise human-readable place name (e.g. "Farmgate, Dhaka") so map
/// pins never surface ugly raw coordinates in the UI. Results are cached in
/// memory by rounded coordinate key to avoid redundant requests while panning.
class ReverseGeocoder {
  static const _baseUrl = 'https://nominatim.openstreetmap.org/reverse';
  static const _userAgent = 'JatayatApp/1.0 (https://jatayat.app; commuter fare lookup)';

  final http.Client _client;
  final Duration timeout;
  final Map<String, String> _cache = {};

  ReverseGeocoder({
    http.Client? client,
    this.timeout = const Duration(seconds: 4),
  }) : _client = client ?? http.Client();

  Future<String?> lookupPlaceName(GeoPoint point, {bool preferBangla = false}) async {
    if (!point.isValid) return null;

    final lang = preferBangla ? 'bn,en' : 'en,bn';
    final cacheKey = '${point.toCacheKey(precision: 4)}::$lang';
    final cached = _cache[cacheKey];
    if (cached != null) return cached;

    final uri = Uri.parse(
      '$_baseUrl?format=jsonv2&lat=${point.lat}&lon=${point.lng}&zoom=18&addressdetails=1',
    );

    try {
      final response = await _client.get(
        uri,
        headers: {
          'User-Agent': _userAgent,
          'Accept-Language': lang,
        },
      ).timeout(timeout);

      if (response.statusCode != 200) return null;

      final payload = jsonDecode(response.body) as Map<String, dynamic>;
      final formatted = formatNominatimPlaceName(payload);
      if (formatted != null && formatted.isNotEmpty) {
        _cache[cacheKey] = formatted;
      }
      return formatted;
    } catch (_) {
      return null;
    }
  }
}

/// Extracts a concise 1–2 part locality label from a Nominatim `jsonv2` payload.
String? formatNominatimPlaceName(Map<String, dynamic> payload) {
  final address = payload['address'] as Map<String, dynamic>?;
  final name = (payload['name'] as String?)?.trim();

  if (address == null) {
    if (name != null && name.isNotEmpty) return name;
    final display = (payload['display_name'] as String?)?.trim();
    if (display != null && display.isNotEmpty) {
      return display.split(',').take(2).map((s) => s.trim()).join(', ');
    }
    return null;
  }

  String? pick(List<String> keys) {
    for (final k in keys) {
      final v = (address[k] as String?)?.trim();
      if (v != null && v.isNotEmpty) return v;
    }
    return null;
  }

  final primary = (name != null && name.isNotEmpty)
      ? name
      : pick(const [
          'amenity',
          'bus_stop',
          'road',
          'neighbourhood',
          'suburb',
          'quarter',
          'village',
        ]);

  final secondary = pick(const [
    'suburb',
    'quarter',
    'neighbourhood',
    'city_district',
    'town',
    'city',
  ]);

  if (primary != null && secondary != null) {
    if (primary.toLowerCase() == secondary.toLowerCase() ||
        primary.toLowerCase().contains(secondary.toLowerCase())) {
      return primary;
    }
    return '$primary, $secondary';
  }
  return primary ?? secondary;
}
