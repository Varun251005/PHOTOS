import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/features/gallery/presentation/providers/gallery_providers.dart';
import 'package:pixora/features/profile/presentation/providers/profile_providers.dart';
import 'package:pixora/features/settings/presentation/providers/settings_providers.dart';
import 'package:pixora/shared/widgets/pixora_bottom_nav_shell.dart';
import 'package:pixora/shared/widgets/pixora_ui.dart';

/// 27 · Settings overview screen.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;

    final profile = ref.watch(profileControllerProvider).value;
    final profiles = ref.watch(localProfilesProvider).value ?? const [];
    final settings = ref.watch(settingsControllerProvider).value;
    final stats = ref.watch(localStorageStatsProvider).value;

    final profileCount = profiles.isEmpty ? 1 : profiles.length;
    final totalBytesLabel = stats != null
        ? '${LocalStorageStats.formatBytes(stats.totalBytes)} of local data'
        : 'All stored on device';

    return PixoraBottomNavScaffold(
      activeTab: PixoraNavTab.settings,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PixoraTopBar(title: 'Settings'),
            const SizedBox(height: 6),
            Text(
              'A little more you.',
              style: textTheme.bodyLarge?.copyWith(color: palette.textSecondary),
            ),
            const SizedBox(height: 14),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => context.push('/settings/profile'),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: palette.paleYellowSurface,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      PixoraAvatar(
                        name: profile?.displayName ?? 'Pixora',
                        imagePath: profile?.avatarPath,
                        size: 64,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              profile?.displayName ?? 'Local Profile',
                              style: textTheme.titleLarge?.copyWith(
                                fontSize: 21,
                                color: palette.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              profile != null
                                  ? 'Local profile · Age ${profile.calculateAge()}'
                                  : 'Device-only Pixora space',
                              style: textTheme.bodySmall?.copyWith(
                                fontSize: 13,
                                color: palette.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'YOUR PIXORA',
              style: textTheme.labelSmall?.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: palette.goldAccent,
              ),
            ),
            const SizedBox(height: 10),
            _SettingsRowCard(
              title: 'Privacy & face data',
              subtitle: 'On-device. Always yours.',
              onTap: () => context.push('/settings/privacy'),
            ),
            const SizedBox(height: 10),
            _SettingsRowCard(
              title: 'Appearance',
              subtitle: settings?.appearanceSubtitle ?? 'Light · Sunshine yellow',
              onTap: () => context.push('/settings/appearance'),
            ),
            const SizedBox(height: 10),
            _SettingsRowCard(
              title: 'Storage',
              subtitle: totalBytesLabel,
              onTap: () => context.push('/settings/storage'),
            ),
            const SizedBox(height: 16),
            Text(
              'PROFILES',
              style: textTheme.labelSmall?.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: palette.goldAccent,
              ),
            ),
            const SizedBox(height: 10),
            _SettingsRowCard(
              title: 'Switch profile',
              subtitle:
                  '$profileCount ${profileCount == 1 ? 'profile' : 'profiles'} on this device',
              onTap: () => context.push('/settings/switch-profile'),
            ),
            const SizedBox(height: 10),
            _SettingsRowCard(
              title: 'Help & support',
              subtitle: 'Tips, permissions and troubleshooting',
              onTap: () => context.push('/error/import'),
            ),
            const SizedBox(height: 18),
            Center(
              child: Text(
                'Pixora 1.0.0  ·  Made for your memories',
                style: textTheme.bodySmall?.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsRowCard extends StatelessWidget {
  const _SettingsRowCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;

    return PixoraSurfaceCard(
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
                    fontSize: 12.5,
                    color: palette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            color: palette.goldAccent,
          ),
        ],
      ),
    );
  }
}
