import 'package:flutter/foundation.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

/// Reads which Shorebird patch (if any) the running app has installed.
abstract interface class PatchInfoReader {
  Future<int?> currentPatchNumber();
}

class ShorebirdPatchInfoReader implements PatchInfoReader {
  ShorebirdPatchInfoReader([ShorebirdUpdater? updater])
    : _updater = updater ?? ShorebirdUpdater();

  final ShorebirdUpdater _updater;

  @override
  Future<int?> currentPatchNumber() async {
    if (kIsWeb) return null;
    // Not available in debug builds or builds not created with Shorebird.
    if (!_updater.isAvailable) return null;
    try {
      return (await _updater.readCurrentPatch())?.number;
    } catch (_) {
      return null; // a diagnostics label must never break the screen
    }
  }
}
