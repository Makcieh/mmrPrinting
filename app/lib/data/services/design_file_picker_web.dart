import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'design_file_picker.dart';

Future<PickedDesignFile?> pickDesignFile({
  String? accept,
  bool captureCamera = false,
}) async {
  final completer = Completer<PickedDesignFile?>();
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = accept ?? DesignFilePicker.defaultAccept;
  if (captureCamera) {
    input.setAttribute('capture', 'environment');
  }

  input.onchange = (web.Event _) {
    final files = input.files;
    if (files == null || files.length == 0) {
      if (!completer.isCompleted) completer.complete(null);
      return;
    }
    final file = files.item(0);
    if (file == null) {
      if (!completer.isCompleted) completer.complete(null);
      return;
    }

    file.arrayBuffer().toDart.then((JSArrayBuffer buffer) {
      final bytes = buffer.toDart.asUint8List();
      final mime =
          file.type.isEmpty ? 'application/octet-stream' : file.type;
      if (!completer.isCompleted) {
        completer.complete(
          PickedDesignFile(
            name: file.name,
            bytes: Uint8List.fromList(bytes),
            mimeType: mime,
          ),
        );
      }
    }).catchError((Object _) {
      if (!completer.isCompleted) completer.complete(null);
    });
  }.toJS;

  input.oncancel = (web.Event _) {
    if (!completer.isCompleted) completer.complete(null);
  }.toJS;

  input.click();
  return completer.future;
}
