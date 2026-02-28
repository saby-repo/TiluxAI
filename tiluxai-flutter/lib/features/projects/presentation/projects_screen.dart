import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/extensions.dart';
import '../../../shared/widgets/tiluxai_app_bar.dart';
import '../../../shared/widgets/loading_overlay.dart';
import 'projects_provider.dart';
import 'widgets/project_card.dart';
import 'widgets/empty_projects_state.dart';

class ProjectsScreen extends ConsumerWidget {
  const ProjectsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectsAsync = ref.watch(projectsProvider);

    return Scaffold(
      appBar: TiluxAIAppBar(
        showLogo: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.onSurface),
            onPressed: () => ref.invalidate(projectsProvider),
          ),
        ],
      ),
      body: projectsAsync.when(
        loading: () => _ShimmerGrid(),
        error: (err, _) => _ErrorState(
          message: err.toString(),
          onRetry: () => ref.invalidate(projectsProvider),
        ),
        data: (projects) => projects.isEmpty
            ? EmptyProjectsState(onCreateProject: () => context.push(AppRoutes.newProject))
            : _ProjectGrid(
                projects: projects,
                onDelete: (id) async {
                  try {
                    await ref.read(projectsRepositoryProvider).deleteProject(id);
                    ref.invalidate(projectsProvider);
                  } catch (e) {
                    if (context.mounted) context.showErrorSnack(e.toString());
                  }
                },
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push(AppRoutes.newProject),
        tooltip: 'New Project',
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _ProjectGrid extends StatelessWidget {
  final List projects;
  final void Function(String) onDelete;

  const _ProjectGrid({required this.projects, required this.onDelete});

  int _crossAxisCount(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    if (w >= AppConstants.tabletBreakpoint) return 4;
    if (w >= AppConstants.mobileBreakpoint) return 3;
    return 2;
  }

  @override
  Widget build(BuildContext context) {
    final count = _crossAxisCount(context);
    return MasonryGridView.count(
      padding: const EdgeInsets.all(AppConstants.pagePadding),
      crossAxisCount: count,
      mainAxisSpacing: AppConstants.cardSpacing,
      crossAxisSpacing: AppConstants.cardSpacing,
      itemCount: projects.length,
      itemBuilder: (context, index) {
        final project = projects[index];
        return ProjectCard(
          project: project,
          onTap: () {
            if (project.isCompleted) {
              context.push(AppRoutes.gallery(project.id));
            } else if (project.isProcessing) {
              context.push(AppRoutes.processing(project.id));
            }
          },
          onDelete: () => _showDeleteDialog(context, project.id, onDelete),
        );
      },
    );
  }

  void _showDeleteDialog(BuildContext context, String id, void Function(String) onDelete) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.secondary,
        title: const Text('Delete Project'),
        content: const Text('This will permanently delete this project and all its renders. Are you sure?'),
        actions: [
          TextButton(onPressed: () => ctx.pop(), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              ctx.pop();
              onDelete(id);
            },
            child: Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}

class _ShimmerGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.shimmerBase,
      highlightColor: AppColors.shimmerHighlight,
      child: MasonryGridView.count(
        padding: const EdgeInsets.all(AppConstants.pagePadding),
        crossAxisCount: 2,
        mainAxisSpacing: AppConstants.cardSpacing,
        crossAxisSpacing: AppConstants.cardSpacing,
        itemCount: 6,
        itemBuilder: (_, i) => ShimmerCard(height: i.isEven ? 220 : 180),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off, size: 48, color: AppColors.onSurface),
          const SizedBox(height: 16),
          Text('Failed to load projects', style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 8),
          Text(message, style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
