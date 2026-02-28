import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../projects/domain/project_model.dart';

class ComparisonView extends StatelessWidget {
  final CombinationModel left;
  final CombinationModel right;
  final VoidCallback onClose;

  const ComparisonView({
    super.key,
    required this.left,
    required this.right,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: Text('Compare', style: AppTypography.headingSmall),
        leading: IconButton(icon: const Icon(Icons.close), onPressed: onClose),
      ),
      body: Column(
        children: [
          Expanded(
            child: Row(
              children: [
                Expanded(child: _ComparisonPane(combination: left, label: 'A')),
                Container(width: 1, color: AppColors.accent.withOpacity(0.5)),
                Expanded(child: _ComparisonPane(combination: right, label: 'B')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ComparisonPane extends StatelessWidget {
  final CombinationModel combination;
  final String label;

  const _ComparisonPane({required this.combination, required this.label});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (combination.renderUrl != null)
          CachedNetworkImage(imageUrl: combination.renderUrl!, fit: BoxFit.cover)
        else
          Container(color: AppColors.secondary),

        Positioned(
          top: 8,
          left: 8,
          child: Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
            child: Center(child: Text(label, style: AppTypography.label.copyWith(color: AppColors.primary))),
          ),
        ),

        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [AppColors.primary.withOpacity(0.9), Colors.transparent],
              ),
            ),
            padding: const EdgeInsets.all(8),
            child: Text(
              combination.name,
              style: AppTypography.bodySmall.copyWith(color: AppColors.accent),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );
  }
}
