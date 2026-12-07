import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/constants/app_constants.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_import_progress.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/features/photo_import/presentation/widgets/import_flow_header.dart';
import 'package:pixora/features/photo_import/presentation/widgets/processing_progress_indicator.dart';
import 'package:pixora/routing/app_router.dart';

/// Screen 12: Real-time local photo import & placeholder AI preparation UI.
class AiProcessingScreen extends ConsumerStatefulWidget {
  const AiProcessingScreen({super.key});

  @override
  ConsumerState<AiProcessingScreen> createState() => _AiProcessingScreenState();
}

class _AiProcessingScreenState extends ConsumerState<AiProcessingScreen> {
  bool _hasNavigatedComplete = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final current = ref.read(photoProcessingControllerProvider);
      if (current.isComplete) {
        _navigateToComplete();
      } else if (current.stage == PhotoProcessingStage.idle) {
        ref
            .read(photoProcessingControllerProvider.notifier)
            .resumeRecoverableBatch();
      }
    });
  }

  void _navigateToComplete() {
    if (_hasNavigatedComplete || !mounted) return;
    _hasNavigatedComplete = true;
    context.go(AppRoutes.importComplete);
  }

  void _continueInBackground() {
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<PhotoImportProgress>(
      photoProcessingControllerProvider,
      (_, next) {
        if (next.isComplete) {
          _navigateToComplete();
        }
      },
    );

    final textTheme = Theme.of(context).textTheme;
    final progress = ref.watch(photoProcessingControllerProvider);
    final controller = ref.read(photoProcessingControllerProvider.notifier);
    final previewAssets = controller.previewAssets;
    final total = progress.totalCount;
    final photoWord = total == 1 ? 'photo' : 'photos';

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
                  child: Column(
                    children: [
                      ImportFlowHeader(
                        title: 'A little Pixora magic',
                        onBack: _continueInBackground,
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppConstants.spacingLg,
                          ),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: math.max(0, constraints.maxHeight - 64),
                            ),
                            child: IntrinsicHeight(
                              child: Column(
                                children: [
                                  SizedBox(height: isCompactHeight ? 8 : 16),
                                  _PreviewRow(
                                    assets: previewAssets,
                                    availableWidth:
                                        maxWidth - (AppConstants.spacingLg * 2),
                                  ),
                                  SizedBox(height: isCompactHeight ? 22 : 30),
                                  Text(
                                    'Finding the familiar',
                                    style: textTheme.headlineMedium,
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    "We're organizing $total $photoWord and looking for the people who make them special.",
                                    style: textTheme.bodyLarge,
                                    textAlign: TextAlign.center,
                                  ),
                                  SizedBox(height: isCompactHeight ? 18 : 24),
                                  ProcessingProgressIndicator(
                                    progress: progress.fraction,
                                  ),
                                  const SizedBox(height: 12),
                                  AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 200),
                                    child: Text(
                                      progress.statusMessage.isEmpty
                                          ? 'Starting local import...'
                                          : progress.statusMessage,
                                      key: ValueKey<String>(
                                        progress.statusMessage,
                                      ),
                                      style: textTheme.bodySmall?.copyWith(
                                        color: AppColors.secondaryText,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  SizedBox(height: isCompactHeight ? 18 : 24),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: AppColors.paleYellow,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Padding(
                                          padding: EdgeInsets.only(top: 2),
                                          child: Icon(
                                            Icons.lock_outline_rounded,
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
                                                'Private, even while processing',
                                                style: textTheme.titleMedium
                                                    ?.copyWith(
                                                  color: AppColors.mainText,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                'Face recognition runs entirely on this device.',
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
                                  if (progress.stage ==
                                          PhotoProcessingStage.cancelled ||
                                      progress.stage ==
                                          PhotoProcessingStage.failed) ...[
                                    const SizedBox(height: 14),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        TextButton(
                                          onPressed:
                                              controller.resumeRecoverableBatch,
                                          child: const Text('Resume import'),
                                        ),
                                        const SizedBox(width: 12),
                                        TextButton(
                                          onPressed: () => context.go(
                                            AppRoutes.importSource,
                                          ),
                                          child: const Text('Choose photos'),
                                        ),
                                      ],
                                    ),
                                  ],
                                  const Spacer(),
                                  const SizedBox(height: 16),
                                  SizedBox(
                                    width: double.infinity,
                                    child: FilledButton(
                                      onPressed: _continueInBackground,
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppColors.paleYellow,
                                        foregroundColor: AppColors.mainText,
                                      ),
                                      child: const Text(
                                        'Continue in app',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Import keeps running while Pixora is open. Progress is saved if you close the app.',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: AppColors.secondaryText,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  if (progress.isRunning) ...[
                                    const SizedBox(height: 6),
                                    TextButton(
                                      onPressed: controller.cancelImport,
                                      child: const Text('Pause & save progress'),
                                    ),
                                  ],
                                  SizedBox(height: isCompactHeight ? 12 : 18),
                                ],
                              ),
                            ),
                          ),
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
    );
  }
}

class _PreviewRow extends ConsumerWidget {
  const _PreviewRow({
    required this.assets,
    required this.availableWidth,
  });

  final List<PhotoAsset> assets;
  final double availableWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final displayed = assets.take(3).toList();
    final selectionController =
        ref.read(photoSelectionControllerProvider.notifier);
    final boxWidth = math.min(96.0, math.max(48.0, (availableWidth - 20) / 3));
    final boxHeight = boxWidth * 1.16;

    if (displayed.isEmpty) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(
          3,
          (index) => Padding(
            padding: EdgeInsets.only(right: index == 2 ? 0 : 10),
            child: _PreviewBox(
              width: boxWidth,
              height: boxHeight,
              bytesFuture: Future.value(null),
            ),
          ),
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < displayed.length; i++)
          Padding(
            padding:
                EdgeInsets.only(right: i == displayed.length - 1 ? 0 : 10),
            child: _PreviewBox(
              width: boxWidth,
              height: boxHeight,
              inlineBytes: displayed[i].inlinePreviewBytes,
              bytesFuture:
                  selectionController.getThumbnailFuture(displayed[i]),
            ),
          ),
      ],
    );
  }
}

class _PreviewBox extends StatelessWidget {
  const _PreviewBox({
    required this.width,
    required this.height,
    required this.bytesFuture,
    this.inlineBytes,
  });

  final double width;
  final double height;
  final Future<Uint8List?> bytesFuture;
  final Uint8List? inlineBytes;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.paleYellow,
        borderRadius: BorderRadius.circular(14),
      ),
      clipBehavior: Clip.antiAlias,
      child: inlineBytes != null && inlineBytes!.isNotEmpty
          ? Image.memory(inlineBytes!, fit: BoxFit.cover)
          : FutureBuilder<Uint8List?>(
              future: bytesFuture,
              builder: (context, snapshot) {
                final bytes = snapshot.data;
                if (bytes != null && bytes.isNotEmpty) {
                  return Image.memory(bytes, fit: BoxFit.cover);
                }
                return const Center(
                  child: Icon(
                    Icons.photo_outlined,
                    size: 26,
                    color: AppColors.darkGold,
                  ),
                );
              },
            ),
    );
  }
}
