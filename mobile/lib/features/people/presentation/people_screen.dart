import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/features/face_recognition/presentation/providers/ai_processing_providers.dart';
import 'package:pixora/features/onboarding/presentation/widgets/people_avatar_group.dart';
import 'package:pixora/features/people/presentation/providers/people_providers.dart';
import 'package:pixora/routing/app_router.dart';
import 'package:pixora/shared/widgets/pixora_bottom_nav_shell.dart';
import 'package:pixora/shared/widgets/pixora_local_image.dart';
import 'package:pixora/shared/widgets/pixora_ui.dart';

/// 16 · People overview screen showing named people cards & review banner.
class PeopleScreen extends ConsumerWidget {
  const PeopleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;
    final peopleAsync = ref.watch(peopleControllerProvider);
    final aiState = ref.watch(explicitAiProcessingControllerProvider);

    return PixoraBottomNavScaffold(
      activeTab: PixoraNavTab.people,
      body: peopleAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Padding(
          padding: const EdgeInsets.all(24),
          child: Center(child: Text('Could not load people: $err')),
        ),
        data: (library) {
          final named = library.namedPeople;
          final pending = library.pendingReviewCount;

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PixoraTopBar(
                  title: 'Your people',
                  onBack: () => context.go(AppRoutes.home),
                ),
                const SizedBox(height: 6),
                Text(
                  'The faces that make your story.',
                  style: textTheme.bodyLarge?.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                if (aiState.isRunning || aiState.recoverableCount > 0) ...[
                  PixoraCalloutBanner(
                    tone: PixoraBannerTone.yellow,
                    leadingIcon: aiState.isRunning
                        ? Icons.autorenew_rounded
                        : Icons.restore_rounded,
                    title: aiState.isRunning
                        ? 'Organizing selected photos (${aiState.processedCount}/${aiState.totalSelected})'
                        : '${aiState.recoverableCount} interrupted AI ${aiState.recoverableCount == 1 ? 'photo' : 'photos'}',
                    subtitle: aiState.isRunning
                        ? aiState.statusMessage
                        : 'Tap to resume unfinished face detection on device.',
                    onTap: () => context.push(AppRoutes.aiProcessing),
                  ),
                  const SizedBox(height: 14),
                ],
                if (pending > 0) ...[
                  () {
                    final suggested = library.suggestedFacesCount;
                    final unidentified = library.unidentifiedOnlyFacesCount;
                    final subtitle = (suggested > 0 && unidentified > 0)
                        ? '$suggested suggested match${suggested == 1 ? '' : 'es'} · $unidentified unidentified face${unidentified == 1 ? '' : 's'}'
                        : (suggested > 0)
                            ? '$suggested suggested match${suggested == 1 ? '' : 'es'} ready to confirm.'
                            : 'Add a name to bring their memories together.';
                    return PixoraCalloutBanner(
                      tone: PixoraBannerTone.green,
                      title:
                          '$pending ${pending == 1 ? 'face is' : 'faces are'} waiting to meet you',
                      subtitle: subtitle,
                      onTap: () => context.push('/people/unidentified'),
                    );
                  }(),
                  const SizedBox(height: 18),
                ],
                if (named.isEmpty && pending == 0) ...[
                  const SizedBox(height: 12),
                  const Center(child: PeopleAvatarGroup(avatarSize: 72)),
                  const SizedBox(height: 20),
                  PixoraCalloutBanner(
                    tone: PixoraBannerTone.green,
                    title: 'On-device face organizer ready',
                    subtitle:
                        'Face detection and clustering run privately on your device. People you confirm or tag will appear here.',
                  ),
                  const SizedBox(height: 20),
                  PixoraActionButton(
                    label: 'Explore my photos',
                    onPressed: () => context.go(AppRoutes.home),
                  ),
                  const SizedBox(height: 12),
                  PixoraActionButton(
                    label: 'Organize faces in selected photos',
                    secondary: true,
                    onPressed: () => context.push(AppRoutes.aiProcessing),
                  ),
                  const SizedBox(height: 12),
                  PixoraActionButton(
                    label: 'Add more photos',
                    secondary: true,
                    onPressed: () => context.push(AppRoutes.importSource),
                  ),
                ] else ...[
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: named.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.78,
                    ),
                    itemBuilder: (context, index) {
                      final person = named[index];
                      return PixoraSurfaceCard(
                        padding: const EdgeInsets.all(10),
                        onTap: () =>
                            context.push('/people/album/${person.id}'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: SizedBox(
                                width: double.infinity,
                                child: PixoraPhotoThumbnail(
                                  path: person.representativeThumbnailPath,
                                  label: person.firstName,
                                  borderRadius: 16,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              person.firstName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleMedium?.copyWith(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: palette.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${person.photoCount} ${person.photoCount == 1 ? 'photo' : 'photos'}',
                              style: textTheme.bodySmall?.copyWith(
                                fontSize: 13,
                                color: palette.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  if (named.length >= 2) ...[
                    const SizedBox(height: 14),
                    Center(
                      child: TextButton(
                        onPressed: () => context.push('/people/merge'),
                        child: Text(
                          'Organize people  ·  Merge or split groups',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: palette.goldAccent,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  PixoraActionButton(
                    label: 'Organize faces in selected photos',
                    secondary: true,
                    onPressed: () => context.push(AppRoutes.aiProcessing),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
