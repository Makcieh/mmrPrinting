import 'dart:typed_data';

import 'qr_scanner_service_stub.dart'
    if (dart.library.js_interop) 'qr_scanner_service_web.dart' as impl;

/// Decodes a QR code string from image bytes on Web browsers supporting
/// the standard `BarcodeDetector` API (Chrome / Edge / Android Chrome),
/// returning `null` cleanly when unsupported or no QR code is detected.
abstract final class QrScannerService {
  static Future<String?> detectQrFromImageBytes(
    Uint8List bytes, {
    String mimeType = 'image/jpeg',
  }) =>
      impl.detectQrFromImageBytes(bytes, mimeType: mimeType);
}
