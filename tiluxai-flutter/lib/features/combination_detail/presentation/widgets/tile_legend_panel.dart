import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../projects/domain/project_model.dart';

class TileLegendPanel extends StatelessWidget {
  final CombinationModel combination;
  final List<TileModel> tiles;

  const TileLegendPanel({
    super.key,
    required this.combination,
    required this.tiles,
  });

  @override
  Widget build(BuildContext context) {
    final tilesUsed = combination.tilesUsed;
    final floorTileIdx = tilesUsed?['floor_tile_index'] as int?;
    final wallTileIndices = (tilesUsed?['wall_tile_indices'] as List?)?.map((e) => e as int).toList() ?? [];
    final featureWallIdx = combination.featureWallTileIndex;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Tiles Used', style: AppTypography.label),
        const SizedBox(height: 12),
        if (floorTileIdx != null && floorTileIdx > 0 && floorTileIdx <= tiles.length)
          _TileRow(tile: tiles[floorTileIdx - 1], label: 'Floor', accent: AppColors.accent),
        ...wallTileIndices.where((i) => i > 0 && i <= tiles.length).map(
              (i) => _TileRow(
                tile: tiles[i - 1],
                label: i == featureWallIdx ? 'Feature Wall' : 'Wall',
                accent: AppColors.accentLight,
              ),
            ),
        if (combination.mood != null) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              Text('Mood  ', style: AppTypography.label),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.accent.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.accent.withOpacity(0.3)),
                ),
                child: Text(
                  combination.mood!.toUpperCase(),
                  style: AppTypography.caption.copyWith(color: AppColors.accent, letterSpacing: 1.2),
                ),
              ),
            ],
          ),
        ],
        if (combination.description != null) ...[
          const SizedBox(height: 12),
          Text(combination.description!, style: AppTypography.bodySmall),
        ],
      ],
    );
  }
}

class _TileRow extends StatelessWidget {
  final TileModel tile;
  final String label;
  final Color accent;

  const _TileRow({required this.tile, required this.label, required this.accent});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: accent.withOpacity(0.4)),
            ),
            clipBehavior: Clip.antiAlias,
            child: tile.imageUrl != null
                ? CachedNetworkImage(imageUrl: tile.imageUrl!, fit: BoxFit.cover)
                : Container(color: AppColors.secondary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTypography.caption.copyWith(color: accent)),
                Text(tile.originalFilename, style: AppTypography.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
