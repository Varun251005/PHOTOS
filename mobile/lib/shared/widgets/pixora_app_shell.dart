import 'package:flutter/material.dart';
import 'package:pixora/core/constants/app_constants.dart';
import 'package:pixora/core/theme/app_colors.dart';

/// Basic responsive application shell for post-onboarding Pixora screens.
class PixoraAppShell extends StatelessWidget {
  const PixoraAppShell({
    super.key,
    required this.child,
    this.title = AppConstants.wordmark,
  });

  final Widget child;
  final String title;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      appBar: AppBar(
        title: Text(
          title,
          style: textTheme.titleLarge?.copyWith(
            color: AppColors.darkGold,
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppConstants.maxContentWidth,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
