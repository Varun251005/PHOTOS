import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/constants/app_constants.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/core/utils/date_formatter.dart';
import 'package:pixora/features/face_recognition/presentation/providers/ai_processing_providers.dart';
import 'package:pixora/features/gallery/presentation/providers/gallery_providers.dart';
import 'package:pixora/features/gallery/presentation/screens/album_photo_viewer_screen.dart';
import 'package:pixora/features/gallery/presentation/screens/library_state_screens.dart';
import 'package:pixora/features/people/presentation/providers/people_providers.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_import_progress.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/features/photo_import/presentation/widgets/processing_progress_indicator.dart';
import 'package:pixora/features/profile/presentation/providers/profile_providers.dart';
import 'package:pixora/routing/app_router.dart';
import 'package:pixora/shared/widgets/pixora_bottom_nav_shell.dart';
import 'package:pixora/shared/widgets/pixora_local_image.dart';
import 'package:pixora/shared/widgets/pixora_ui.dart';

/// 14 · Photos home screen matching the approved Pixora Figma specification.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileControllerProvider).value;
    final importedAsync = ref.watch(importedPhotosProvider);
    final peopleAsync = ref.watch(peopleControllerProvider);
    final processing = ref.watch(photoProcessingControllerProvider);
    final aiState = ref.watch(explicitAiProcessingControllerProvider);

    return PixoraBottomNavScaffold(
      activeTab: PixoraNavTab.photos,
      body: importedAsync.when(
        loading: () => const LoadingLibraryView(),
        error: (error, _) => _ErrorBody(
          message: error.toString(),
          onRetry: () => ref.invalidate(importedPhotosProvider),
        ),
        data: (photos) {
          if (photos.isEmpty && !processing.isRunning) {
            return const EmptyLibraryView();
          }

          return _PopulatedHomeBody(
            firstName: _firstNameOf(profile?.displayName),
            photos: photos,
            peopleCount: peopleAsync.value?.totalPeopleCount ?? 0,
            pendingFacesCount: peopleAsync.value?.pendingReviewCount ?? 0,
            processing: processing,
            aiState: aiState,
            onResumeImport: () {
              ref
                  .read(photoProcessingControllerProvider.notifier)
                  .resumeRecoverableBatch();
              context.push(AppRoutes.importProcessing);
            },
          );
        },
      ),
    );
  }

  static String _firstNameOf(String? fullName) {
    if (fullName == null || fullName.trim().isEmpty) return 'friend';
    return fullName.trim().split(RegExp(r'\s+')).first;
  }
}

class _PopulatedHomeBody extends ConsumerWidget {
  const _PopulatedHomeBody({
    required this.firstName,
    required this.photos,
    required this.peopleCount,
    required this.pendingFacesCount,
    required this.processing,
    required this.aiState,
    required this.onResumeImport,
  });

  final String firstName;
  final List<ImportedPhoto> photos;
  final int peopleCount;
  final int pendingFacesCount;
  final PhotoImportProgress processing;
  final ExplicitAiBatchState aiState;
  final VoidCallback onResumeImport;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;
    final favoriteIds = ref.watch(favoritePhotoIdsProvider).value ?? const {};

    final sorted = [...photos]
      ..sort((a, b) => b.importedAt.compareTo(a.importedAt));
    final featured = sorted.isNotEmpty ? sorted.first : null;
    final recent = sorted.take(3).toList();

    final hour = DateTime.now().hour;
    final timeGreeting = hour < 12
        ? 'Good morning'
        : (hour < 17 ? 'Good afternoon' : 'Good evening');

    final photoWord = photos.length == 1 ? 'photo' : 'photos';
    final peopleWord = peopleCount == 1 ? 'person' : 'people';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'YOUR LITTLE MEMORY KEEPER',
                      style: textTheme.labelSmall?.copyWith(
                        color: palette.goldAccent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$timeGreeting, $firstName',
                      style: textTheme.headlineMedium?.copyWith(
                        fontSize: 25,
                        color: palette.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Semantics(
                button: true,
                label: 'Import photos',
                child: InkWell(
                  onTap: () => context.push(AppRoutes.importSource),
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: palette.primaryYellow,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      size: 26,
                      color: AppColors.mainText,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (processing.isRunning) ...[
            PixoraCalloutBanner(
              title:
                  'Importing in Pixora (${processing.processedCount} of ${processing.totalCount})',
              subtitle: processing.statusMessage,
              onTap: () => context.push(AppRoutes.importProcessing),
              child: ProcessingProgressIndicator(progress: processing.fraction),
            ),
            const SizedBox(height: 12),
          ] else if (processing.stage == PhotoProcessingStage.cancelled ||
              processing.stage == PhotoProcessingStage.failed) ...[
            PixoraCalloutBanner(
              title:
                  'Saved import (${processing.processedCount}/${processing.totalCount})',
              subtitle: 'Pick up right where you left off.',
              onTap: onResumeImport,
            ),
            const SizedBox(height: 12),
          ],
          if (aiState.isRunning || aiState.recoverableCount > 0) ...[
            PixoraCalloutBanner(
              title: aiState.isRunning
                  ? 'Organizing faces (${aiState.processedCount}/${aiState.totalSelected})'
                  : 'Paused AI batch (${aiState.recoverableCount} remaining)',
              subtitle: aiState.isRunning
                  ? aiState.statusMessage
                  : 'Tap to resume face detection for interrupted photos.',
              onTap: () => context.push(AppRoutes.aiProcessing),
              child: aiState.isRunning
                  ? ProcessingProgressIndicator(
                      progress: aiState.progressFraction,
                    )
                  : null,
            ),
            const SizedBox(height: 12),
          ],
          PixoraCalloutBanner(
            leadingIcon: Icons.center_focus_weak_rounded,
            title: 'Every face. Every memory.',
            subtitle:
                '${photos.length} $photoWord  ·  $peopleCount $peopleWord  ·  All on device',
            onTap: () => context.push('/gallery'),
          ),
          const SizedBox(height: 12),
          if (pendingFacesCount > 0)
            PixoraCalloutBanner(
              tone: PixoraBannerTone.green,
              leadingIcon: Icons.people_outline_rounded,
              title:
                  '$pendingFacesCount ${pendingFacesCount == 1 ? 'face needs' : 'faces need'} a name',
              subtitle: 'A tiny bit of help. A happier library.',
              onTap: () => context.push('/people/unidentified'),
            )
          else
            PixoraCalloutBanner(
              tone: PixoraBannerTone.green,
              leadingIcon: Icons.verified_user_outlined,
              title: peopleCount > 0
                  ? '$peopleCount named ${peopleCount == 1 ? 'person' : 'people'} organized'
                  : 'Private on-device organization',
              subtitle: peopleCount > 0
                  ? 'All familiar face groups are up to date.'
                  : 'Your photos stay safely on this device.',
              onTap: () => context.go('/people'),
            ),
          if (featured != null) ...[
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'A little trip back',
                    style: textTheme.titleLarge?.copyWith(
                      fontSize: 18,
                      color: palette.textPrimary,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => context.push('/gallery'),
                  child: Text(
                    'View all',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: palette.goldAccent,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            InkWell(
              onTap: () => context.push('/photo/${featured.id}'),
              borderRadius: BorderRadius.circular(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 188,
                    width: double.infinity,
                    child: PixoraPhotoThumbnail(
                      path: featured.thumbnailPath,
                      label: featured.displayName,
                      borderRadius: 20,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    featured.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleLarge?.copyWith(
                      fontSize: 18,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${DateFormatter.formatReadableDate(featured.capturedAt)} · On device',
                    style: textTheme.bodyMedium?.copyWith(
                      fontSize: 13.5,
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (recent.isNotEmpty) ...[
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Recently added',
                    style: textTheme.titleLarge?.copyWith(
                      fontSize: 18,
                      color: palette.textPrimary,
                    ),
                  ),
                ),
                if (photos.length > 3)
                  TextButton(
                    onPressed: () => context.push('/gallery'),
                    child: Text(
                      'See all (${photos.length})',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: palette.goldAccent,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: i < recent.length
                        ? InkWell(
                            onTap: () => context.push(
                              '/viewer',
                              extra: AlbumPhotoViewerArgs(
                                photos: recent,
                                initialIndex: i,
                                source: PhotoViewerSource.recentlyAdded,
                                albumTitle: 'Recently added',
                              ),
                            ),
                            borderRadius: BorderRadius.circular(14),
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  PixoraPhotoThumbnail(
                                    path: recent[i].thumbnailPath,
                                    label: recent[i].displayName,
                                    borderRadius: 14,
                                  ),
                                  if (favoriteIds.contains(recent[i].id))
                                    const Positioned(
                                      top: 6,
                                      right: 6,
                                      child: Icon(
                                        Icons.favorite_rounded,
                                        size: 16,
                                        color: AppColors.primaryYellow,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          )
                        : const AspectRatio(
                            aspectRatio: 1,
                            child: SizedBox.shrink(),
                          ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    return Padding(
      padding: const EdgeInsets.all(AppConstants.spacingLg),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Could not load your local library',
            style: Theme.of(context).textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: palette.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          PixoraActionButton(label: 'Try again', onPressed: onRetry),
        ],
      ),
    );
  }
}
