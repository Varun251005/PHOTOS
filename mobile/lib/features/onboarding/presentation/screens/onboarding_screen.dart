import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/constants/app_constants.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/features/onboarding/presentation/widgets/onboarding_bottom_action.dart';
import 'package:pixora/features/onboarding/presentation/widgets/onboarding_header.dart';
import 'package:pixora/features/onboarding/presentation/widgets/onboarding_progress_indicator.dart';
import 'package:pixora/features/onboarding/presentation/widgets/people_avatar_group.dart';
import 'package:pixora/features/onboarding/presentation/widgets/photo_stack_illustration.dart';
import 'package:pixora/routing/app_router.dart';

class _OnboardingPageData {
  const _OnboardingPageData({
    required this.sectionLabel,
    required this.heading,
    required this.description,
    required this.ctaLabel,
    this.footerText,
    this.showsPeople = false,
  });

  final String sectionLabel;
  final String heading;
  final String description;
  final String ctaLabel;
  final String? footerText;
  final bool showsPeople;
}

const _onboardingPages = <_OnboardingPageData>[
  _OnboardingPageData(
    sectionLabel: '01 / YOUR MEMORIES',
    heading: 'Less searching.\nMore remembering.',
    description:
        'Bring all your photos together in one happy, beautifully organized place.',
    ctaLabel: 'Continue',
    footerText: AppConstants.onboardingFooter,
  ),
  _OnboardingPageData(
    sectionLabel: '02 / YOUR PEOPLE',
    heading: 'Your favorite faces.\nAll in one place.',
    description:
        'Pixora finds familiar faces and brings their memories together, automatically.',
    ctaLabel: 'Continue',
    footerText: AppConstants.onboardingFooter,
    showsPeople: true,
  ),
  _OnboardingPageData(
    sectionLabel: '03 / YOUR PRIVACY',
    heading: 'Smart on your phone.\nPrivate by design.',
    description:
        'Face recognition happens on your device. Your photos stay yours. Always.',
    ctaLabel: "Let's get started",
  ),
];

/// Three-page onboarding flow for Pixora (Your Memories, Your People, Your Privacy).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _animateToPage(int page) {
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  void _handleContinue() {
    if (_currentPage < _onboardingPages.length - 1) {
      _animateToPage(_currentPage + 1);
    } else {
      _completeOnboarding();
    }
  }

  void _handleSkip() {
    final lastPageIndex = _onboardingPages.length - 1;
    if (_currentPage < lastPageIndex) {
      _animateToPage(lastPageIndex);
    } else {
      _completeOnboarding();
    }
  }

  void _completeOnboarding() {
    context.push(AppRoutes.welcome);
  }

  @override
  Widget build(BuildContext context) {
    final currentData = _onboardingPages[_currentPage];

    return PopScope(
      canPop: _currentPage == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentPage > 0) {
          _animateToPage(_currentPage - 1);
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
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

                return Center(
                  child: SizedBox(
                    width: maxWidth,
                    height: constraints.maxHeight,
                    child: Column(
                      children: [
                        OnboardingHeader(onSkip: _handleSkip),
                        Expanded(
                          child: PageView.builder(
                            controller: _pageController,
                            itemCount: _onboardingPages.length,
                            onPageChanged: (index) {
                              setState(() => _currentPage = index);
                            },
                            itemBuilder: (context, index) {
                              return _OnboardingPageView(
                                page: _onboardingPages[index],
                                availableHeight: constraints.maxHeight,
                                availableWidth: maxWidth,
                                isCompactHeight: isCompactHeight,
                              );
                            },
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            AppConstants.spacingLg,
                            AppConstants.spacingSm,
                            AppConstants.spacingLg,
                            isCompactHeight ? 14 : 20,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              OnboardingProgressIndicator(
                                currentPage: _currentPage,
                                totalPages: _onboardingPages.length,
                              ),
                              SizedBox(height: isCompactHeight ? 16 : 20),
                              OnboardingBottomAction(
                                label: currentData.ctaLabel,
                                onPressed: _handleContinue,
                                footerText: currentData.footerText,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingPageView extends StatelessWidget {
  const _OnboardingPageView({
    required this.page,
    required this.availableHeight,
    required this.availableWidth,
    required this.isCompactHeight,
  });

  final _OnboardingPageData page;
  final double availableHeight;
  final double availableWidth;
  final bool isCompactHeight;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final illustrationSize = isCompactHeight ? 168.0 : 208.0;
    final avatarSize = math.min(
      82.0,
      (availableWidth - (AppConstants.spacingLg * 2) - 24) / 3,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppConstants.spacingLg),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: math.max(0, availableHeight - 230),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            SizedBox(
              height: page.showsPeople
                  ? (isCompactHeight ? 4 : 8)
                  : (isCompactHeight ? 8 : 18),
            ),
            Center(
              child: page.showsPeople
                  ? PeopleAvatarGroup(avatarSize: avatarSize)
                  : PhotoStackIllustration(size: illustrationSize),
            ),
            SizedBox(height: isCompactHeight ? 20 : 32),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  page.sectionLabel,
                  style: textTheme.labelSmall,
                ),
                const SizedBox(height: 10),
                Text(
                  page.heading,
                  style: textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                Text(
                  page.description,
                  style: textTheme.bodyLarge,
                ),
              ],
            ),
            SizedBox(height: isCompactHeight ? 12 : 24),
          ],
        ),
      ),
    );
  }
}
