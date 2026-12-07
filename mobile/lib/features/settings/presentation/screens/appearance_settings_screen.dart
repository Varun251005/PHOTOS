import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/features/settings/domain/entities/app_settings.dart';
import 'package:pixora/features/settings/presentation/providers/settings_providers.dart';
import 'package:pixora/shared/widgets/pixora_ui.dart';

/// 30 · Appearance screen ("A look you'll love") with Light/Dark/System theme.
class AppearanceSettingsScreen extends ConsumerStatefulWidget {
  const AppearanceSettingsScreen({super.key});

  @override
  ConsumerState<AppearanceSettingsScreen> createState() =>
      _AppearanceSettingsScreenState();
}

class _AppearanceSettingsScreenState
    extends ConsumerState<AppearanceSettingsScreen> {
  ThemeMode? _draftMode;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;
    final savedMode =
        (ref.watch(settingsControllerProvider).value ?? const AppSettings())
            .themeMode;
    final selected = _draftMode ?? savedMode;

    return PixoraSubpageScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PixoraTopBar(title: 'A look you\'ll love'),
            const SizedBox(height: 6),
            Text(
              'A little sunshine, your way.',
              style: textTheme.bodyLarge?.copyWith(color: palette.textSecondary),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _ThemePreviewCard(
                    label: 'Light',
                    background: AppColors.paleYellow,
                    headerBar: AppColors.primaryYellow,
                    surfaceCard: AppColors.white,
                    accentTile: const Color(0xFFFFE36E),
                    labelColor: AppColors.mainText,
                    selected: selected == ThemeMode.light,
                    onTap: () => setState(() => _draftMode = ThemeMode.light),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ThemePreviewCard(
                    label: 'Dark',
                    background: AppColors.darkSurface,
                    headerBar: AppColors.darkPrimaryYellow,
                    surfaceCard: AppColors.darkElevated,
                    accentTile: const Color(0xFF49473C),
                    labelColor: AppColors.darkTextPrimary,
                    selected: selected == ThemeMode.dark,
                    onTap: () => setState(() => _draftMode = ThemeMode.dark),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _ThemeOptionRow(
              title: 'Light',
              subtitle: 'Warm, bright and cheerful',
              selected: selected == ThemeMode.light,
              onTap: () => setState(() => _draftMode = ThemeMode.light),
            ),
            const SizedBox(height: 10),
            _ThemeOptionRow(
              title: 'Dark',
              subtitle: 'Easy on the eyes after sunset',
              selected: selected == ThemeMode.dark,
              onTap: () => setState(() => _draftMode = ThemeMode.dark),
            ),
            const SizedBox(height: 10),
            _ThemeOptionRow(
              title: 'Use device setting',
              subtitle: 'Match your system appearance',
              selected: selected == ThemeMode.system,
              onTap: () => setState(() => _draftMode = ThemeMode.system),
            ),
            const SizedBox(height: 14),
            const PixoraCalloutBanner(
              title: 'A familiar feeling',
              subtitle:
                  'Your people and memories stay the same in every theme.',
            ),
          ],
        ),
      ),
      bottomActions: PixoraActionButton(
        label: 'Save appearance',
        onPressed: () async {
          await ref
              .read(settingsControllerProvider.notifier)
              .setThemeMode(selected);
          if (!context.mounted) return;
          context.pop();
        },
      ),
    );
  }
}

class _ThemePreviewCard extends StatelessWidget {
  const _ThemePreviewCard({
    required this.label,
    required this.background,
    required this.headerBar,
    required this.surfaceCard,
    required this.accentTile,
    required this.labelColor,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color background;
  final Color headerBar;
  final Color surfaceCard;
  final Color accentTile;
  final Color labelColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 210,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(20),
          border: selected
              ? Border.all(color: AppColors.primaryYellow, width: 2.2)
              : null,
        ),
        child: Column(
          children: [
            Container(
              height: 18,
              width: double.infinity,
              decoration: BoxDecoration(
                color: headerBar,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              height: 70,
              width: double.infinity,
              decoration: BoxDecoration(
                color: surfaceCard,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: accentTile,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: surfaceCard,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: labelColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeOptionRow extends StatelessWidget {
  const _ThemeOptionRow({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;

    return PixoraSurfaceCard(
      borderColor: selected ? palette.primaryYellow : null,
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleMedium?.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: textTheme.bodySmall?.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            selected
                ? Icons.check_rounded
                : Icons.radio_button_unchecked_rounded,
            color: palette.goldAccent,
          ),
        ],
      ),
    );
  }
}
