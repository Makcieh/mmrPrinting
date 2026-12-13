import 'dart:typed_data';

import 'design_file_picker_stub.dart'
    if (dart.library.js_interop) 'design_file_picker_web.dart' as impl;

class PickedDesignFile {
  const PickedDesignFile({
    required this.name,
    required this.bytes,
    required this.mimeType,
  });

  final String name;
  final Uint8List bytes;
  final String mimeType;

  int get sizeBytes => bytes.length;

  String get extension {
    final idx = name.lastIndexOf('.');
    if (idx == -1 || idx == name.length - 1) return '';
    return name.substring(idx + 1).toUpperCase();
  }

  bool get isImage =>
      extension == 'PNG' || extension == 'JPG' || extension == 'JPEG';

  bool get isBlenderFile => extension == 'BLEND';

  bool get isPreviewable3dMesh => extension == 'STL' || extension == 'OBJ';

  bool get is3dModel =>
      extension == 'STL' ||
      extension == '3MF' ||
      extension == 'OBJ' ||
      extension == 'BLEND';

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

/// Opens a native browser file chooser on Web for BLEND, STL, OBJ, 3MF, PNG,
/// JPG, and PDF files (up to 50 MB), with a safe non-blocking stub on VM/tests.
abstract final class DesignFilePicker {
  static const defaultAccept = '.blend,.stl,.obj,.3mf,.png,.jpg,.jpeg,.pdf';
  static const threeDRevisionAccept = '.stl,.obj,.3mf,.blend';
  static const threeDPrintAccept = '.stl,.obj,.3mf';
  static const apparelArtworkAccept = '.png,.jpg,.jpeg,.webp,.pdf';
  static const imageAccept = 'image/*';

  static Future<PickedDesignFile?> pickDesignFile({
    String? accept,
    bool captureCamera = false,
  }) =>
      impl.pickDesignFile(
        accept: accept ?? defaultAccept,
        captureCamera: captureCamera,
      );
}
