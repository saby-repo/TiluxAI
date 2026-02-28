import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/utils/extensions.dart';
import '../../domain/project_model.dart';

class ProjectCard extends StatelessWidget {
  final ProjectModel project;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const ProjectCard({
    super.key,
    required this.project,
    required this.onTap,
    this.onDelete,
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ThumbnailSection(project: project, onDelete: onDelete),
            _InfoSection(project: project),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1, end: 0);
  }
}

class _ThumbnailSection extends StatelessWidget {
  final ProjectModel project;
  final VoidCallback? onDelete;

  const _ThumbnailSection({required this.project, this.onDelete});

  @override
  Widget build(BuildContext context) {
    final thumbnailUrl = project.thumbnailUrl;
    return AspectRatio(
      aspectRatio: 1.2,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (thumbnailUrl != null)
            CachedNetworkImage(
              imageUrl: thumbnailUrl,
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(color: AppColors.secondary),
              errorWidget: (_, __, ___) => _PlaceholderImage(),
            )
          else
            _PlaceholderImage(),

          // Status badge
          Positioned(
            top: 8,
            right: 8,
            child: _StatusBadge(status: project.status),
          ),

          // Delete button
          if (onDelete != null)
            Positioned(
              top: 8,
              left: 8,
              child: GestureDetector(
                onTap: onDelete,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.overlay,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.delete_outline, size: 16, color: AppColors.error),
                ),
              ),
            ),

          // Progress overlay for processing
          if (project.isProcessing)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(
                value: project.progress,
                backgroundColor: AppColors.overlay,
                color: AppColors.accent,
                minHeight: 3,
              ),
            ),
        ],
      ),
    );
  }
}

class _PlaceholderImage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.secondary,
      child: Center(
        child: Icon(Icons.image_outlined, size: 40, color: AppColors.onSurface.withOpacity(0.4)),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    String label;
    switch (status) {
      case 'completed':
        color = AppColors.accent;
        label = 'Done';
      case 'processing':
        color = Colors.blue;
        label = 'Processing';
      case 'failed':
        color = AppColors.error;
        label = 'Failed';
      default:
        color = AppColors.onSurface;
        label = 'Pending';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.9),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(label, style: AppTypography.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
    );
  }
}

class _InfoSection extends StatelessWidget {
  final ProjectModel project;
  const _InfoSection({required this.project});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(project.name, style: AppTypography.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(Icons.auto_awesome, size: 12, color: AppColors.accent),
              const SizedBox(width: 4),
              Text(
                '${project.completedCombinations} renders',
                style: AppTypography.caption.copyWith(color: AppColors.accent),
              ),
              const Spacer(),
              Text(project.createdAt.toRelative(), style: AppTypography.caption),
            ],
          ),
        ],
      ),
    );
  }
}
