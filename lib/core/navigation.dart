import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../domain/models.dart';

/// Pushes the title page, optionally carrying the poster path so the hero
/// animation has something to fly from even before details load.
Future<T?> openTitle<T extends Object?>(
  BuildContext context, {
  required MediaType mediaType,
  required int tmdbId,
  String? posterPath,
}) {
  return context.push<T>('/title/${mediaType.key}/$tmdbId', extra: posterPath);
}
