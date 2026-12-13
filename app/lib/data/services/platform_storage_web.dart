import 'package:web/web.dart' as web;

String? readStorage(String key) {
  try {
    return web.window.localStorage.getItem(key);
  } catch (_) {
    return null;
  }
}

void writeStorage(String key, String value) {
  try {
    web.window.localStorage.setItem(key, value);
  } catch (_) {}
}

void deleteStorage(String key) {
  try {
    web.window.localStorage.removeItem(key);
  } catch (_) {}
}
