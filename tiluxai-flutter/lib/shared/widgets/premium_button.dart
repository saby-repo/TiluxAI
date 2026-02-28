import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';

class PremiumButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final bool outlined;
  final double? width;

  const PremiumButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.icon,
    this.outlined = false,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final child = isLoading
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18),
                const SizedBox(width: 8),
              ],
              Text(label, style: AppTypography.button),
            ],
          );

    final buttonStyle = outlined
        ? OutlinedButton.styleFrom(
            foregroundColor: AppColors.accent,
            side: const BorderSide(color: AppColors.accent, width: 1.5),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
            minimumSize: Size(width ?? 0, 52),
          )
        : ElevatedButton.styleFrom(
            backgroundColor: onPressed == null ? AppColors.onSurface.withOpacity(0.3) : AppColors.accent,
            foregroundColor: AppColors.primary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
            minimumSize: Size(width ?? 0, 52),
            elevation: 0,
          );

    Widget button = outlined
        ? OutlinedButton(onPressed: isLoading ? null : onPressed, style: buttonStyle, child: child)
        : ElevatedButton(onPressed: isLoading ? null : onPressed, style: buttonStyle, child: child);

    if (width != null) {
      button = SizedBox(width: width, child: button);
    }

    return button
        .animate(target: onPressed != null ? 1 : 0)
        .shimmer(duration: 2.seconds, delay: 1.seconds, color: AppColors.accentLight.withOpacity(0.3));
  }
}
