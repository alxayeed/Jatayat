import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<String?> persistFeedbackScreenshot(String id, Uint8List bytes) async {
  try {
    final dir = await getApplicationSupportDirectory();
    final queueDir = Directory(p.join(dir.path, 'feedback_queue'));
    if (!await queueDir.exists()) {
      await queueDir.create(recursive: true);
    }
    final file = File(p.join(queueDir.path, '$id.jpg'));
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  } catch (_) {
    return null;
  }
}

Future<Uint8List?> readFeedbackScreenshot(String? filePath) async {
  if (filePath == null || filePath.isEmpty) return null;
  try {
    final file = File(filePath);
    if (!await file.exists()) return null;
    return await file.readAsBytes();
  } catch (_) {
    return null;
  }
}

Future<void> deleteFeedbackScreenshot(String? filePath) async {
  if (filePath == null || filePath.isEmpty) return;
  try {
    final file = File(filePath);
    if (await file.exists()) await file.delete();
  } catch (_) {
    // Best-effort cleanup of temp file.
  }
}
