import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/combinations_repository.dart';
import '../../projects/domain/project_model.dart';

final combinationsRepositoryProvider = Provider<CombinationsRepository>((ref) => CombinationsRepository());

final selectedMoodFilterProvider = StateProvider.autoDispose<String?>((ref) => null);
final favoritesOnlyProvider = StateProvider.autoDispose<bool>((ref) => false);

final combinationsProvider = FutureProvider.autoDispose.family<List<CombinationModel>, String>((ref, projectId) async {
  final repo = ref.watch(combinationsRepositoryProvider);
  final mood = ref.watch(selectedMoodFilterProvider);
  final favoritesOnly = ref.watch(favoritesOnlyProvider);
  return repo.listCombinations(projectId, mood: mood, favoritesOnly: favoritesOnly);
});

class CombinationFavoriteNotifier extends StateNotifier<Map<String, bool>> {
  final CombinationsRepository _repo;

  CombinationFavoriteNotifier(this._repo) : super({});

  Future<void> toggle(String combinationId, bool currentValue) async {
    state = {...state, combinationId: !currentValue};
    try {
      final newValue = await _repo.toggleFavorite(combinationId);
      state = {...state, combinationId: newValue};
    } catch (_) {
      state = {...state, combinationId: currentValue};
    }
  }

  bool isFavorite(String combinationId, bool defaultValue) {
    return state[combinationId] ?? defaultValue;
  }
}

final favoritesNotifierProvider = StateNotifierProvider.autoDispose<CombinationFavoriteNotifier, Map<String, bool>>((ref) {
  return CombinationFavoriteNotifier(ref.watch(combinationsRepositoryProvider));
});
