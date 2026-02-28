import 'dart:typed_data';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/utils/image_utils.dart';
import '../../../new_project/domain/upload_state.dart';

class RoomPhotoUploadCard extends StatelessWidget {
  final UploadedFile? uploadedFile;
  final void Function(String filename, Uint8List bytes) onImageSelected;

  const RoomPhotoUploadCard({
    super.key,
    this.uploadedFile,
    required this.onImageSelected,
  });

  Future<void> _pickImage(BuildContext context) async {
    final picker = ImagePicker();
    final source = await _showSourceDialog(context);
    if (source == null) return;

    final file = await picker.pickImage(
      source: source,
      maxWidth: 1920,
      maxHeight: 1920,
      imageQuality: 85,
    );
    if (file == null) return;

    final bytes = await ImageUtils.compressImage(file);
    if (bytes != null) {
      onImageSelected(file.name, bytes);
    }
  }

  Future<ImageSource?> _showSourceDialog(BuildContext context) {
    return showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.secondary,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined, color: AppColors.accent),
              title: Text('Take Photo', style: AppTypography.bodyMedium),
              onTap: () => ctx.pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: AppColors.accent),
              title: Text('Choose from Gallery', style: AppTypography.bodyMedium),
              onTap: () => ctx.pop(ImageSource.gallery),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (uploadedFile != null) {
      return _PreviewCard(file: uploadedFile!, onReplace: () => _pickImage(context));
    }

    return GestureDetector(
      onTap: () => _pickImage(context),
      child: DottedBorder(
        color: AppColors.accent.withOpacity(0.5),
        strokeWidth: 1.5,
        dashPattern: const [8, 4],
        borderType: BorderType.RRect,
        radius: const Radius.circular(16),
        child: Container(
          height: 220,
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.secondary.withOpacity(0.4),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_photo_alternate_outlined, size: 48, color: AppColors.accent.withOpacity(0.7)),
              const SizedBox(height: 12),
              Text('Upload Room Photo', style: AppTypography.bodyLarge.copyWith(color: AppColors.onPrimary)),
              const SizedBox(height: 6),
              Text('JPEG or PNG · Max 10MB', style: AppTypography.label),
            ],
          ),
        ),
      ),
    ).animate().fadeIn().scale(begin: const Offset(0.95, 0.95));
  }
}

class _PreviewCard extends StatelessWidget {
  final UploadedFile file;
  final VoidCallback onReplace;

  const _PreviewCard({required this.file, required this.onReplace});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 220,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.accent.withOpacity(0.4)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.memory(file.bytes, fit: BoxFit.cover),
          if (file.status == UploadStatus.uploading)
            Container(
              color: AppColors.overlay,
              child: const Center(child: CircularProgressIndicator(color: AppColors.accent, strokeWidth: 2)),
            ),
          if (file.status == UploadStatus.success)
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
                child: Icon(Icons.check, size: 14, color: AppColors.primary),
              ),
            ),
          if (file.status == UploadStatus.error)
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(color: AppColors.error, shape: BoxShape.circle),
                child: Icon(Icons.error_outline, size: 14, color: Colors.white),
              ),
            ),
          Positioned(
            bottom: 8,
            right: 8,
            child: GestureDetector(
              onTap: onReplace,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.overlay,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.accent.withOpacity(0.5)),
                ),
                child: Text('Replace', style: AppTypography.caption.copyWith(color: AppColors.accent)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
