import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/features/people/domain/entities/person_cluster.dart';
import 'package:pixora/features/people/presentation/providers/people_providers.dart';
import 'package:pixora/shared/widgets/pixora_ui.dart';

/// 21 · Merge people screen ("Better together").
class MergePeopleScreen extends ConsumerStatefulWidget {
  const MergePeopleScreen({
    super.key,
    this.preselectedPersonId,
  });

  final String? preselectedPersonId;

  @override
  ConsumerState<MergePeopleScreen> createState() => _MergePeopleScreenState();
}

class _MergePeopleScreenState extends ConsumerState<MergePeopleScreen> {
  final Set<String> _selectedIds = <String>{};
  bool _initialized = false;
  bool _merging = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;
    final library = ref.watch(peopleControllerProvider).value;
    final allGroups = <PersonCluster>[
      ...(library?.namedPeople ?? const []),
      ...(library?.unidentifiedClusters ?? const [])
          .where((u) => !(library?.namedPeople.any((n) => n.id == u.id) ?? false)),
    ];

    if (!_initialized && allGroups.isNotEmpty) {
      if (widget.preselectedPersonId != null &&
          allGroups.any((g) => g.id == widget.preselectedPersonId)) {
        _selectedIds.add(widget.preselectedPersonId!);
      }
      _initialized = true;
    }

    final selectedGroups =
        allGroups.where((g) => _selectedIds.contains(g.id)).toList();
    final target = selectedGroups.firstWhere(
      (g) => g.isNamed,
      orElse: () => selectedGroups.isNotEmpty
          ? selectedGroups.first
          : const PersonCluster(
              id: '',
              displayName: null,
              isHidden: false,
              photos: [],
            ),
    );
    final totalSelectedPhotos =
        selectedGroups.fold<int>(0, (sum, g) => sum + g.photoCount);

    return PixoraSubpageScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PixoraTopBar(title: 'Better together'),
            const SizedBox(height: 6),
            Text(
              'Select the groups that belong to the same person.',
              style: textTheme.bodyLarge?.copyWith(color: palette.textSecondary),
            ),
            const SizedBox(height: 16),
            if (allGroups.length < 2)
              const PixoraCalloutBanner(
                title: 'Need at least two groups to merge',
                subtitle:
                    'Once Pixora has two or more face groups on this device, you can combine them here.',
              )
            else ...[
              for (final group in allGroups)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: PixoraSurfaceCard(
                    borderColor: _selectedIds.contains(group.id)
                        ? palette.primaryYellow
                        : null,
                    onTap: () {
                      setState(() {
                        if (!_selectedIds.add(group.id)) {
                          _selectedIds.remove(group.id);
                        }
                      });
                    },
                    child: Row(
                      children: [
                        PixoraAvatar(
                          name: group.label,
                          imagePath: group.representativeThumbnailPath,
                          size: 52,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                group.isNamed
                                    ? group.firstName
                                    : '${target.id.isNotEmpty && target.id != group.id ? target.firstName : 'Group'} · unnamed',
                                style: textTheme.titleMedium?.copyWith(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: palette.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${group.photoCount} ${group.photoCount == 1 ? 'photo' : 'photos'}',
                                style: textTheme.bodySmall?.copyWith(
                                  color: palette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_selectedIds.contains(group.id))
                          Icon(
                            Icons.check_rounded,
                            color: palette.goldAccent,
                            size: 24,
                          ),
                      ],
                    ),
                  ),
                ),
              if (selectedGroups.length >= 2) ...[
                PixoraCalloutBanner(
                  title: 'One person. All their memories.',
                  subtitle:
                      'These ${selectedGroups.length} groups will become ${target.firstName} with $totalSelectedPhotos photos. Your original photos won\'t change.',
                  child: Row(
                    children: [
                      PixoraAvatar(
                        name: target.label,
                        imagePath: target.representativeThumbnailPath,
                        size: 46,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '+  →  ${target.firstName}',
                        style: textTheme.titleLarge?.copyWith(
                          fontSize: 19,
                          color: palette.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              const PixoraCalloutBanner(
                tone: PixoraBannerTone.green,
                title: 'You\'re in control',
                subtitle: 'You can split a group again whenever you need.',
              ),
            ],
          ],
        ),
      ),
      bottomActions: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PixoraActionButton(
            label: _merging
                ? 'Merging…'
                : 'Merge ${selectedGroups.length} groups',
            onPressed: (_merging || selectedGroups.length < 2)
                ? null
                : () async {
                    setState(() => _merging = true);
                    final sources = selectedGroups
                        .where((g) => g.id != target.id)
                        .map((g) => g.id)
                        .toList();
                    await ref
                        .read(peopleControllerProvider.notifier)
                        .mergePeople(
                          targetPersonId: target.id,
                          sourcePersonIds: sources,
                        );
                    if (!context.mounted) return;
                    context.go('/people/album/${target.id}?updated=merged');
                  },
          ),
          const SizedBox(height: 12),
          PixoraActionButton(
            label: 'Cancel',
            secondary: true,
            onPressed: () => context.pop(),
          ),
        ],
      ),
    );
  }
}
