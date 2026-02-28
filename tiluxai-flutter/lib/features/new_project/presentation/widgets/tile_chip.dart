import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../new_project/domain/upload_state.dart';

class TileChip extends StatelessWidget {
  final UploadedFile tile;
  final int index;
  final VoidCallback onRemove;

  const TileChip({
    super.key,
    required this.tile,
    required this.index,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: tile.status == UploadStatus.success
                  ? AppColors.accent.withOpacity(0.5)
                  : tile.status == UploadStatus.error
                      ? AppColors.error.withOpacity(0.5)
                      : AppColors.divider,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.memory(tile.bytes, fit: BoxFit.cover),
              if (tile.status == UploadStatus.uploading)
                Container(
                  color: AppColors.overlay,
                  child: const Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(color: AppColors.accent, strokeWidth: 2),
                    ),
                  ),
                ),
              Positioned(
                bottom: 2,
                left: 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: AppColors.overlay,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Tile ${index + 1}',
                    style: AppTypography.caption.copyWith(fontSize: 9, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
        Positioned(
          top: -4,
          right: -4,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: AppColors.error,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.background, width: 1.5),
              ),
              child: const Icon(Icons.close, size: 12, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}
