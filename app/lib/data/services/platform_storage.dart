import 'platform_storage_stub.dart'
    if (dart.library.js_interop) 'platform_storage_web.dart' as impl;

/// Cross-platform key-value persistence (`window.localStorage` on web,
/// clean in-memory fallback on VM/tests with zero native plugin symlinks).
abstract final class PlatformStorage {
  static String? read(String key) => impl.readStorage(key);
  static void write(String key, String value) => impl.writeStorage(key, value);
  static void delete(String key) => impl.deleteStorage(key);
}
