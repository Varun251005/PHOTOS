import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/constants/app_constants.dart';
import 'package:pixora/core/theme/app_theme.dart';

/// Primary 4-tab destinations shown in Pixora's bottom navigation bar.
enum PixoraNavTab {
  photos,
  people,
  search,
  settings,
}

/// Responsive scaffold with Pixora's Figma bottom navigation bar (`13:3194`).
class PixoraBottomNavScaffold extends StatelessWidget {
  const PixoraBottomNavScaffold({
    super.key,
    required this.activeTab,
    required this.body,
  });

  final PixoraNavTab activeTab;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppConstants.maxContentWidth,
            ),
            child: SizedBox(
              width: double.infinity,
              height: double.infinity,
              child: body,
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppConstants.maxContentWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: SizedBox(
                height: 64,
                child: Row(
                  children: [
                    _NavTabItem(
                      label: 'Photos',
                      icon: Icons.photo_outlined,
                      activeIcon: Icons.photo_outlined,
                      isActive: activeTab == PixoraNavTab.photos,
                      onTap: () => context.go('/home'),
                    ),
                    const SizedBox(width: 4),
                    _NavTabItem(
                      label: 'People',
                      icon: Icons.people_outline_rounded,
                      activeIcon: Icons.people_outline_rounded,
                      isActive: activeTab == PixoraNavTab.people,
                      onTap: () => context.go('/people'),
                    ),
                    const SizedBox(width: 4),
                    _NavTabItem(
                      label: 'Search',
                      icon: Icons.search_rounded,
                      activeIcon: Icons.search_rounded,
                      isActive: activeTab == PixoraNavTab.search,
                      onTap: () => context.go('/search'),
                    ),
                    const SizedBox(width: 4),
                    _NavTabItem(
                      label: 'Settings',
                      icon: Icons.wb_sunny_outlined,
                      activeIcon: Icons.wb_sunny_outlined,
                      isActive: activeTab == PixoraNavTab.settings,
                      onTap: () => context.go('/settings'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.isActive,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;

    return Expanded(
      child: Semantics(
        button: true,
        selected: isActive,
        label: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: AnimatedContainer(
            duration: Duration(
              milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 180,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            decoration: BoxDecoration(
              color: isActive ? palette.paleYellowSurface : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isActive ? activeIcon : icon,
                  size: 24,
                  color: palette.textPrimary,
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: palette.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
