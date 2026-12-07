import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/constants/app_constants.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/features/onboarding/presentation/widgets/onboarding_bottom_action.dart';
import 'package:pixora/features/onboarding/presentation/widgets/photo_stack_illustration.dart';
import 'package:pixora/routing/app_router.dart';

/// Screen 05: Local-first entry screen inviting the user to create a profile.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.backgroundCream,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.backgroundCream,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final maxWidth = math.min(
                constraints.maxWidth,
                AppConstants.maxContentWidth,
              );
              final isCompactHeight = constraints.maxHeight < 650;
              final illustrationSize = isCompactHeight ? 168.0 : 208.0;

              return Center(
                child: SizedBox(
                  width: maxWidth,
                  height: constraints.maxHeight,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppConstants.spacingLg,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: Column(
                          children: [
                            const Spacer(flex: 3),
                            PhotoStackIllustration(size: illustrationSize),
                            SizedBox(height: isCompactHeight ? 20 : 28),
                            Text(
                              'Welcome to ${AppConstants.appName}',
                              style: textTheme.headlineMedium,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Your people. Your stories.\nFinally, a place for every memory.',
                              style: textTheme.bodyLarge,
                              textAlign: TextAlign.center,
                            ),
                            const Spacer(flex: 3),
                            OnboardingBottomAction(
                              label: 'Create your profile',
                              onPressed: () =>
                                  context.push(AppRoutes.profileCreate),
                              footerText: 'Your memories stay yours. Always.',
                            ),
                            SizedBox(height: isCompactHeight ? 14 : 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
