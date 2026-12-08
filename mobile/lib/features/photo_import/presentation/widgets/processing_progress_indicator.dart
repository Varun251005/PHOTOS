import 'package:flutter/material.dart';
import 'package:pixora/core/theme/app_colors.dart';

/// Green animated progress bar on a cream track for Screen 12.
class ProcessingProgressIndicator extends StatelessWidget {
  const ProcessingProgressIndicator({
    super.key,
    required this.progress,
  });

  final double progress;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: clamped),
        duration: Duration(milliseconds: disableAnimations ? 0 : 260),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) {
          return LinearProgressIndicator(
            value: value,
            minHeight: 8,
            backgroundColor: AppColors.progressTrack,
            valueColor: const AlwaysStoppedAnimation<Color>(
              AppColors.successGreen,
            ),
          );
        },
      ),
    );
  }
}
