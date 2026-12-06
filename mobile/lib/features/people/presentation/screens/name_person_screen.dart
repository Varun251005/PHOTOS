import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/features/people/presentation/providers/people_providers.dart';
import 'package:pixora/shared/widgets/pixora_local_image.dart';
import 'package:pixora/shared/widgets/pixora_ui.dart';

/// 37 · Name or rename a person group ("Every face has a story.").
class NamePersonScreen extends ConsumerStatefulWidget {
  const NamePersonScreen({
    super.key,
    required this.personId,
  });

  final String personId;

  @override
  ConsumerState<NamePersonScreen> createState() => _NamePersonScreenState();
}

class _NamePersonScreenState extends ConsumerState<NamePersonScreen> {
  final TextEditingController _controller = TextEditingController();
  bool _initialized = false;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;
    final library = ref.watch(peopleControllerProvider).value;
    final person = library?.findById(widget.personId);

    if (!_initialized && person != null && person.isNamed) {
      _controller.text = person.label;
      _initialized = true;
    }

    final typed = _controller.text.trim();
    final buttonLabel =
        typed.isNotEmpty ? 'Save as $typed' : 'Save person name';
    final count = person?.photoCount ?? 0;

    return PixoraSubpageScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PixoraTopBar(
              title: 'ADD A NAME',
              fontSize: 13,
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 196,
              width: double.infinity,
              child: PixoraPhotoThumbnail(
                path: person?.representativeThumbnailPath,
                label: typed.isNotEmpty ? typed : (person?.label ?? 'Face'),
                borderRadius: 24,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Every face has a story.',
              style: textTheme.headlineMedium?.copyWith(
                fontSize: 25,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'What should we call this person? A name helps you find their memories.',
              style: textTheme.bodyLarge?.copyWith(
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Person\'s name',
              style: textTheme.titleMedium?.copyWith(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _controller,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Enter a name',
                filled: true,
                fillColor: palette.cardSurface,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(color: palette.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(color: palette.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(
                    color: palette.primaryYellow,
                    width: 2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            PixoraCalloutBanner(
              title: '$count ${count == 1 ? 'photo' : 'photos'}, one familiar face',
              subtitle: 'This name is stored only on your device.',
            ),
          ],
        ),
      ),
      bottomActions: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PixoraActionButton(
            label: _saving ? 'Saving…' : buttonLabel,
            onPressed: (_saving || typed.isEmpty)
                ? null
                : () async {
                    setState(() => _saving = true);
                    await ref
                        .read(peopleControllerProvider.notifier)
                        .renamePerson(
                          personId: widget.personId,
                          newName: typed,
                        );
                    if (!context.mounted) return;
                    context.go('/people/album/${widget.personId}?updated=renamed');
                  },
          ),
          const SizedBox(height: 12),
          PixoraActionButton(
            label: 'Skip for now',
            secondary: true,
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/people');
              }
            },
          ),
        ],
      ),
    );
  }
}
