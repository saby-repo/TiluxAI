import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../processing_provider.dart';

class ProgressTimeline extends StatelessWidget {
  final ProcessingState state;

  const ProgressTimeline({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final steps = _buildSteps();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: steps.asMap().entries.map((entry) {
        return _TimelineStep(
          step: entry.value,
          isLast: entry.key == steps.length - 1,
        );
      }).toList(),
    );
  }

  List<_Step> _buildSteps() {
    final stageIndex = state.stage.index;
    return [
      _Step(
        label: 'Room geometry analyzed',
        done: stageIndex > ProcessingStage.analyzingGeometry.index,
        active: stageIndex == ProcessingStage.analyzingGeometry.index,
      ),
      _Step(
        label: 'Surfaces segmented',
        done: stageIndex > ProcessingStage.segmentingSurfaces.index,
        active: stageIndex == ProcessingStage.segmentingSurfaces.index,
      ),
      _Step(
        label: 'Tiles analyzed by AI',
        done: stageIndex > ProcessingStage.analyzingTiles.index,
        active: stageIndex == ProcessingStage.analyzingTiles.index,
      ),
      _Step(
        label: state.stage == ProcessingStage.generatingCombinations
            ? 'Generating combination ${state.currentCombination} of ${state.totalCombinations}...'
            : 'Generating combinations',
        done: stageIndex > ProcessingStage.generatingCombinations.index,
        active: stageIndex == ProcessingStage.generatingCombinations.index,
      ),
    ];
  }
}

class _Step {
  final String label;
  final bool done;
  final bool active;

  const _Step({required this.label, required this.done, required this.active});
}

class _TimelineStep extends StatelessWidget {
  final _Step step;
  final bool isLast;

  const _TimelineStep({required this.step, required this.isLast});

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 32,
            child: Column(
              children: [
                _StepIndicator(done: step.done, active: step.active),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      color: step.done ? AppColors.accent.withOpacity(0.4) : AppColors.divider,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Text(
                step.label,
                style: AppTypography.bodyMedium.copyWith(
                  color: step.done ? AppColors.onPrimary : step.active ? AppColors.accent : AppColors.onSurface,
                ),
              ).animate(target: step.active ? 1 : 0).shimmer(
                    duration: 2.seconds,
                    color: AppColors.accentLight.withOpacity(0.3),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepIndicator extends StatelessWidget {
  final bool done;
  final bool active;

  const _StepIndicator({required this.done, required this.active});

  @override
  Widget build(BuildContext context) {
    if (done) {
      return Container(
        width: 28,
        height: 28,
        decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
        child: const Icon(Icons.check, size: 16, color: AppColors.primary),
      ).animate().scale(begin: const Offset(0.5, 0.5)).fadeIn();
    }
    if (active) {
      return SizedBox(
        width: 28,
        height: 28,
        child: const CircularProgressIndicator(
          color: AppColors.accent,
          strokeWidth: 2.5,
        ),
      ).animate(onPlay: (c) => c.repeat()).rotate(duration: 1.seconds);
    }
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.divider, width: 1.5),
      ),
    );
  }
}
