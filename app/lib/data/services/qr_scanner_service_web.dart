import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

Future<String?> detectQrFromImageBytes(
  Uint8List bytes, {
  String mimeType = 'image/jpeg',
}) async {
  try {
    final ctor = web.window.getProperty('BarcodeDetector'.toJS);
    if (ctor == null || ctor.isUndefinedOrNull) return null;

    final options = <String, Object>{
      'formats': ['qr_code'],
    }.jsify();
    final detector = (ctor as JSFunction).callAsConstructor<JSObject>(options);

    final blob = web.Blob(
      [bytes.toJS].toJS,
      web.BlobPropertyBag(type: mimeType),
    );
    final bitmap = await web.window.createImageBitmap(blob).toDart;
    final resultsPromise =
        detector.callMethod<JSPromise<JSArray<JSObject>>>('detect'.toJS, bitmap);
    final results = (await resultsPromise.toDart).toDart;
    if (results.isEmpty) return null;

    final rawValue = results.first.getProperty('rawValue'.toJS);
    if (rawValue != null && !rawValue.isUndefinedOrNull) {
      return (rawValue as JSString).toDart;
    }
  } catch (_) {}
  return null;
}
