import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_typography.dart';

class FilterBar extends StatelessWidget {
  final String? selectedMood;
  final bool favoritesOnly;
  final void Function(String? mood) onMoodSelected;
  final void Function(bool) onFavoritesToggled;

  const FilterBar({
    super.key,
    this.selectedMood,
    required this.favoritesOnly,
    required this.onMoodSelected,
    required this.onFavoritesToggled,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        children: [
          // Favorites chip
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    favoritesOnly ? Icons.favorite : Icons.favorite_border,
                    size: 14,
                    color: favoritesOnly ? AppColors.accent : AppColors.onSurface,
                  ),
                  const SizedBox(width: 4),
                  Text('Favorites', style: AppTypography.bodySmall.copyWith(
                    color: favoritesOnly ? AppColors.accent : AppColors.onSurface,
                  )),
                ],
              ),
              selected: favoritesOnly,
              onSelected: onFavoritesToggled,
            ),
          ),

          // All chip
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text('All', style: AppTypography.bodySmall),
              selected: selectedMood == null,
              onSelected: (_) => onMoodSelected(null),
            ),
          ),

          // Mood chips
          ...AppConstants.moods.map((mood) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(mood[0].toUpperCase() + mood.substring(1), style: AppTypography.bodySmall),
                  selected: selectedMood == mood,
                  onSelected: (selected) => onMoodSelected(selected ? mood : null),
                ),
              )),
        ],
      ),
    );
  }
}
