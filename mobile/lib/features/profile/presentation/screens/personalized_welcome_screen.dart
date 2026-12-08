import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/constants/app_constants.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/features/onboarding/presentation/widgets/photo_stack_illustration.dart';
import 'package:pixora/features/profile/presentation/providers/profile_providers.dart';
import 'package:pixora/routing/app_router.dart';

/// Screen 07: Personalized animated welcome shown after creating a local profile.
class PersonalizedWelcomeScreen extends ConsumerStatefulWidget {
  const PersonalizedWelcomeScreen({super.key});

  @override
  ConsumerState<PersonalizedWelcomeScreen> createState() =>
      _PersonalizedWelcomeScreenState();
}

class _PersonalizedWelcomeScreenState
    extends ConsumerState<PersonalizedWelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  late final Animation<double> _illustrationOpacity;
  late final Animation<double> _illustrationScale;
  late final Animation<Offset> _illustrationSlide;

  late final Animation<double> _wordmarkOpacity;
  late final Animation<Offset> _wordmarkSlide;

  late final Animation<double> _greetingOpacity;
  late final Animation<Offset> _greetingSlide;

  late final Animation<double> _headingOpacity;
  late final Animation<double> _headingScale;

  late final Animation<double> _supportingOpacity;
  late final Animation<Offset> _supportingSlide;

  late final Animation<double> _ctaOpacity;
  late final Animation<Offset> _ctaSlide;

  bool _hasStarted = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2100),
    );

    _illustrationOpacity = _curvedInterval(0.05, 0.42);
    _illustrationScale = Tween<double>(begin: 0.88, end: 1.0).animate(
      _curvedInterval(0.05, 0.42),
    );
    _illustrationSlide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(_curvedInterval(0.05, 0.42));

    _wordmarkOpacity = _curvedInterval(0.22, 0.50);
    _wordmarkSlide = Tween<Offset>(
      begin: const Offset(0, 0.20),
      end: Offset.zero,
    ).animate(_curvedInterval(0.22, 0.50));

    _greetingOpacity = _curvedInterval(0.38, 0.66);
    _greetingSlide = Tween<Offset>(
      begin: const Offset(0, 0.24),
      end: Offset.zero,
    ).animate(_curvedInterval(0.38, 0.66));

    _headingOpacity = _curvedInterval(0.54, 0.78);
    _headingScale = Tween<double>(begin: 0.94, end: 1.0).animate(
      _curvedInterval(0.54, 0.78),
    );

    _supportingOpacity = _curvedInterval(0.68, 0.88);
    _supportingSlide = Tween<Offset>(
      begin: const Offset(0, 0.16),
      end: Offset.zero,
    ).animate(_curvedInterval(0.68, 0.88));

    _ctaOpacity = _curvedInterval(0.80, 1.00);
    _ctaSlide = Tween<Offset>(
      begin: const Offset(0, 0.20),
      end: Offset.zero,
    ).animate(_curvedInterval(0.80, 1.00));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasStarted) return;
    _hasStarted = true;

    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1.0;
    } else {
      _controller.forward();
    }
  }

  CurvedAnimation _curvedInterval(double begin, double end) {
    return CurvedAnimation(
      parent: _controller,
      curve: Interval(begin, end, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final profile = ref.watch(profileControllerProvider).value;
    final displayName = profile?.displayName ?? 'Friend';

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
              final isCompactHeight = constraints.maxHeight < 650;
              final illustrationSize = isCompactHeight ? 156.0 : 196.0;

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
                            const Spacer(flex: 2),
                            FadeTransition(
                              opacity: _illustrationOpacity,
                              child: SlideTransition(
                                position: _illustrationSlide,
                                child: ScaleTransition(
                                  scale: _illustrationScale,
                                  child: PhotoStackIllustration(
                                    size: illustrationSize,
                                    onYellowBackground: true,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(height: isCompactHeight ? 16 : 22),
                            FadeTransition(
                              opacity: _wordmarkOpacity,
                              child: SlideTransition(
                                position: _wordmarkSlide,
                                child: Text(
                                  AppConstants.wordmark,
                                  style: textTheme.displaySmall?.copyWith(
                                    color: AppColors.mainText,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                            SizedBox(height: isCompactHeight ? 18 : 24),
                            FadeTransition(
                              opacity: _greetingOpacity,
                              child: SlideTransition(
                                position: _greetingSlide,
                                child: Text(
                                  'Hello, $displayName!',
                                  style: textTheme.titleLarge?.copyWith(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF5E4500),
                                    letterSpacing: -0.2,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            FadeTransition(
                              opacity: _headingOpacity,
                              child: ScaleTransition(
                                scale: _headingScale,
                                child: Text(
                                  'Welcome to Pixora ✨',
                                  style: textTheme.headlineMedium?.copyWith(
                                    color: AppColors.mainText,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            FadeTransition(
                              opacity: _supportingOpacity,
                              child: SlideTransition(
                                position: _supportingSlide,
                                child: Column(
                                  children: [
                                    Text(
                                      'Every face. Every memory. Organized.',
                                      style: textTheme.titleMedium?.copyWith(
                                        color: AppColors.mainText,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Your personal photo library is ready.',
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: AppColors.splashFooterText,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const Spacer(flex: 3),
                            FadeTransition(
                              opacity: _ctaOpacity,
                              child: SlideTransition(
                                position: _ctaSlide,
                                child: SizedBox(
                                  width: double.infinity,
                                  child: FilledButton(
                                    onPressed: () =>
                                        context.push(AppRoutes.importPermission),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.mainText,
                                      foregroundColor:
                                          AppColors.backgroundCream,
                                    ),
                                    child: const Text('Enter Pixora'),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(height: isCompactHeight ? 18 : 26),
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
