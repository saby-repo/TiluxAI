import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/projects_repository.dart';
import '../domain/project_model.dart';

final projectsRepositoryProvider = Provider<ProjectsRepository>((ref) => ProjectsRepository());

final projectsProvider = FutureProvider.autoDispose<List<ProjectModel>>((ref) async {
  final repo = ref.watch(projectsRepositoryProvider);
  return repo.listProjects();
});

final projectDetailProvider = FutureProvider.autoDispose.family<ProjectModel, String>((ref, projectId) async {
  final repo = ref.watch(projectsRepositoryProvider);
  return repo.getProject(projectId);
});
