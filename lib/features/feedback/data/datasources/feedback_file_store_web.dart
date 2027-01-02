import 'dart:typed_data';

// In-memory store on Web so queued screenshots survive within the session
// without relying on dart:io or path_provider.
final Map<String, Uint8List> _webScreenshots = {};

Future<String?> persistFeedbackScreenshot(String id, Uint8List bytes) async {
  final key = 'mem://$id.jpg';
  _webScreenshots[key] = bytes;
  return key;
}

Future<Uint8List?> readFeedbackScreenshot(String? filePath) async {
  if (filePath == null || filePath.isEmpty) return null;
  return _webScreenshots[filePath];
}

Future<void> deleteFeedbackScreenshot(String? filePath) async {
  if (filePath == null || filePath.isEmpty) return;
  _webScreenshots.remove(filePath);
}
