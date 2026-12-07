import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/constants/app_constants.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/features/onboarding/presentation/widgets/photo_stack_illustration.dart';
import 'package:pixora/features/profile/domain/models/user_profile.dart';
import 'package:pixora/features/profile/presentation/providers/profile_providers.dart';
import 'package:pixora/routing/app_router.dart';

/// Initial Pixora splash screen matching the yellow brand reference.
///
/// Checks local profile storage on launch:
/// - Returning users with a saved profile route directly to Home.
/// - First-time users proceed via "Meet Pixora" to onboarding.
/// - Storage read failures surface a recoverable retry action.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _hasRedirectedToHome = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final current = ref.read(profileControllerProvider);
      _maybeRedirectReturningUser(current);
    });
  }

  void _maybeRedirectReturningUser(AsyncValue<UserProfile?> profileAsync) {
    if (_hasRedirectedToHome || !mounted) return;
    if (profileAsync case AsyncData(value: _?)) {
      _hasRedirectedToHome = true;
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<UserProfile?>>(
      profileControllerProvider,
      (_, next) => _maybeRedirectReturningUser(next),
    );

    final profileAsync = ref.watch(profileControllerProvider);
    final textTheme = Theme.of(context).textTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.primaryYellow,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.primaryYellow,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final maxWidth = math.min(
                constraints.maxWidth,
                AppConstants.maxContentWidth,
              );
              final isCompactHeight = constraints.maxHeight < 640;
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
                            PhotoStackIllustration(
                              size: illustrationSize,
                              onYellowBackground: true,
                            ),
                            SizedBox(height: isCompactHeight ? 18 : 26),
                            Text(
                              AppConstants.wordmark,
                              style: textTheme.displaySmall?.copyWith(
                                color: AppColors.mainText,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              AppConstants.splashTagline,
                              style: textTheme.titleMedium?.copyWith(
                                color: AppColors.mainText,
                                fontWeight: FontWeight.w700,
                                height: 1.38,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const Spacer(flex: 3),
                            _SplashBottomSection(
                              profileAsync: profileAsync,
                              onMeetPixora: () =>
                                  context.push(AppRoutes.onboarding),
                              onRetry: () => ref
                                  .read(profileControllerProvider.notifier)
                                  .reload(),
                            ),
                            const SizedBox(height: 16),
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

class _SplashBottomSection extends StatelessWidget {
  const _SplashBottomSection({
    required this.profileAsync,
    required this.onMeetPixora,
    required this.onRetry,
  });

  final AsyncValue<UserProfile?> profileAsync;
  final VoidCallback onMeetPixora;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (profileAsync.isLoading) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            AppConstants.splashFooter,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.splashFooterText,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: AppColors.mainText,
            ),
          ),
          const SizedBox(height: 8),
        ],
      );
    }

    if (profileAsync.hasError) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.backgroundCream,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Could not load your local profile.',
              style: textTheme.titleMedium?.copyWith(
                color: AppColors.mainText,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'Your saved data was left untouched. Please try again.',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.secondaryText,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.darkGold,
              ),
              child: const Text('Try again'),
            ),
          ],
        ),
      );
    }

    // Returning user waiting for post-frame navigation to Home.
    if (profileAsync.value != null) {
      return const SizedBox(height: 48);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          AppConstants.splashFooter,
          style: textTheme.bodySmall?.copyWith(
            color: AppColors.splashFooterText,
            fontWeight: FontWeight.w500,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: onMeetPixora,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.mainText,
            padding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 10,
            ),
            textStyle: textTheme.labelLarge,
          ),
          child: const Text(AppConstants.splashAction),
        ),
      ],
    );
  }
}
