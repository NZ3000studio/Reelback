import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/recommendations.dart';
import 'providers.dart';

/// Rows of recommendations derived from watched favourites. Rebuilds when the
/// library changes so titles answered elsewhere disappear automatically.
final recommendationsProvider =
    AsyncNotifierProvider.autoDispose<
      RecommendationsController,
      List<RecommendationRow>
    >(RecommendationsController.new);

class RecommendationsController extends AsyncNotifier<List<RecommendationRow>> {
  @override
  Future<List<RecommendationRow>> build() async {
    final entries = await ref.watch(allEntriesProvider.future);
    return ref
        .watch(recommendationsServiceProvider)
        .buildRows(entries: entries);
  }

  /// Manual refresh. Rebuilds the rows without clearing the currently visible
  /// content; if reloading fails the existing state is kept and the error is
  /// rethrown so the screen can surface it in a snackbar.
  Future<void> refresh({bool forceRefresh = false}) async {
    final entries = await ref.read(libraryRepositoryProvider).all();
    final rows = await ref
        .read(recommendationsServiceProvider)
        .buildRows(entries: entries, forceRefresh: forceRefresh);
    if (!ref.mounted) return;
    state = AsyncData(rows);
  }
}
