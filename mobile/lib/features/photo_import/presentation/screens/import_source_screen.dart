import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/constants/app_constants.dart';
import 'package:pixora/core/errors/app_exceptions.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/features/photo_import/presentation/widgets/import_flow_header.dart';
import 'package:pixora/features/photo_import/presentation/widgets/import_source_card.dart';
import 'package:pixora/routing/app_router.dart';

/// Screen 10: Choose import source (Photo library, Files & folders, or Take a photo).
class ImportSourceScreen extends ConsumerStatefulWidget {
  const ImportSourceScreen({super.key});

  @override
  ConsumerState<ImportSourceScreen> createState() => _ImportSourceScreenState();
}

class _ImportSourceScreenState extends ConsumerState<ImportSourceScreen> {
  PhotoImportSourceType _selectedSource = PhotoImportSourceType.photoLibrary;
  PhotoImportSourceType? _busySource;
  String? _statusError;

  Future<void> _openPhotoLibrary() async {
    if (_busySource != null) return;
    setState(() {
      _selectedSource = PhotoImportSourceType.photoLibrary;
      _busySource = PhotoImportSourceType.photoLibrary;
      _statusError = null;
    });

    try {
      final service = ref.read(photoImportServiceProvider);
      var permission = await service.checkPermission();
      if (!permission.hasAccess) {
        permission = await service.requestPermission();
      }
      if (!mounted) return;

      if (!permission.hasAccess) {
        context.push(AppRoutes.importPermission);
        return;
      }

      await ref
          .read(photoSelectionControllerProvider.notifier)
          .loadFromPhotoLibrary();
      if (!mounted) return;
      context.push(AppRoutes.photoSelection);
    } on PhotoImportException catch (error) {
      if (!mounted) return;
      setState(() => _statusError = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _statusError = 'Could not open your photo library right now.';
      });
    } finally {
      if (mounted) {
        setState(() => _busySource = null);
      }
    }
  }

  Future<void> _openFilesAndFolders() async {
    if (_busySource != null) return;
    setState(() {
      _selectedSource = PhotoImportSourceType.filesAndFolders;
      _busySource = PhotoImportSourceType.filesAndFolders;
      _statusError = null;
    });

    try {
      final picked =
          await ref.read(photoImportServiceProvider).pickFilesOrFolder();
      if (!mounted) return;
      if (picked.isEmpty) {
        // User cancelled file/folder picker cleanly.
        return;
      }

      await ref
          .read(photoSelectionControllerProvider.notifier)
          .loadCustomSourceAssets(
            picked,
            sourceLabel: 'Files & folders',
            preselectAll: true,
          );
      if (!mounted) return;
      context.push(AppRoutes.photoSelection);
    } on PhotoImportException catch (error) {
      if (!mounted) return;
      setState(() => _statusError = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _statusError = 'Could not access files right now. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _busySource = null);
      }
    }
  }

  Future<void> _openCamera() async {
    if (_busySource != null) return;
    setState(() {
      _selectedSource = PhotoImportSourceType.camera;
      _busySource = PhotoImportSourceType.camera;
      _statusError = null;
    });

    try {
      final captured = await ref.read(photoImportServiceProvider).takePhoto();
      if (!mounted) return;
      if (captured == null) {
        // User cancelled camera capture cleanly.
        return;
      }

      await ref
          .read(photoSelectionControllerProvider.notifier)
          .loadCustomSourceAssets(
            [captured],
            sourceLabel: 'Camera',
            preselectAll: true,
          );
      if (!mounted) return;
      context.push(AppRoutes.photoSelection);
    } on PhotoImportException catch (error) {
      if (!mounted) return;
      setState(() => _statusError = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _statusError = 'Could not open the camera right now.';
      });
    } finally {
      if (mounted) {
        setState(() => _busySource = null);
      }
    }
  }

  void _showImportHelpSheet() {
    final textTheme = Theme.of(context).textTheme;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.backgroundCream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppConstants.spacingLg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Importing tips',
                  style: textTheme.titleLarge?.copyWith(
                    color: AppColors.mainText,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '• Photo library reads your camera roll safely without moving or deleting originals.\n'
                  '• Files & folders lets you import images saved in Downloads or custom folders.\n'
                  '• On Android/iOS, if access was denied earlier, you can enable it anytime in Settings.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.secondaryText,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Got it'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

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

              return Center(
                child: SizedBox(
                  width: maxWidth,
                  height: constraints.maxHeight,
                  child: Column(
                    children: [
                      ImportFlowHeader(
                        title: 'Bring your photos',
                        onBack: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(AppRoutes.importPermission);
                          }
                        },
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
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text(
                                    'Choose where your memories live.',
                                    style: textTheme.bodyLarge,
                                  ),
                                  SizedBox(height: isCompactHeight ? 16 : 22),
                                  ImportSourceCard(
                                    icon: Icons.photo_library_outlined,
                                    title: 'Photo library',
                                    description: 'Import from your camera roll.',
                                    isSelected: _selectedSource ==
                                        PhotoImportSourceType.photoLibrary,
                                    isBusy: _busySource ==
                                        PhotoImportSourceType.photoLibrary,
                                    onTap: _openPhotoLibrary,
                                  ),
                                  const SizedBox(height: 12),
                                  ImportSourceCard(
                                    icon: Icons.folder_outlined,
                                    title: 'Files & folders',
                                    description:
                                        'Choose a folder from your device.',
                                    isSelected: _selectedSource ==
                                        PhotoImportSourceType.filesAndFolders,
                                    isBusy: _busySource ==
                                        PhotoImportSourceType.filesAndFolders,
                                    onTap: _openFilesAndFolders,
                                  ),
                                  const SizedBox(height: 12),
                                  ImportSourceCard(
                                    icon: Icons.add_rounded,
                                    title: 'Take a photo',
                                    description: 'Capture a new memory.',
                                    isSelected: _selectedSource ==
                                        PhotoImportSourceType.camera,
                                    isBusy: _busySource ==
                                        PhotoImportSourceType.camera,
                                    onTap: _openCamera,
                                  ),
                                  SizedBox(height: isCompactHeight ? 14 : 18),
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
                                            Icons.check_rounded,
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
                                                'Start small, add more later',
                                                style: textTheme.titleMedium
                                                    ?.copyWith(
                                                  color: AppColors.mainText,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                'Pixora keeps your originals exactly where they are.',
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
                                  const SizedBox(height: 10),
                                  TextButton(
                                    onPressed: _showImportHelpSheet,
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 6,
                                      ),
                                      minimumSize: const Size(48, 36),
                                    ),
                                    child: const Text('Having trouble importing?'),
                                  ),
                                  if (_statusError != null) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      _statusError!,
                                      style: textTheme.bodySmall?.copyWith(
                                        color: AppColors.errorRed,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                  const Spacer(),
                                  const SizedBox(height: 16),
                                  SizedBox(
                                    width: double.infinity,
                                    child: FilledButton(
                                      onPressed: _busySource != null
                                          ? null
                                          : _openPhotoLibrary,
                                      child: const Text(
                                        'Continue with photo library',
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: isCompactHeight ? 14 : 20),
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
