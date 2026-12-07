import 'package:flutter/material.dart';
import 'package:pixora/core/constants/app_constants.dart';
import 'package:pixora/core/theme/app_colors.dart';

/// Bottom CTA button and optional subtle footer caption for onboarding pages.
class OnboardingBottomAction extends StatelessWidget {
  const OnboardingBottomAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.footerText,
  });

  final String label;
  final VoidCallback onPressed;
  final String? footerText;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: onPressed,
            child: Text(label),
          ),
        ),
        SizedBox(height: footerText != null ? 14 : AppConstants.spacingLg),
        if (footerText != null)
          Text(
            footerText!,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.secondaryText,
            ),
            textAlign: TextAlign.center,
          ),
      ],
    );
  }
}
