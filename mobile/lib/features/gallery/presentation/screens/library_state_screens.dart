import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/features/gallery/presentation/providers/gallery_providers.dart';
import 'package:pixora/features/onboarding/presentation/widgets/photo_stack_illustration.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/shared/widgets/pixora_ui.dart';

/// 33 · Empty library view (used inside Photos Home / Gallery when 0 photos).
class EmptyLibraryView extends ConsumerWidget {
  const EmptyLibraryView({
    super.key,
    this.showBack = false,
    this.greetingTitle = 'Your photos',
  });

  final bool showBack;
  final String greetingTitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: Column(
        children: [
          PixoraTopBar(
            title: greetingTitle,
            showBack: showBack,
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Every great library starts with one photo.',
              style: textTheme.bodyLarge?.copyWith(
                color: palette.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 24),
          const PhotoStackIllustration(size: 196),
          const SizedBox(height: 20),
          Text(
            'Good memories\nstart here',
            textAlign: TextAlign.center,
            style: textTheme.headlineMedium?.copyWith(
              fontSize: 30,
              height: 1.22,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Add your first photos. Pixora will take care of the organizing.',
            textAlign: TextAlign.center,
            style: textTheme.bodyLarge?.copyWith(
              fontSize: 15.5,
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: 28),
          PixoraActionButton(
            label: 'Add my first photos',
            onPressed: () => context.push('/import/source'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () async {
              ref.invalidate(importedPhotosProvider);
              final refreshed = await ref.read(importedPhotosProvider.future);
              if (!context.mounted) return;
              if (refreshed.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'No local photos found yet — tap "Add my first photos" to import.',
                    ),
                  ),
                );
              }
            },
            child: Text(
              'Already imported? Refresh library',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: palette.goldAccent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 34 · Loading library view matching Figma's warm cream skeleton placeholders.
class LoadingLibraryView extends StatelessWidget {
  const LoadingLibraryView({
    super.key,
    this.showBack = false,
  });

  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PixoraTopBar(
            title: 'Your photos',
            showBack: showBack,
          ),
          const SizedBox(height: 8),
          Text(
            'Opening your happy place…',
            style: textTheme.bodyLarge?.copyWith(color: palette.textSecondary),
          ),
          const SizedBox(height: 20),
          Container(
            height: 90,
            width: double.infinity,
            decoration: BoxDecoration(
              color: palette.skeletonBase,
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            height: 20,
            width: 180,
            decoration: BoxDecoration(
              color: palette.skeletonHighlight,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 9,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemBuilder: (context, index) {
              final isMidRow = index >= 3 && index < 6;
              return Container(
                decoration: BoxDecoration(
                  color: isMidRow
                      ? palette.skeletonHighlight
                      : palette.skeletonBase,
                  borderRadius: BorderRadius.circular(14),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              'Just a moment. Your library stays right here.',
              style: textTheme.bodyMedium?.copyWith(
                fontSize: 13,
                color: palette.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 35 · Import error recovery screen.
class ImportErrorScreen extends ConsumerStatefulWidget {
  const ImportErrorScreen({
    super.key,
    this.failedCount,
    this.importedCount,
  });

  final int? failedCount;
  final int? importedCount;

  @override
  ConsumerState<ImportErrorScreen> createState() => _ImportErrorScreenState();
}

class _ImportErrorScreenState extends ConsumerState<ImportErrorScreen> {
  bool _retrying = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;
    final stats = ref.watch(localStorageStatsProvider).value;

    final failed = widget.failedCount ?? stats?.failedCount ?? 0;
    final imported = widget.importedCount ?? stats?.photoCount ?? 0;
    final total = imported + failed;

    final subtitle = total > 0 && failed > 0
        ? '$imported of $total photos imported. We couldn\'t read $failed '
            '${failed == 1 ? 'file' : 'files'}, but your originals are safe.'
        : 'Some selected files could not be read right now, but your originals remain safe on this device.';

    return PixoraSubpageScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
        child: Column(
          children: [
            const PixoraTopBar(title: 'A small bump'),
            const SizedBox(height: 24),
            Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                color: palette.paleYellowSurface,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(
                Icons.warning_amber_rounded,
                size: 56,
                color: palette.goldAccent,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'A few photos\ndidn\'t make it',
              textAlign: TextAlign.center,
              style: textTheme.headlineMedium?.copyWith(
                fontSize: 28,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: textTheme.bodyLarge?.copyWith(color: palette.textSecondary),
            ),
            const SizedBox(height: 24),
            const PixoraCalloutBanner(
              title: 'Let\'s try that again',
              subtitle:
                  'Check that the files are available on this device. HEIC, JPG and PNG are supported.',
            ),
          ],
        ),
      ),
      bottomActions: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PixoraActionButton(
            label: _retrying
                ? 'Retrying…'
                : (failed > 0
                    ? 'Retry $failed ${failed == 1 ? 'photo' : 'photos'}'
                    : 'Retry import'),
            onPressed: _retrying
                ? null
                : () async {
                    setState(() => _retrying = true);
                    final recovered = await ref
                        .read(photoImportRepositoryProvider)
                        .retryFailedThumbnails();
                    ref.invalidate(importedPhotosProvider);
                    ref.invalidate(localStorageStatsProvider);
                    if (!context.mounted) return;
                    setState(() => _retrying = false);
                    if (recovered > 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Recovered $recovered ${recovered == 1 ? 'photo' : 'photos'}.',
                          ),
                        ),
                      );
                      context.go('/home');
                    } else {
                      context.push('/import/source');
                    }
                  },
          ),
          const SizedBox(height: 12),
          PixoraActionButton(
            label: imported > 0
                ? 'Continue with $imported ${imported == 1 ? 'photo' : 'photos'}'
                : 'Continue to Photos',
            secondary: true,
            onPressed: () => context.go('/home'),
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: () => context.push('/error/permission'),
            child: Text(
              'Having access trouble?',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: palette.goldAccent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 36 · Permission denied recovery screen.
class PermissionDeniedScreen extends ConsumerWidget {
  const PermissionDeniedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;

    return PixoraSubpageScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
        child: Column(
          children: [
            const PixoraTopBar(title: 'Let your memories in'),
            const SizedBox(height: 24),
            Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                color: palette.paleYellowSurface,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(
                Icons.lock_outline_rounded,
                size: 54,
                color: palette.goldAccent,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Photo access\nis turned off',
              textAlign: TextAlign.center,
              style: textTheme.headlineMedium?.copyWith(
                fontSize: 28,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Pixora needs permission to show and organize your photos. Nothing is uploaded.',
              textAlign: TextAlign.center,
              style: textTheme.bodyLarge?.copyWith(color: palette.textSecondary),
            ),
            const SizedBox(height: 24),
            const PixoraCalloutBanner(
              title: 'Here\'s how to fix it',
              subtitle: kIsWeb
                  ? '1. Click Allow if your browser asks for file access\n'
                      '2. Use "Files & folders" in Import to pick photos directly\n'
                      '3. Your photos stay private inside this browser session'
                  : '1. Open your device Settings\n'
                      '2. Choose Pixora → Photos\n'
                      '3. Allow selected photos or full access',
            ),
          ],
        ),
      ),
      bottomActions: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PixoraActionButton(
            label: kIsWeb ? 'Choose photos from files' : 'Review photo access',
            onPressed: () async {
              if (kIsWeb) {
                context.push('/import/source');
                return;
              }
              await ref
                  .read(photoPermissionControllerProvider.notifier)
                  .openSettings();
            },
          ),
          const SizedBox(height: 12),
          PixoraActionButton(
            label: 'Not now',
            secondary: true,
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/home');
              }
            },
          ),
        ],
      ),
    );
  }
}
