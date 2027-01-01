import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Resolves the MapLibre style string.
///
/// Uses `MAP_STYLE_URL` from `.env` when configured (for custom MapTiler,
/// Stadia, or self-hosted styles). Defaults to OpenFreeMap's `liberty` vector
/// style — zero API key required, crisp DPI-independent roads, parks, water,
/// and labels comparable to Google Maps.
const String _defaultVectorStyleUrl = 'https://tiles.openfreemap.org/styles/liberty';

String resolveMapStyleString() {
  final configured = dotenv.env['MAP_STYLE_URL']?.trim();
  if (configured != null && configured.isNotEmpty) {
    return configured;
  }
  return _defaultVectorStyleUrl;
}
