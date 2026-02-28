import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/router/app_router.dart';
import '../../../shared/widgets/tiluxai_app_bar.dart';
import 'processing_provider.dart';
import 'widgets/progress_timeline.dart';
import 'widgets/combination_preview_strip.dart';

class ProcessingScreen extends ConsumerStatefulWidget {
  final String projectId;

  const ProcessingScreen({super.key, required this.projectId});

  @override
  ConsumerState<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends ConsumerState<ProcessingScreen> {
  @override
  Widget build(BuildContext context) {
    final processingState = ref.watch(processingProvider(widget.projectId));

    // Auto-navigate to gallery on completion
    ref.listen(processingProvider(widget.projectId), (prev, next) {
      if (next.stage == ProcessingStage.completed) {
        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) {
            context.pushReplacement(AppRoutes.gallery(widget.projectId));
          }
        });
      }
    });

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop) _showExitDialog();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: TiluxAIAppBar(
          showLogo: true,
          automaticallyImplyLeading: false,
          actions: [
            if (processingState.stage == ProcessingStage.failed)
              IconButton(
                icon: const Icon(Icons.close, color: AppColors.onSurface),
                onPressed: () => context.pop(),
              ),
          ],
        ),
        body: _Background(
          child: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppConstants.pagePadding),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 20),
                        _CentralAnimation(stage: processingState.stage),
                        const SizedBox(height: 32),
                        Text(
                          processingState.stage == ProcessingStage.failed
                              ? 'Generation Failed'
                              : processingState.stage == ProcessingStage.completed
                                  ? 'All renders complete!'
                                  : 'Creating your renders...',
                          style: AppTypography.headingMedium,
                        ).animate().fadeIn(),
                        const SizedBox(height: 4),
                        Text(
                          processingState.stage == ProcessingStage.failed
                              ? processingState.error ?? 'An unexpected error occurred.'
                              : 'This usually takes 2–4 minutes',
                          style: AppTypography.bodySmall,
                        ).animate().fadeIn(delay: 100.ms),
                        const SizedBox(height: 32),
                        ProgressTimeline(state: processingState),
                      ],
                    ),
                  ),
                ),
                if (processingState.readyCombinations.isNotEmpty || processingState.stage == ProcessingStage.generatingCombinations)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: CombinationPreviewStrip(
                      readyCombinations: processingState.readyCombinations,
                      totalCombinations: processingState.totalCombinations,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showExitDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.secondary,
        title: const Text('Leave while processing?'),
        content: const Text('Generation will continue in the background. You can check back from your projects.'),
        actions: [
          TextButton(onPressed: () => ctx.pop(), child: const Text('Stay')),
          TextButton(
            onPressed: () {
              ctx.pop();
              context.pop();
            },
            child: const Text('Leave'),
          ),
        ],
      ),
    );
  }
}

class _Background extends StatelessWidget {
  final Widget child;
  const _Background({required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(child: CustomPaint(painter: _TilePatternPainter())),
        child,
      ],
    );
  }
}

class _TilePatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.accent.withOpacity(0.03)
      ..strokeWidth = 0.5
      ..style = PaintingStyle.stroke;

    const tileSize = 40.0;
    for (var x = 0.0; x < size.width; x += tileSize) {
      for (var y = 0.0; y < size.height; y += tileSize) {
        canvas.drawRect(Rect.fromLTWH(x, y, tileSize, tileSize), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CentralAnimation extends StatelessWidget {
  final ProcessingStage stage;
  const _CentralAnimation({required this.stage});

  @override
  Widget build(BuildContext context) {
    final isError = stage == ProcessingStage.failed;
    final isComplete = stage == ProcessingStage.completed;

    return Center(
      child: Container(
        width: 120,
        height: 120,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: isError ? AppColors.error : AppColors.accent, width: 2),
          color: isError
              ? AppColors.error.withOpacity(0.1)
              : isComplete
                  ? AppColors.accent.withOpacity(0.15)
                  : AppColors.secondary,
        ),
        child: isError
            ? const Icon(Icons.error_outline, color: AppColors.error, size: 48)
            : isComplete
                ? const Icon(Icons.check, color: AppColors.accent, size: 48)
                    .animate()
                    .scale(begin: const Offset(0.5, 0.5))
                    .fadeIn()
                : const Icon(Icons.auto_awesome, color: AppColors.accent, size: 48)
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .scale(begin: const Offset(0.8, 0.8), end: const Offset(1.1, 1.1), duration: 1500.ms),
      ),
    );
  }
}
