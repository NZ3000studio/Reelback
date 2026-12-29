/// Pure parsing/validation for app deep-link routes coming from Android
/// notifications and home-screen widgets.
///
/// Accepted inputs:
/// - Notification entry keys such as `movie:603` or `tv:1399`.
/// - Title routes such as `/title/movie/603`.
/// - The shell tabs/entry points we expose to native surfaces.
library;

const Set<String> _allowedTabRoutes = <String>{
  '/for-you',
  '/library',
  '/watchlist',
  '/watchlist/all',
  '/me',
  '/recommendations',
};

final RegExp _entryKey = RegExp(r'^(movie|tv):(\d+)$');
final RegExp _titleRoute = RegExp(r'^/title/(movie|tv)/(\d+)$');

/// Returns a safe in-app route for [raw], or null when it cannot be handled.
String? normalizeDeepLinkRoute(String? raw) {
  final value = raw?.trim();
  if (value == null || value.isEmpty) return null;

  if (value.startsWith('/')) {
    final uri = Uri.tryParse(value);
    if (uri == null) return null;
    final title = _titleRoute.firstMatch(uri.path);
    if (title != null) {
      final id = int.tryParse(title.group(2)!);
      if (id == null || id <= 0) return null;
      return '/title/${title.group(1)}/$id';
    }
    if (_allowedTabRoutes.contains(uri.path)) return uri.path;
    return null;
  }

  final entry = _entryKey.firstMatch(value);
  if (entry == null) return null;
  final id = int.tryParse(entry.group(2)!);
  if (id == null || id <= 0) return null;
  return '/title/${entry.group(1)}/$id';
}
