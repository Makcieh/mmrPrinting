import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

Future<bool> downloadFile({
  required String fileName,
  Uint8List? bytes,
  String? remoteUrl,
  String mimeType = 'application/octet-stream',
}) async {
  String? objectUrl;
  try {
    final anchor = web.HTMLAnchorElement()..download = fileName;
    if (bytes != null && bytes.isNotEmpty) {
      final parts = <JSAny>[bytes.toJS].toJS;
      final blob = web.Blob(parts, web.BlobPropertyBag(type: mimeType));
      objectUrl = web.URL.createObjectURL(blob);
      anchor.href = objectUrl;
    } else if (remoteUrl != null && remoteUrl.isNotEmpty) {
      anchor.href = remoteUrl;
      anchor.target = '_blank';
      anchor.rel = 'noopener';
    } else {
      return false;
    }
    web.document.body?.appendChild(anchor);
    anchor.click();
    anchor.remove();
    return true;
  } catch (_) {
    return false;
  } finally {
    if (objectUrl != null) {
      web.URL.revokeObjectURL(objectUrl);
    }
  }
}
