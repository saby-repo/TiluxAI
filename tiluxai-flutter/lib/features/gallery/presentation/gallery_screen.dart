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
import '../../../shared/widgets/error_snackbar.dart';
import '../../projects/presentation/projects_provider.dart';
import '../../projects/domain/project_model.dart';
import 'gallery_provider.dart';
import 'widgets/combination_card.dart';
import 'widgets/filter_bar.dart';

class GalleryScreen extends ConsumerWidget {
  final String projectId;

  const GalleryScreen({super.key, required this.projectId});

  int _crossAxisCount(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    if (w >= AppConstants.tabletBreakpoint) return 4;
    if (w >= AppConstants.mobileBreakpoint) return 3;
    return 2;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectAsync = ref.watch(projectDetailProvider(projectId));
    final combinationsAsync = ref.watch(combinationsProvider(projectId));
    final selectedMood = ref.watch(selectedMoodFilterProvider);
    final favoritesOnly = ref.watch(favoritesOnlyProvider);
    final favoritesNotifier = ref.watch(favoritesNotifierProvider.notifier);

    return Scaffold(
      appBar: TiluxAIAppBar(
        title: projectAsync.maybeWhen(data: (p) => p.name, orElse: () => 'Gallery'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.onSurface),
            onPressed: () => ref.invalidate(combinationsProvider(projectId)),
          ),
        ],
      ),
      body: Column(
        children: [
          FilterBar(
            selectedMood: selectedMood,
            favoritesOnly: favoritesOnly,
            onMoodSelected: (mood) => ref.read(selectedMoodFilterProvider.notifier).state = mood,
            onFavoritesToggled: (v) => ref.read(favoritesOnlyProvider.notifier).state = v,
          ),
          const SizedBox(height: 4),
          Expanded(
            child: combinationsAsync.when(
              loading: () => _ShimmerGrid(),
              error: (err, _) => _ErrorState(message: err.toString(), onRetry: () => ref.invalidate(combinationsProvider(projectId))),
              data: (combinations) {
                final projectTiles = projectAsync.maybeWhen(data: (p) => p.tiles, orElse: () => <TileModel>[]);

                if (combinations.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.filter_frames_outlined, size: 48, color: AppColors.onSurface),
                        const SizedBox(height: 12),
                        Text('No combinations match your filter', style: Theme.of(context).textTheme.bodyMedium),
                      ],
                    ),
                  );
                }

                return MasonryGridView.count(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                  crossAxisCount: _crossAxisCount(context),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  itemCount: combinations.length,
                  itemBuilder: (context, index) {
                    final combo = combinations[index];
                    final isFav = ref.watch(favoritesNotifierProvider)[combo.id] ?? combo.isFavorite;

                    return CombinationCard(
                      combination: combo,
                      tiles: projectTiles,
                      isFavorite: isFav,
                      onTap: () => context.push(
                        '${AppRoutes.gallery(projectId)}',
                        extra: {'combinationId': combo.id, 'index': index},
                      ).then((_) => context.push(
                        '/projects/$projectId/combinations/${combo.id}?index=$index',
                      )),
                      onFavoriteToggled: () => favoritesNotifier.toggle(combo.id, isFav),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: _BottomBar(projectId: projectId),
    );
  }
}

class _BottomBar extends ConsumerWidget {
  final String projectId;
  const _BottomBar({required this.projectId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      decoration: BoxDecoration(
        color: AppColors.primary,
        border: Border(top: BorderSide(color: AppColors.divider, width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  try {
                    await ref.read(projectsRepositoryProvider).startGeneration(projectId);
                    if (context.mounted) {
                      context.push(AppRoutes.processing(projectId));
                    }
                  } catch (e) {
                    if (context.mounted) showErrorSnackBar(context, e.toString());
                  }
                },
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Generate More'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.accent,
                  side: const BorderSide(color: AppColors.accent),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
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
        padding: const EdgeInsets.all(16),
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        itemCount: 6,
        itemBuilder: (_, i) => ShimmerCard(height: i.isEven ? 240 : 190),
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
          Text('Failed to load gallery', style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 8),
          Text(message, style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
