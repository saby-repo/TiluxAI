import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../projects/domain/project_model.dart';

class CombinationPreviewStrip extends StatelessWidget {
  final List<CombinationModel> readyCombinations;
  final int totalCombinations;

  const CombinationPreviewStrip({
    super.key,
    required this.readyCombinations,
    required this.totalCombinations,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text('Renders appearing...', style: AppTypography.label),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 90,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            itemCount: totalCombinations,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              if (index < readyCombinations.length) {
                final combo = readyCombinations[index];
                return _ReadyPreview(combo: combo);
              }
              return _PendingPreview(index: index);
            },
          ),
        ),
      ],
    );
  }
}

class _ReadyPreview extends StatelessWidget {
  final CombinationModel combo;

  const _ReadyPreview({required this.combo});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 90,
      height: 90,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.accent.withOpacity(0.5), width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: combo.renderUrl != null
          ? CachedNetworkImage(
              imageUrl: combo.renderUrl!,
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(color: AppColors.secondary),
              errorWidget: (_, __, ___) => Container(
                color: AppColors.secondary,
                child: const Icon(Icons.image_not_supported_outlined, size: 24, color: AppColors.onSurface),
              ),
            )
          : Container(
              color: AppColors.secondary,
              child: const Icon(Icons.check, color: AppColors.accent),
            ),
    );
  }
}

class _PendingPreview extends StatelessWidget {
  final int index;

  const _PendingPreview({required this.index});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.shimmerBase,
      highlightColor: AppColors.shimmerHighlight,
      child: Container(
        width: 90,
        height: 90,
        decoration: BoxDecoration(
          color: AppColors.shimmerBase,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.divider),
        ),
      ),
    );
  }
}
