import 'dart:typed_data';

import 'design_file_downloader_stub.dart'
    if (dart.library.js_interop) 'design_file_downloader_web.dart' as impl;

/// Pure-Dart browser file downloader using `package:web` (`Blob` + object URL),
/// with a safe non-blocking stub on VM/tests (zero Windows native plugin symlinks).
abstract final class DesignFileDownloader {
  /// Triggers a real file download in the browser from in-memory [bytes] or
  /// a [remoteUrl] (e.g. Cloudflare Worker `/api/files/...`).
  static Future<bool> download({
    required String fileName,
    Uint8List? bytes,
    String? remoteUrl,
    String mimeType = 'application/octet-stream',
  }) {
    return impl.downloadFile(
      fileName: fileName,
      bytes: bytes,
      remoteUrl: remoteUrl,
      mimeType: mimeType,
    );
  }
}
