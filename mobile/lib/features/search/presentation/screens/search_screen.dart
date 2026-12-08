import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/features/gallery/presentation/providers/gallery_providers.dart';
import 'package:pixora/features/people/presentation/providers/people_providers.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/shared/widgets/pixora_bottom_nav_shell.dart';
import 'package:pixora/shared/widgets/pixora_local_image.dart';
import 'package:pixora/shared/widgets/pixora_ui.dart';

/// 24 · Search home screen ("Find a memory").
class SearchScreen extends ConsumerWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;
    final people = ref.watch(peopleControllerProvider).value?.namedPeople ??
        const [];
    final photos = ref.watch(importedPhotosProvider).value ?? const [];
    final sections = groupPhotosByMonth(photos);
    final firstMonth = sections.isNotEmpty ? sections.first.key : 'June 2025';
    final samplePerson =
        people.isNotEmpty ? people.first.firstName : firstMonth;

    return PixoraBottomNavScaffold(
      activeTab: PixoraNavTab.search,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PixoraTopBar(title: 'Find a memory'),
            const SizedBox(height: 6),
            Text(
              'A face, a day, a little adventure.',
              style: textTheme.bodyLarge?.copyWith(color: palette.textSecondary),
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: () => context.push('/search/suggestions'),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                decoration: BoxDecoration(
                  color: palette.cardSurface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: palette.border),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.search_rounded,
                      color: palette.textSecondary,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'People, dates, photo names…',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyLarge?.copyWith(
                          fontSize: 15,
                          color: palette.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Start with someone you love',
              style: textTheme.titleLarge?.copyWith(
                fontSize: 17,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            if (people.isEmpty)
              PixoraSurfaceCard(
                onTap: () => context.go('/people'),
                child: Text(
                  'Named people from your library will appear here as quick filters.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: people.map((person) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 14),
                      child: InkWell(
                        onTap: () => context.push(
                          '/search/results',
                          extra: <String, String?>{
                            'query': person.firstName,
                            'personId': person.id,
                          },
                        ),
                        borderRadius: BorderRadius.circular(16),
                        child: Column(
                          children: [
                            PixoraAvatar(
                              name: person.label,
                              imagePath: person.representativeThumbnailPath,
                              size: 72,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              person.firstName,
                              style: textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: palette.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            const SizedBox(height: 20),
            Text(
              'Explore your moments',
              style: textTheme.titleLarge?.copyWith(
                fontSize: 17,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _FeelingCard(
                    title: sections.isNotEmpty ? sections.first.key : 'Recent',
                    thumbnailPath:
                        photos.isNotEmpty ? photos.first.thumbnailPath : null,
                    onTap: () => context.push(
                      '/search/results',
                      extra: <String, String?>{
                        'query': firstMonth,
                        if (sections.isNotEmpty)
                          'monthYear': sections.first.key,
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _FeelingCard(
                    title: 'All memories',
                    thumbnailPath:
                        photos.length > 1 ? photos[1].thumbnailPath : null,
                    onTap: () => context.push(
                      '/search/results',
                      extra: const <String, String?>{'query': ''},
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            PixoraCalloutBanner(
              title: people.isNotEmpty
                  ? 'Try "$samplePerson in $firstMonth"'
                  : 'Try "$firstMonth"',
              subtitle: 'Combine a person with a date or photo title.',
              onTap: () => context.push('/search/suggestions'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeelingCard extends StatelessWidget {
  const _FeelingCard({
    required this.title,
    required this.thumbnailPath,
    required this.onTap,
  });

  final String title;
  final String? thumbnailPath;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1.08,
            child: PixoraPhotoThumbnail(
              path: thumbnailPath,
              label: title,
              borderRadius: 18,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleMedium?.copyWith(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: palette.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
