import 'package:web/web.dart' as web;

bool openExternalUrl(String url) {
  final trimmed = url.trim();
  if (trimmed.isEmpty) return false;
  final normalized =
      trimmed.startsWith('http://') || trimmed.startsWith('https://')
          ? trimmed
          : 'https://$trimmed';
  web.window.open(normalized, '_blank', 'noopener,noreferrer');
  return true;
}
