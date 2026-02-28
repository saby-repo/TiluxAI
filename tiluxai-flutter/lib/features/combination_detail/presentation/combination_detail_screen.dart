import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_view/photo_view.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/utils/extensions.dart';
import '../../../shared/widgets/error_snackbar.dart';
import '../../gallery/presentation/gallery_provider.dart';
import '../../projects/domain/project_model.dart';
import '../../projects/presentation/projects_provider.dart';
import 'combination_detail_provider.dart';
import 'widgets/tile_legend_panel.dart';
import 'widgets/action_buttons.dart';
import 'widgets/comparison_view.dart';

class CombinationDetailScreen extends ConsumerStatefulWidget {
  final String projectId;
  final String combinationId;
  final int initialIndex;

  const CombinationDetailScreen({
    super.key,
    required this.projectId,
    required this.combinationId,
    this.initialIndex = 0,
  });

  @override
  ConsumerState<CombinationDetailScreen> createState() => _CombinationDetailScreenState();
}

class _CombinationDetailScreenState extends ConsumerState<CombinationDetailScreen> {
  late PageController _pageController;
  late int _currentIndex;
  bool _compareMode = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final combinationsAsync = ref.watch(combinationsProvider(widget.projectId));
    final projectAsync = ref.watch(projectDetailProvider(widget.projectId));
    final favoritesNotifier = ref.watch(favoritesNotifierProvider.notifier);
    final favoritesState = ref.watch(favoritesNotifierProvider);

    return combinationsAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.accent))),
      error: (e, _) => Scaffold(body: Center(child: Text(e.toString()))),
      data: (combinations) {
        if (combinations.isEmpty) return const Scaffold(body: Center(child: Text('No combinations')));

        final combination = _currentIndex < combinations.length ? combinations[_currentIndex] : combinations.first;
        final tiles = projectAsync.maybeWhen(data: (p) => p.tiles, orElse: () => <TileModel>[]);
        final isFav = favoritesState[combination.id] ?? combination.isFavorite;

        if (_compareMode && combinations.length > 1) {
          final nextIndex = (_currentIndex + 1) % combinations.length;
          return ComparisonView(
            left: combination,
            right: combinations[nextIndex],
            onClose: () => setState(() => _compareMode = false),
          );
        }

        return Scaffold(
          backgroundColor: AppColors.background,
          body: context.isDesktop
              ? _DesktopLayout(
                  combinations: combinations,
                  currentIndex: _currentIndex,
                  combination: combination,
                  tiles: tiles,
                  isFav: isFav,
                  onFav: () => favoritesNotifier.toggle(combination.id, isFav),
                  onIndexChanged: (i) => setState(() => _currentIndex = i),
                  onCompare: () => setState(() => _compareMode = true),
                )
              : _MobileLayout(
                  combinations: combinations,
                  pageController: _pageController,
                  combination: combination,
                  tiles: tiles,
                  isFav: isFav,
                  onFav: () => favoritesNotifier.toggle(combination.id, isFav),
                  onPageChanged: (i) => setState(() => _currentIndex = i),
                  onCompare: () => setState(() => _compareMode = true),
                ),
        );
      },
    );
  }
}

class _MobileLayout extends StatelessWidget {
  final List<CombinationModel> combinations;
  final PageController pageController;
  final CombinationModel combination;
  final List<TileModel> tiles;
  final bool isFav;
  final VoidCallback onFav;
  final void Function(int) onPageChanged;
  final VoidCallback onCompare;

  const _MobileLayout({
    required this.combinations,
    required this.pageController,
    required this.combination,
    required this.tiles,
    required this.isFav,
    required this.onFav,
    required this.onPageChanged,
    required this.onCompare,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Full-screen swipeable image
        PageView.builder(
          controller: pageController,
          itemCount: combinations.length,
          onPageChanged: onPageChanged,
          itemBuilder: (context, index) {
            final combo = combinations[index];
            if (combo.renderUrl == null) {
              return Container(color: AppColors.secondary, child: const Center(child: Icon(Icons.image_outlined, size: 48, color: AppColors.onSurface)));
            }
            return PhotoView(
              imageProvider: CachedNetworkImageProvider(combo.renderUrl!),
              backgroundDecoration: const BoxDecoration(color: AppColors.background),
              minScale: PhotoViewComputedScale.contained,
              maxScale: PhotoViewComputedScale.covered * 3,
            );
          },
        ),

        // Top overlay
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  _CircleButton(icon: Icons.arrow_back, onTap: () => Navigator.of(context).pop()),
                  const Spacer(),
                  Flexible(
                    child: Text(
                      combination.name,
                      style: AppTypography.bodyMedium.copyWith(shadows: [const Shadow(blurRadius: 8, color: Colors.black)]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Spacer(),
                  _CircleButton(
                    icon: isFav ? Icons.favorite : Icons.favorite_border,
                    color: isFav ? AppColors.error : AppColors.onSurface,
                    onTap: onFav,
                  ),
                ],
              ),
            ),
          ),
        ),

        // Bottom slide-up panel
        DraggableScrollableSheet(
          initialChildSize: 0.25,
          minChildSize: 0.12,
          maxChildSize: 0.75,
          builder: (context, scrollController) => Container(
            decoration: BoxDecoration(
              color: AppColors.secondary,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border.all(color: AppColors.divider.withOpacity(0.5)),
            ),
            child: ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 16),
                Text(combination.name, style: AppTypography.headingSmall),
                if (combination.description != null) ...[
                  const SizedBox(height: 6),
                  Text(combination.description!, style: AppTypography.bodySmall),
                ],
                const SizedBox(height: 20),
                TileLegendPanel(combination: combination, tiles: tiles),
                const SizedBox(height: 20),
                ActionButtons(combination: combination, onCompare: onCompare),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DesktopLayout extends StatelessWidget {
  final List<CombinationModel> combinations;
  final int currentIndex;
  final CombinationModel combination;
  final List<TileModel> tiles;
  final bool isFav;
  final VoidCallback onFav;
  final void Function(int) onIndexChanged;
  final VoidCallback onCompare;

  const _DesktopLayout({
    required this.combinations,
    required this.currentIndex,
    required this.combination,
    required this.tiles,
    required this.isFav,
    required this.onFav,
    required this.onIndexChanged,
    required this.onCompare,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Image area
        Expanded(
          flex: 3,
          child: Stack(
            children: [
              combination.renderUrl != null
                  ? PhotoView(
                      imageProvider: CachedNetworkImageProvider(combination.renderUrl!),
                      backgroundDecoration: const BoxDecoration(color: AppColors.background),
                      minScale: PhotoViewComputedScale.contained,
                      maxScale: PhotoViewComputedScale.covered * 3,
                    )
                  : Container(color: AppColors.secondary),

              Positioned(
                top: 16,
                left: 16,
                child: SafeArea(child: _CircleButton(icon: Icons.arrow_back, onTap: () => Navigator.of(context).pop())),
              ),
            ],
          ),
        ),

        // Sidebar
        Container(
          width: 340,
          color: AppColors.secondary,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(combination.name, style: AppTypography.headingSmall)),
                          IconButton(
                            onPressed: onFav,
                            icon: Icon(
                              isFav ? Icons.favorite : Icons.favorite_border,
                              color: isFav ? AppColors.error : AppColors.onSurface,
                            ),
                          ),
                        ],
                      ),
                      if (combination.description != null) ...[
                        const SizedBox(height: 8),
                        Text(combination.description!, style: AppTypography.bodySmall),
                      ],
                      const SizedBox(height: 24),
                      TileLegendPanel(combination: combination, tiles: tiles),
                      const SizedBox(height: 24),
                      ActionButtons(combination: combination, onCompare: onCompare),
                      const SizedBox(height: 32),
                      Text('All Combinations', style: AppTypography.label),
                      const SizedBox(height: 12),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                        itemCount: combinations.length,
                        itemBuilder: (context, i) {
                          final c = combinations[i];
                          return GestureDetector(
                            onTap: () => onIndexChanged(i),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: i == currentIndex ? AppColors.accent : AppColors.divider,
                                  width: i == currentIndex ? 2 : 0.5,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: c.renderUrl != null
                                  ? CachedNetworkImage(imageUrl: c.renderUrl!, fit: BoxFit.cover)
                                  : Container(color: AppColors.secondary),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final Color? color;
  final VoidCallback onTap;

  const _CircleButton({required this.icon, this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.8),
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.divider),
        ),
        child: Icon(icon, size: 20, color: color ?? AppColors.onPrimary),
      ),
    );
  }
}
