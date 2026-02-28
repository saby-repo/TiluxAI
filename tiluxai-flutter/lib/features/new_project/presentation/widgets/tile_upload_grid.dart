import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/utils/image_utils.dart';
import '../../../new_project/domain/upload_state.dart';
import 'tile_chip.dart';

class TileUploadGrid extends StatelessWidget {
  final List<UploadedFile> tiles;
  final void Function(List<({String name, Uint8List bytes})> files) onTilesAdded;
  final void Function(int index) onTileRemoved;

  const TileUploadGrid({
    super.key,
    required this.tiles,
    required this.onTilesAdded,
    required this.onTileRemoved,
  });

  Future<void> _pickTiles(BuildContext context) async {
    final remaining = AppConstants.maxTiles - tiles.length;
    if (remaining <= 0) return;

    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: true,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;

    final files = result.files
        .take(remaining)
        .where((f) => f.bytes != null && ImageUtils.isValidFileSize(f.bytes!.length))
        .map((f) => (name: f.name, bytes: f.bytes!))
        .toList();

    if (files.isNotEmpty) {
      onTilesAdded(files);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Your Tiles', style: AppTypography.headingSmall),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.accent.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.accent.withOpacity(0.3)),
              ),
              child: Text(
                '${tiles.length}/${AppConstants.maxTiles}',
                style: AppTypography.label,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Add 1–10 tile images you are considering',
          style: AppTypography.bodySmall,
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ...tiles.asMap().entries.map((entry) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: TileChip(
                      tile: entry.value,
                      index: entry.key,
                      onRemove: () => onTileRemoved(entry.key),
                    ),
                  )),
              if (tiles.length < AppConstants.maxTiles)
                GestureDetector(
                  onTap: () => _pickTiles(context),
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppColors.secondary,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.accent.withOpacity(0.4),
                        style: BorderStyle.solid,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add, color: AppColors.accent, size: 24),
                        const SizedBox(height: 4),
                        Text('Add', style: AppTypography.caption.copyWith(color: AppColors.accent)),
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
