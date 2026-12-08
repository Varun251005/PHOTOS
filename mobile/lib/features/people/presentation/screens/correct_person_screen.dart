import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/features/people/domain/entities/person_cluster.dart';
import 'package:pixora/features/people/presentation/providers/people_providers.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/shared/widgets/pixora_photo_media.dart';
import 'package:pixora/shared/widgets/pixora_ui.dart';

/// 23 · Correct person assignment screen ("Let's get this right").
class CorrectPersonScreen extends ConsumerStatefulWidget {
  const CorrectPersonScreen({
    super.key,
    this.photoId,
    this.personId,
    this.faceId,
    this.suggestedPersonId,
  });

  final String? photoId;
  final String? personId;
  final String? faceId;
  final String? suggestedPersonId;

  @override
  ConsumerState<CorrectPersonScreen> createState() =>
      _CorrectPersonScreenState();
}

class _CorrectPersonScreenState extends ConsumerState<CorrectPersonScreen> {
  String? _selectedPersonId;
  String? _selectedFaceId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selectedPersonId = widget.suggestedPersonId;
    _selectedFaceId = widget.faceId;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;
    final library = ref.watch(peopleControllerProvider).value;
    final photos = ref.watch(importedPhotosProvider).value ?? const [];

    final currentPerson =
        widget.personId != null ? library?.findById(widget.personId!) : null;
    final suggestedPerson = widget.suggestedPersonId != null
        ? library?.findById(widget.suggestedPersonId!)
        : null;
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

    final photoFaces = (targetPhoto != null && widget.personId == null)
        ? (ref.watch(photoDetectedFacesProvider(targetPhoto.id)).value ??
            const <PhotoFaceTag>[])
        : const <PhotoFaceTag>[];
    final effectiveFaceId = widget.faceId ??
        (_selectedFaceId != null &&
                photoFaces.any((f) => f.faceId == _selectedFaceId)
            ? _selectedFaceId
            : (photoFaces.isNotEmpty
                ? (photoFaces.firstWhere(
                      (f) => !f.isConfirmed,
                      orElse: () => photoFaces.first,
                    )).faceId
                : null));

    final named = library?.namedPeople ?? const <PersonCluster>[];
    final selectedCluster = _selectedPersonId != null
        ? library?.findById(_selectedPersonId!)
        : null;

    final currentLabel = currentPerson?.isNamed == true
        ? currentPerson!.label
        : (suggestedPerson?.isNamed == true
            ? 'Suggested: ${suggestedPerson!.label} (unconfirmed)'
            : 'Unnamed');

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
            if (widget.faceId == null && photoFaces.length > 1) ...[
              Text(
                'Choose face in this photo',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final face in photoFaces) ...[
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: InkWell(
                          onTap: () => setState(() {
                            _selectedFaceId = face.faceId;
                            if (face.personId != null) {
                              _selectedPersonId = face.personId;
                            }
                          }),
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            width: 96,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: palette.cardSurface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: effectiveFaceId == face.faceId
                                    ? palette.primaryYellow
                                    : palette.border,
                                width: effectiveFaceId == face.faceId ? 2.5 : 1,
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 52,
                                  height: 52,
                                  child: PixoraFaceCropThumbnail(
                                    thumbnailPath: face.thumbnailPath,
                                    originalPath: face.originalPath,
                                    label: face.personName ??
                                        'Face ${face.faceIndex + 1}',
                                    photoWidth: face.photoWidth,
                                    photoHeight: face.photoHeight,
                                    bboxLeft: face.bboxLeft,
                                    bboxTop: face.bboxTop,
                                    bboxRight: face.bboxRight,
                                    bboxBottom: face.bboxBottom,
                                    borderRadius: 12,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  face.personName ??
                                      'Face #${face.faceIndex + 1}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: palette.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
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
                  : () => _showCreatePersonDialog(
                        targetPhoto!.id,
                        effectiveFaceId,
                      ),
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
                    if (effectiveFaceId != null) {
                      await notifier.confirmFaceAssignment(
                        faceId: effectiveFaceId,
                        targetPersonId: _selectedPersonId,
                      );
                    } else if (currentPerson != null) {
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
                    faceId: effectiveFaceId,
                  );
              if (!context.mounted) return;
              context.pop();
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showCreatePersonDialog(
    String photoId,
    String? effectiveFaceId,
  ) async {
    final createdName = await showDialog<String>(
      context: context,
      builder: (_) => const _CreatePersonDialog(),
    );

    if (createdName == null || createdName.isEmpty || !mounted) return;
    final notifier = ref.read(peopleControllerProvider.notifier);
    final newId = effectiveFaceId != null
        ? await notifier.confirmFaceAssignment(
            faceId: effectiveFaceId,
            newPersonName: createdName,
          )
        : await notifier.assignPersonToPhoto(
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

class _CreatePersonDialog extends StatefulWidget {
  const _CreatePersonDialog();

  @override
  State<_CreatePersonDialog> createState() => _CreatePersonDialogState();
}

class _CreatePersonDialogState extends State<_CreatePersonDialog> {
  final TextEditingController _textController = TextEditingController();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New person name'),
      content: TextField(
        controller: _textController,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(hintText: 'Enter name'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final value = _textController.text.trim();
            if (value.isNotEmpty) {
              Navigator.of(context).pop(value);
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
