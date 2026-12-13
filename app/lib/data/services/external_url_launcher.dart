import 'external_url_launcher_stub.dart'
    if (dart.library.js_interop) 'external_url_launcher_web.dart' as impl;

/// Opens an external URL in a new browser tab on Web (safe no-op in VM/tests).
abstract final class ExternalUrlLauncher {
  static bool openUrl(String url) => impl.openExternalUrl(url);
}
