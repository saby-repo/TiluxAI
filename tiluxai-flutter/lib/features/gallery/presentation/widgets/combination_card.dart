import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../projects/domain/project_model.dart';

class CombinationCard extends StatelessWidget {
  final CombinationModel combination;
  final List<TileModel> tiles;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onFavoriteToggled;

  const CombinationCard({
    super.key,
    required this.combination,
    required this.tiles,
    required this.isFavorite,
    required this.onTap,
    required this.onFavoriteToggled,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.divider, width: 0.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            // Render image
            if (combination.renderUrl != null)
              CachedNetworkImage(
                imageUrl: combination.renderUrl!,
                fit: BoxFit.cover,
                width: double.infinity,
                placeholder: (_, __) => AspectRatio(
                  aspectRatio: 1,
                  child: Container(color: AppColors.secondary),
                ),
                errorWidget: (_, __, ___) => AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    color: AppColors.secondary,
                    child: const Icon(Icons.image_not_supported_outlined, color: AppColors.onSurface, size: 32),
                  ),
                ),
              )
            else
              AspectRatio(
                aspectRatio: 1,
                child: Container(
                  color: AppColors.secondary,
                  child: combination.isGenerating
                      ? const Center(child: CircularProgressIndicator(color: AppColors.accent, strokeWidth: 2))
                      : const Center(
                          child: Icon(Icons.image_outlined, color: AppColors.onSurface, size: 32),
                        ),
                ),
              ),

            // Gradient overlay
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [AppColors.primary.withOpacity(0.95), Colors.transparent],
                    stops: const [0.0, 1.0],
                  ),
                ),
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      combination.name,
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.accent,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (combination.description != null && combination.description!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        combination.description!,
                        style: AppTypography.caption,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 6),
                    _TileThumbnailRow(combination: combination, tiles: tiles),
                  ],
                ),
              ),
            ),

            // Mood badge
            if (combination.mood != null)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.85),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.accent.withOpacity(0.3)),
                  ),
                  child: Text(
                    combination.mood!.capitalize(),
                    style: AppTypography.caption.copyWith(color: AppColors.accent),
                  ),
                ),
              ),

            // Favorite button
            Positioned(
              top: 8,
              left: 8,
              child: GestureDetector(
                onTap: onFavoriteToggled,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.75),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isFavorite ? Icons.favorite : Icons.favorite_border,
                    size: 18,
                    color: isFavorite ? AppColors.error : AppColors.onSurface,
                  ),
                ).animate(target: isFavorite ? 1 : 0).scale(
                      begin: const Offset(1.0, 1.0),
                      end: const Offset(1.3, 1.3),
                      duration: 150.ms,
                    ),
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.05);
  }
}

extension on String {
  String capitalize() => isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';
}

class _TileThumbnailRow extends StatelessWidget {
  final CombinationModel combination;
  final List<TileModel> tiles;

  const _TileThumbnailRow({required this.combination, required this.tiles});

  @override
  Widget build(BuildContext context) {
    final usedTileIds = <String>{};
    if (combination.floorTileId != null) usedTileIds.add(combination.floorTileId!);
    if (combination.wallTileIds != null) usedTileIds.addAll(combination.wallTileIds!);

    final usedTiles = tiles.where((t) => usedTileIds.contains(t.id)).take(4).toList();

    if (usedTiles.isEmpty) return const SizedBox.shrink();

    return Row(
      children: usedTiles.map((tile) {
        return Container(
          width: 20,
          height: 20,
          margin: const EdgeInsets.only(right: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: AppColors.divider),
          ),
          clipBehavior: Clip.antiAlias,
          child: tile.imageUrl != null
              ? CachedNetworkImage(imageUrl: tile.imageUrl!, fit: BoxFit.cover)
              : Container(color: AppColors.secondary),
        );
      }).toList(),
    );
  }
}
