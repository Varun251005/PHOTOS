import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/constants/app_constants.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/features/photo_import/presentation/widgets/import_statistics_card.dart';
import 'package:pixora/routing/app_router.dart';

/// Screen 13: Summary of imported photos and honest AI recognition readiness.
class ImportCompleteScreen extends ConsumerStatefulWidget {
  const ImportCompleteScreen({super.key});

  @override
  ConsumerState<ImportCompleteScreen> createState() =>
      _ImportCompleteScreenState();
}

class _ImportCompleteScreenState extends ConsumerState<ImportCompleteScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _cardScale;
  late final Animation<double> _cardOpacity;
  late final Animation<double> _checkScale;
  late final Animation<double> _statsOpacity;
  late final Animation<Offset> _statsSlide;

  bool _hasStarted = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );
    _cardOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic),
    );
    _cardScale = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic),
      ),
    );
    _checkScale = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.20, 0.72, curve: Curves.easeOutBack),
      ),
    );
    _statsOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.35, 1.0, curve: Curves.easeOutCubic),
    );
    _statsSlide = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.35, 1.0, curve: Curves.easeOutCubic),
      ),
    );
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

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final progress = ref.watch(photoProcessingControllerProvider);
    final importedAsync = ref.watch(importedPhotosProvider);

    final importedCount = progress.importedCount > 0
        ? progress.importedCount
        : (importedAsync.value?.length ?? 0);
    final hasAiResults = progress.hasAiResults;
    final peopleValue =
        hasAiResults ? '${progress.recognizedPeopleCount}' : '—';
    final reviewValue = hasAiResults ? '${progress.facesToReviewCount}' : '—';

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
                              opacity: _cardOpacity,
                              child: ScaleTransition(
                                scale: _cardScale,
                                child: Container(
                                  width: double.infinity,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: isCompactHeight ? 24 : 32,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.paleYellow,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Column(
                                    children: [
                                      ScaleTransition(
                                        scale: _checkScale,
                                        child: const Icon(
                                          Icons.check_rounded,
                                          size: 36,
                                          color: AppColors.successGreen,
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      Text(
                                        'All tucked in!',
                                        style: textTheme.headlineMedium,
                                        textAlign: TextAlign.center,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Your memories are ready to explore.',
                                        style: textTheme.bodyMedium?.copyWith(
                                          color: AppColors.secondaryText,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            FadeTransition(
                              opacity: _statsOpacity,
                              child: SlideTransition(
                                position: _statsSlide,
                                child: Column(
                                  children: [
                                    IntrinsicHeight(
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Expanded(
                                            child: ImportStatisticsCard(
                                              value: '$importedCount',
                                              label: 'Photos',
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: ImportStatisticsCard(
                                              value: peopleValue,
                                              label: 'People',
                                              caption: hasAiResults
                                                  ? null
                                                  : 'Pending AI',
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: ImportStatisticsCard(
                                              value: reviewValue,
                                              label: 'To review',
                                              caption: hasAiResults
                                                  ? null
                                                  : 'Pending AI',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    if (progress.aiProcessedPhotos != null) ...[
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 12,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.paleYellow,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          border: Border.all(
                                            color: AppColors.inputBorder,
                                          ),
                                        ),
                                        child: Text(
                                          [
                                            'AI scanned: ${progress.aiProcessedPhotos} photos',
                                            'Faces: ${progress.aiDetectedFacesCount ?? 0}',
                                            'Auto-organized: ${progress.aiAutoConfirmedCount ?? 0}',
                                            'Suggested: ${progress.aiSuggestedCount ?? 0}',
                                            'Unidentified: ${progress.aiUnidentifiedCount ?? 0}',
                                            if ((progress.aiFailedPhotos ?? 0) >
                                                0)
                                              'Failed: ${progress.aiFailedPhotos}',
                                            if ((progress.aiSkippedPhotos ??
                                                    0) >
                                                0)
                                              'Skipped: ${progress.aiSkippedPhotos}',
                                          ].join(' · '),
                                          style: textTheme.bodySmall?.copyWith(
                                            color: AppColors.mainText,
                                            height: 1.4,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                    ],
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: AppColors.privacyGreen,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: AppColors.privacyGreenBorder,
                                        ),
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Padding(
                                            padding: EdgeInsets.only(top: 2),
                                            child: Icon(
                                              Icons.group_outlined,
                                              size: 20,
                                              color: AppColors.mainText,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  hasAiResults
                                                      ? ((progress.facesToReviewCount ?? 0) > 0
                                                          ? 'A few faces need a name'
                                                          : 'On-device AI scan complete')
                                                      : 'On-device face grouping ready',
                                                  style: textTheme.titleMedium
                                                      ?.copyWith(
                                                    color: AppColors.mainText,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  hasAiResults
                                                      ? ((progress.facesToReviewCount ?? 0) > 0
                                                          ? 'Help Pixora get to know your people.'
                                                          : 'No new faces waiting for review right now.')
                                                      : 'Your photos are tucked in. Face recognition runs once models are ready.',
                                                  style: textTheme.bodySmall
                                                      ?.copyWith(
                                                    color:
                                                        AppColors.secondaryText,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const Spacer(flex: 3),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: () => context.go(AppRoutes.home),
                                child: const Text('Explore my photos'),
                              ),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: () => context.go(AppRoutes.people),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.paleYellow,
                                  foregroundColor: AppColors.mainText,
                                ),
                                child: const Text('Meet my people'),
                              ),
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
