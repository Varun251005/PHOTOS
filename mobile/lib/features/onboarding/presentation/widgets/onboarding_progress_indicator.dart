import 'package:flutter/material.dart';
import 'package:pixora/core/theme/app_colors.dart';

/// Three-step animated pill progress indicator for Pixora onboarding.
class OnboardingProgressIndicator extends StatelessWidget {
  const OnboardingProgressIndicator({
    super.key,
    required this.currentPage,
    required this.totalPages,
  });

  final int currentPage;
  final int totalPages;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(totalPages, (index) {
        final isActive = index == currentPage;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          margin: EdgeInsets.only(right: index == totalPages - 1 ? 0 : 6),
          width: isActive ? 22 : 6,
          height: 6,
          decoration: BoxDecoration(
            color: isActive
                ? AppColors.primaryYellow
                : AppColors.inactiveIndicator,
            borderRadius: BorderRadius.circular(999),
          ),
        );
      }),
    );
  }
}
