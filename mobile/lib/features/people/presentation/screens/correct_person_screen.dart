import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/features/people/domain/entities/person_cluster.dart';
import 'package:pixora/features/people/presentation/providers/people_providers.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/shared/widgets/pixora_ui.dart';

/// 23 · Correct person assignment screen ("Let's get this right").
class CorrectPersonScreen extends ConsumerStatefulWidget {
  const CorrectPersonScreen({
    super.key,
    this.photoId,
    this.personId,
  });

  final String? photoId;
  final String? personId;

  @override
  ConsumerState<CorrectPersonScreen> createState() =>
      _CorrectPersonScreenState();
}

class _CorrectPersonScreenState extends ConsumerState<CorrectPersonScreen> {
  String? _selectedPersonId;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;
    final library = ref.watch(peopleControllerProvider).value;
    final photos = ref.watch(importedPhotosProvider).value ?? const [];

    final currentPerson =
        widget.personId != null ? library?.findById(widget.personId!) : null;
    ImportedPhoto? targetPhoto;
    if (widget.photoId != null) {
      for (final p in photos) {
        if (p.id == widget.photoId) {
          targetPhoto = p;
          break;
        }
      }
    }
    targetPhoto ??= (currentPerson != null && currentPerson.photos.isNotEmpty)
        ? currentPerson.photos.first
        : null;

    final named = library?.namedPeople ?? const <PersonCluster>[];
    final selectedCluster = _selectedPersonId != null
        ? library?.findById(_selectedPersonId!)
        : null;

    final currentLabel = currentPerson?.isNamed == true
        ? currentPerson!.label
        : 'Unnamed';

    return PixoraSubpageScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PixoraTopBar(title: 'Let\'s get this right'),
            const SizedBox(height: 6),
            Text(
              'Who should this face belong to?',
              style: textTheme.bodyLarge?.copyWith(color: palette.textSecondary),
            ),
            const SizedBox(height: 16),
            PixoraCalloutBanner(
              title: 'Currently: $currentLabel',
              subtitle: currentPerson != null
                  ? 'Update all ${currentPerson.photoCount} ${currentPerson.photoCount == 1 ? 'photo' : 'photos'} in this group.'
                  : 'Choose or create a person for this photo.',
              child: Row(
                children: [
                  PixoraAvatar(
                    name: currentLabel,
                    imagePath: currentPerson?.representativeThumbnailPath ??
                        targetPhoto?.thumbnailPath,
                    size: 52,
                    borderRadius: 16,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            for (final person in named)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: PixoraSurfaceCard(
                  borderColor: _selectedPersonId == person.id
                      ? palette.primaryYellow
                      : null,
                  onTap: () => setState(() => _selectedPersonId = person.id),
                  child: Row(
                    children: [
                      PixoraAvatar(
                        name: person.label,
                        imagePath: person.representativeThumbnailPath,
                        size: 52,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              person.firstName,
                              style: textTheme.titleMedium?.copyWith(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: palette.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${person.photoCount} ${person.photoCount == 1 ? 'photo' : 'photos'}',
                              style: textTheme.bodySmall?.copyWith(
                                color: palette.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        _selectedPersonId == person.id
                            ? Icons.check_rounded
                            : Icons.chevron_right_rounded,
                        color: palette.goldAccent,
                      ),
                    ],
                  ),
                ),
              ),
            PixoraSurfaceCard(
              onTap: targetPhoto == null
                  ? null
                  : () => _showCreatePersonDialog(targetPhoto!.id),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '+ Create a new person',
                          style: textTheme.titleMedium?.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Give this face a new name.',
                          style: textTheme.bodySmall?.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.person_add_alt_1_outlined,
                    color: palette.goldAccent,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomActions: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PixoraActionButton(
            label: _saving
                ? 'Saving…'
                : (selectedCluster != null
                    ? 'Save as ${selectedCluster.firstName}'
                    : 'Choose a person above'),
            onPressed: (_saving || _selectedPersonId == null)
                ? null
                : () async {
                    setState(() => _saving = true);
                    final notifier =
                        ref.read(peopleControllerProvider.notifier);
                    if (currentPerson != null) {
                      await notifier.mergePeople(
                        targetPersonId: _selectedPersonId!,
                        sourcePersonIds: [currentPerson.id],
                      );
                    } else if (targetPhoto != null) {
                      await notifier.assignPersonToPhoto(
                        photoId: targetPhoto.id,
                        targetPersonId: _selectedPersonId,
                      );
                    }
                    if (!context.mounted) return;
                    context.go('/people/album/${_selectedPersonId!}');
                  },
          ),
          const SizedBox(height: 12),
          PixoraActionButton(
            label: 'This isn\'t a face',
            secondary: true,
            onPressed: () async {
              await ref.read(peopleControllerProvider.notifier).dismissFaceGroup(
                    personId: widget.personId,
                    photoId: widget.photoId,
                  );
              if (!context.mounted) return;
              context.pop();
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showCreatePersonDialog(String photoId) async {
    final textController = TextEditingController();
    final createdName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('New person name'),
        content: TextField(
          controller: textController,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Enter name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = textController.text.trim();
              if (value.isNotEmpty) {
                Navigator.of(dialogContext).pop(value);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    textController.dispose();

    if (createdName == null || createdName.isEmpty || !mounted) return;
    final newId =
        await ref.read(peopleControllerProvider.notifier).assignPersonToPhoto(
              photoId: photoId,
              newPersonName: createdName,
              currentPersonId: widget.personId,
            );
    if (!mounted) return;
    if (newId.isNotEmpty) {
      context.go('/people/album/$newId?updated=renamed');
    }
  }
}
