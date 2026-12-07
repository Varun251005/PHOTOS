import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/constants/app_constants.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/core/utils/date_formatter.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/features/photo_import/presentation/widgets/import_flow_header.dart';
import 'package:pixora/features/photo_import/presentation/widgets/photo_grid_item.dart';
import 'package:pixora/features/photo_import/presentation/widgets/photo_selection_summary.dart';
import 'package:pixora/routing/app_router.dart';

class _PhotoDateGroup {
  const _PhotoDateGroup({
    required this.label,
    required this.assets,
  });

  final String label;
  final List<PhotoAsset> assets;
}

/// Screen 11: Multi-select device photo grid grouped by capture month/year.
class PhotoSelectionScreen extends ConsumerStatefulWidget {
  const PhotoSelectionScreen({super.key});

  @override
  ConsumerState<PhotoSelectionScreen> createState() =>
      _PhotoSelectionScreenState();
}

class _PhotoSelectionScreenState extends ConsumerState<PhotoSelectionScreen> {
  late final ScrollController _scrollController;
  bool _isPreparingImport = false;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 400) {
      ref.read(photoSelectionControllerProvider.notifier).loadNextPage();
    }
  }

  List<_PhotoDateGroup> _groupByMonthYear(List<PhotoAsset> assets) {
    final grouped = <String, List<PhotoAsset>>{};
    for (final asset in assets) {
      final key = DateFormatter.formatMonthYear(asset.capturedAt);
      grouped.putIfAbsent(key, () => <PhotoAsset>[]).add(asset);
    }
    return grouped.entries
        .map((e) => _PhotoDateGroup(label: e.key, assets: e.value))
        .toList();
  }

  Future<void> _handleImport() async {
    final selectionState = ref.read(photoSelectionControllerProvider);
    final selected = selectionState.selectedAssets;
    if (selected.isEmpty || _isPreparingImport) return;

    setState(() => _isPreparingImport = true);
    try {
      await ref
          .read(photoProcessingControllerProvider.notifier)
          .startImport(selected);
      if (!mounted) return;
      context.pushReplacement(AppRoutes.importProcessing);
    } finally {
      if (mounted) {
        setState(() => _isPreparingImport = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final selectionState = ref.watch(photoSelectionControllerProvider);
    final controller = ref.read(photoSelectionControllerProvider.notifier);
    final groups = _groupByMonthYear(selectionState.assets);
    final totalCount = selectionState.totalLibraryCount;
    final totalWord = totalCount == 1 ? 'photo' : 'photos';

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

              return Center(
                child: SizedBox(
                  width: maxWidth,
                  height: constraints.maxHeight,
                  child: Column(
                    children: [
                      ImportFlowHeader(
                        title: 'Select photos',
                        onBack: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(AppRoutes.importSource);
                          }
                        },
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppConstants.spacingLg,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${selectionState.sourceLabel} · $totalCount $totalWord',
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.secondaryText,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            TextButton(
                              onPressed: selectionState.assets.isEmpty
                                  ? null
                                  : controller.toggleSelectAll,
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 4,
                                ),
                                minimumSize: const Size(48, 32),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(
                                selectionState.allSelected
                                    ? 'Deselect all'
                                    : 'Select all',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Expanded(
                        child: _buildGridBody(
                          context,
                          selectionState: selectionState,
                          groups: groups,
                          controller: controller,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppConstants.spacingLg,
                          10,
                          AppConstants.spacingLg,
                          16,
                        ),
                        child: PhotoSelectionSummary(
                          selectedCount: selectionState.selectedCount,
                          isPreparing: _isPreparingImport,
                          onImport: _handleImport,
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

  Widget _buildGridBody(
    BuildContext context, {
    required PhotoSelectionState selectionState,
    required List<_PhotoDateGroup> groups,
    required PhotoSelectionController controller,
  }) {
    final textTheme = Theme.of(context).textTheme;

    if (selectionState.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryYellow),
      );
    }

    if (selectionState.errorMessage != null && selectionState.assets.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingLg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Could not load photos',
                style: textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                selectionState.errorMessage!,
                style: textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: controller.loadFromPhotoLibrary,
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    if (selectionState.assets.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingLg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.photo_library_outlined,
                size: 40,
                color: AppColors.secondaryText,
              ),
              const SizedBox(height: 12),
              Text(
                'No photos found here yet.',
                style: textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                'Go back to try Files & folders or capture a new photo.',
                style: textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return CustomScrollView(
      controller: _scrollController,
      slivers: [
        for (final group in groups) ...[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spacingLg,
              12,
              AppConstants.spacingLg,
              8,
            ),
            sliver: SliverToBoxAdapter(
              child: Text(
                group.label,
                style: textTheme.titleMedium?.copyWith(
                  color: AppColors.mainText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.spacingLg,
            ),
            sliver: SliverGrid.builder(
              itemCount: group.assets.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1.0,
              ),
              itemBuilder: (context, index) {
                final asset = group.assets[index];
                final isSelected =
                    selectionState.selectedIds.contains(asset.id);
                final isImported =
                    selectionState.alreadyImportedIds.contains(asset.id);
                return PhotoGridItem(
                  asset: asset,
                  thumbnailFuture: controller.getThumbnailFuture(asset),
                  isSelected: isSelected,
                  isAlreadyImported: isImported,
                  onTap: () => controller.toggleSelection(asset.id),
                );
              },
            ),
          ),
        ],
        if (selectionState.isLoadingMore)
          const SliverPadding(
            padding: EdgeInsets.symmetric(vertical: 20),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: AppColors.primaryYellow,
                  ),
                ),
              ),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 12)),
      ],
    );
  }
}
