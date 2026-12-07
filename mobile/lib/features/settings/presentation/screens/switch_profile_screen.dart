import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/core/utils/date_formatter.dart';
import 'package:pixora/features/profile/domain/models/user_profile.dart';
import 'package:pixora/features/profile/presentation/providers/profile_providers.dart';
import 'package:pixora/routing/app_router.dart';
import 'package:pixora/shared/widgets/pixora_ui.dart';

/// 32 · Switch local profile screen ("Your spaces").
///
/// Adapted to Pixora's local-first profile design without online accounts.
class SwitchProfileScreen extends ConsumerStatefulWidget {
  const SwitchProfileScreen({super.key});

  @override
  ConsumerState<SwitchProfileScreen> createState() =>
      _SwitchProfileScreenState();
}

class _SwitchProfileScreenState extends ConsumerState<SwitchProfileScreen> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;
    final activeProfile = ref.watch(profileControllerProvider).value;
    final profiles = ref.watch(localProfilesProvider).value ??
        (activeProfile != null ? [activeProfile] : const <UserProfile>[]);

    final effectiveId = _selectedId ?? activeProfile?.id;
    UserProfile? selectedProfile = activeProfile;
    for (final p in profiles) {
      if (p.id == effectiveId) {
        selectedProfile = p;
        break;
      }
    }

    final firstName = selectedProfile != null
        ? selectedProfile.displayName.split(RegExp(r'\s+')).first
        : 'Pixora user';

    return PixoraSubpageScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PixoraTopBar(title: 'Your spaces'),
            const SizedBox(height: 6),
            Text(
              'One device. Your own little spaces.',
              style: textTheme.bodyLarge?.copyWith(color: palette.textSecondary),
            ),
            const SizedBox(height: 16),
            for (final profile in profiles) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _ProfileSpaceCard(
                  profile: profile,
                  isActive: profile.id == effectiveId,
                  onTap: () => setState(() => _selectedId = profile.id),
                ),
              ),
            ],
            PixoraSurfaceCard(
              onTap: () => context.push(AppRoutes.profileCreate),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Add another profile',
                          style: textTheme.titleMedium?.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Create a separate local Pixora profile',
                          style: textTheme.bodySmall?.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.add_rounded, color: palette.goldAccent),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const PixoraCalloutBanner(
              title: 'Photos stay on this device',
              subtitle:
                  'Switching profiles changes preferences. Your local library is never uploaded.',
            ),
          ],
        ),
      ),
      bottomActions: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PixoraActionButton(
            label: 'Continue as $firstName',
            onPressed: () async {
              if (selectedProfile != null &&
                  selectedProfile.id != activeProfile?.id) {
                await ref
                    .read(profileControllerProvider.notifier)
                    .switchProfile(selectedProfile);
              }
              if (!context.mounted) return;
              context.go(AppRoutes.home);
            },
          ),
          const SizedBox(height: 12),
          PixoraActionButton(
            label: 'Switch out of profile',
            secondary: true,
            onPressed: () async {
              await ref
                  .read(profileControllerProvider.notifier)
                  .signOutActiveProfile();
              if (!context.mounted) return;
              context.go(AppRoutes.welcome);
            },
          ),
        ],
      ),
    );
  }
}

class _ProfileSpaceCard extends StatelessWidget {
  const _ProfileSpaceCard({
    required this.profile,
    required this.isActive,
    required this.onTap,
  });

  final UserProfile profile;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;

    return PixoraSurfaceCard(
      backgroundColor:
          isActive ? palette.paleYellowSurface : palette.cardSurface,
      onTap: onTap,
      child: Row(
        children: [
          PixoraAvatar(
            name: profile.displayName,
            imagePath: profile.avatarPath,
            size: 56,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.displayName,
                  style: textTheme.titleMedium?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Created ${DateFormatter.formatReadableDate(profile.createdAt.toLocal())}',
                  style: textTheme.bodySmall?.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            isActive ? Icons.check_rounded : Icons.chevron_right_rounded,
            color: palette.goldAccent,
          ),
        ],
      ),
    );
  }
}
