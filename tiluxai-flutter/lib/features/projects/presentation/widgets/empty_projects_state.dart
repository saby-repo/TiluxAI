import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../shared/widgets/premium_button.dart';

class EmptyProjectsState extends StatelessWidget {
  final VoidCallback onCreateProject;

  const EmptyProjectsState({super.key, required this.onCreateProject});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _ArchitecturalIllustration()
                .animate()
                .fadeIn(duration: 600.ms)
                .scale(begin: const Offset(0.8, 0.8)),
            const SizedBox(height: 32),
            Text(
              'Your Vision Awaits',
              style: AppTypography.headingMedium,
              textAlign: TextAlign.center,
            ).animate().fadeIn(delay: 200.ms),
            const SizedBox(height: 12),
            Text(
              'Upload a photo of your space and tile options.\nTiluxAI will create photorealistic renders for you.',
              style: AppTypography.bodySmall,
              textAlign: TextAlign.center,
            ).animate().fadeIn(delay: 300.ms),
            const SizedBox(height: 32),
            PremiumButton(
              label: 'Start Your First Visualization',
              icon: Icons.add,
              onPressed: onCreateProject,
            ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.3),
          ],
        ),
      ),
    );
  }
}

class _ArchitecturalIllustration extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      height: 180,
      child: CustomPaint(painter: _RoomSketchPainter()),
    );
  }
}

class _RoomSketchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.accent.withOpacity(0.3)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = AppColors.cardBackground
      ..style = PaintingStyle.fill;

    // Room outline
    final roomPath = Path()
      ..moveTo(size.width * 0.1, size.height * 0.8)
      ..lineTo(size.width * 0.1, size.height * 0.2)
      ..lineTo(size.width * 0.9, size.height * 0.2)
      ..lineTo(size.width * 0.9, size.height * 0.8)
      ..close();

    canvas.drawPath(roomPath, fillPaint);
    canvas.drawPath(roomPath, paint..color = AppColors.accent.withOpacity(0.4));

    // Floor tiles (bottom third)
    final tilePaint = Paint()
      ..color = AppColors.accent.withOpacity(0.2)
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;

    final tileCount = 5;
    final tileW = size.width * 0.8 / tileCount;
    final tileH = size.height * 0.25;
    for (var col = 0; col < tileCount; col++) {
      for (var row = 0; row < 2; row++) {
        canvas.drawRect(
          Rect.fromLTWH(
            size.width * 0.1 + col * tileW,
            size.height * 0.55 + row * tileH / 2,
            tileW,
            tileH / 2,
          ),
          tilePaint,
        );
      }
    }

    // Wall tiles (back wall)
    final wallTileW = size.width * 0.8 / 6;
    final wallTileH = size.height * 0.25;
    final wallTilePaint = Paint()
      ..color = AppColors.accentLight.withOpacity(0.15)
      ..strokeWidth = 0.6
      ..style = PaintingStyle.stroke;

    for (var col = 0; col < 6; col++) {
      for (var row = 0; row < 2; row++) {
        canvas.drawRect(
          Rect.fromLTWH(
            size.width * 0.1 + col * wallTileW,
            size.height * 0.2 + row * wallTileH / 2,
            wallTileW,
            wallTileH / 2,
          ),
          wallTilePaint,
        );
      }
    }

    // AI sparkle icon
    final sparklePaint = Paint()
      ..color = AppColors.accent
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final cx = size.width * 0.75;
    final cy = size.height * 0.35;
    canvas.drawLine(Offset(cx, cy - 10), Offset(cx, cy + 10), sparklePaint);
    canvas.drawLine(Offset(cx - 10, cy), Offset(cx + 10, cy), sparklePaint);
    canvas.drawLine(Offset(cx - 7, cy - 7), Offset(cx + 7, cy + 7), sparklePaint..color = AppColors.accent.withOpacity(0.5));
    canvas.drawLine(Offset(cx + 7, cy - 7), Offset(cx - 7, cy + 7), sparklePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
