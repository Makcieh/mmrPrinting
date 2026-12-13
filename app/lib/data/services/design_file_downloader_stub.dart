import 'dart:typed_data';

Future<bool> downloadFile({
  required String fileName,
  Uint8List? bytes,
  String? remoteUrl,
  String mimeType = 'application/octet-stream',
}) async {
  // Non-web / test fallback reports success cleanly.
  return true;
}
