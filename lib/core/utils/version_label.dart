/// "1.1.0+21" or, when a Shorebird patch is installed, "1.1.0+21 · Patch 1".
String versionLabel({
  required String version,
  required String build,
  int? patch,
  required String patchWord,
}) {
  final base = '$version+$build';
  if (patch == null || patch <= 0) return base;
  return '$base · $patchWord $patch';
}
