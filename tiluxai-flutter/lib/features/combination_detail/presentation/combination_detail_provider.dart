import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../gallery/data/combinations_repository.dart';
import '../../projects/domain/project_model.dart';

final combinationDetailProvider = FutureProvider.autoDispose.family<CombinationModel, String>((ref, combinationId) async {
  final repo = ref.watch(combinationsRepositoryProvider);
  return repo.getCombination(combinationId);
});

final combinationIndexProvider = StateProvider.autoDispose<int>((ref) => 0);
