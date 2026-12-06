import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/features/gallery/presentation/providers/gallery_providers.dart';
import 'package:pixora/features/people/presentation/providers/people_providers.dart';
import 'package:pixora/shared/widgets/pixora_bottom_nav_shell.dart';
import 'package:pixora/shared/widgets/pixora_local_image.dart';
import 'package:pixora/shared/widgets/pixora_ui.dart';

/// 17 / 38 / 41 · Person album screen with Merge, Split, and Edit name actions.
class PersonAlbumScreen extends ConsumerWidget {
  const PersonAlbumScreen({
    super.key,
    required this.personId,
    this.updatedStatus,
  });

  final String personId;
  final String? updatedStatus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;
    final library = ref.watch(peopleControllerProvider).value;
    final person = library?.findById(personId);

    if (person == null) {
      return PixoraBottomNavScaffold(
        activeTab: PixoraNavTab.people,
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const PixoraTopBar(title: 'Person album'),
              const Spacer(),
              Text(
                'This person group is no longer in your library.',
                style: textTheme.bodyLarge?.copyWith(
                  color: palette.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const Spacer(),
            ],
          ),
        ),
      );
    }

    final subtitleLine = switch (updatedStatus) {
      'merged' => 'Memories merged cleanly together.',
      'renamed' => 'A new name for familiar memories.',
      _ => 'A familiar face, organized on your device.',
    };
    final sections = groupPhotosByMonth(person.photos);

    return PixoraBottomNavScaffold(
      activeTab: PixoraNavTab.people,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PixoraTopBar(title: person.firstName),
            const SizedBox(height: 6),
            Text(
              '${person.photoCount} ${person.photoCount == 1 ? 'photo' : 'photos'}  ·  ${person.dateRangeLabel}',
              style: textTheme.bodyLarge?.copyWith(
                fontSize: 15,
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                PixoraAvatar(
                  name: person.label,
                  imagePath: person.representativeThumbnailPath,
                  size: 88,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        person.label,
                        style: textTheme.headlineMedium?.copyWith(
                          fontSize: 25,
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        subtitleLine,
                        style: textTheme.bodyMedium?.copyWith(
                          fontSize: 14,
                          color: palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _AlbumActionPill(
                    label: 'Merge',
                    onTap: () =>
                        context.push('/people/merge?preselect=${person.id}'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _AlbumActionPill(
                    label: 'Split',
                    onTap: () => context.push('/people/split/${person.id}'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _AlbumActionPill(
                    label: 'Edit name',
                    onTap: () => context.push('/people/name/${person.id}'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (sections.isEmpty)
              const PixoraCalloutBanner(
                title: 'No photos in this album yet',
                subtitle:
                    'Photos confirmed or tagged with this person will appear here.',
              )
            else
              for (var i = 0; i < sections.length; i++) ...[
                if (i > 0) const SizedBox(height: 16),
                Text(
                  sections[i].key,
                  style: textTheme.titleLarge?.copyWith(
                    fontSize: 18,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: sections[i].value.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemBuilder: (context, idx) {
                    final photo = sections[i].value[idx];
                    return InkWell(
                      onTap: () => context.push('/photo/${photo.id}'),
                      borderRadius: BorderRadius.circular(14),
                      child: PixoraPhotoThumbnail(
                        path: photo.thumbnailPath,
                        label: photo.displayName,
                        borderRadius: 14,
                      ),
                    );
                  },
                ),
              ],
          ],
        ),
      ),
    );
  }
}

class _AlbumActionPill extends StatelessWidget {
  const _AlbumActionPill({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            color: palette.paleYellowSurface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: palette.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
