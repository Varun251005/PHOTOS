import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/constants/app_constants.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/shared/widgets/pixora_local_image.dart';

/// Responsive standalone scaffold for sub-screens without the bottom nav bar.
class PixoraSubpageScaffold extends StatelessWidget {
  const PixoraSubpageScaffold({
    super.key,
    required this.body,
    this.bottomActions,
  });

  final Widget body;
  final Widget? bottomActions;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppConstants.maxContentWidth,
            ),
            child: Column(
              children: [
                Expanded(child: body),
                if (bottomActions != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                    child: bottomActions,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Top header bar matching Figma's `‹ Title` and optional trailing widget.
class PixoraTopBar extends StatelessWidget {
  const PixoraTopBar({
    super.key,
    required this.title,
    this.onBack,
    this.showBack = true,
    this.trailing,
    this.eyebrow,
    this.fontSize = 26,
  });

  final String title;
  final VoidCallback? onBack;
  final bool showBack;
  final Widget? trailing;
  final String? eyebrow;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (showBack) ...[
          InkWell(
            onTap: onBack ??
                () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/home');
                  }
                },
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Icon(
                Icons.chevron_left_rounded,
                size: 30,
                color: palette.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow != null) ...[
                Text(
                  eyebrow!,
                  style: textTheme.labelSmall?.copyWith(
                    color: palette.goldAccent,
                    letterSpacing: 0.9,
                  ),
                ),
                const SizedBox(height: 2),
              ],
              Text(
                title,
                style: textTheme.headlineMedium?.copyWith(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w800,
                  color: palette.textPrimary,
                ),
              ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Elevated white (or dark-surface) rounded card with warm Pixora shadow.
class PixoraSurfaceCard extends StatelessWidget {
  const PixoraSurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.borderColor,
    this.backgroundColor,
    this.borderRadius = 20,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? borderColor;
  final Color? backgroundColor;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;

    final container = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? palette.cardSurface,
        borderRadius: BorderRadius.circular(borderRadius),
        border: borderColor != null
            ? Border.all(color: borderColor!, width: 1.8)
            : null,
        boxShadow: [
          BoxShadow(
            color: palette.cardShadow,
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );

    if (onTap == null) return container;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(borderRadius),
        child: container,
      ),
    );
  }
}

enum PixoraBannerTone {
  yellow,
  green,
}

/// Rounded pale-yellow (`#FFF1B8`) or privacy-green (`#E9F8DE`) callout card.
class PixoraCalloutBanner extends StatelessWidget {
  const PixoraCalloutBanner({
    super.key,
    required this.title,
    required this.subtitle,
    this.tone = PixoraBannerTone.yellow,
    this.leadingIcon,
    this.onTap,
    this.child,
  });

  final String title;
  final String subtitle;
  final PixoraBannerTone tone;
  final IconData? leadingIcon;
  final VoidCallback? onTap;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;

    final bg = tone == PixoraBannerTone.green
        ? palette.privacyGreenSurface
        : palette.paleYellowSurface;

    final content = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (leadingIcon != null) ...[
                Icon(
                  leadingIcon,
                  size: 24,
                  color: palette.textPrimary,
                ),
                const SizedBox(width: 12),
              ],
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
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: textTheme.bodyMedium?.copyWith(
                        fontSize: 13,
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (child != null) ...[
            const SizedBox(height: 12),
            child!,
          ],
        ],
      ),
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: content,
      ),
    );
  }
}

/// Primary yellow or secondary pale-yellow 56px Figma action button.
class PixoraActionButton extends StatelessWidget {
  const PixoraActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.secondary = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool secondary;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;

    return SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: secondary
              ? palette.paleYellowSurface
              : palette.primaryYellow,
          foregroundColor:
              secondary ? palette.textPrimary : AppColors.mainText,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        child: Text(label),
      ),
    );
  }
}

/// Circular or rounded-square portrait / initials avatar for people & profile cards.
class PixoraAvatar extends StatelessWidget {
  const PixoraAvatar({
    super.key,
    required this.name,
    this.imagePath,
    this.size = 56,
    this.borderRadius,
  });

  final String name;
  final String? imagePath;
  final double size;
  final double? borderRadius;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final provider = resolveLocalImageProvider(imagePath);
    final radius = borderRadius ?? size / 2;
    final trimmed = name.trim();
    final initial = trimmed.isNotEmpty ? trimmed[0].toUpperCase() : '?';

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: size,
        height: size,
        child: provider != null
            ? Image(
                image: provider,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _InitialTile(
                  initial: initial,
                  palette: palette,
                  fontSize: size * 0.36,
                ),
              )
            : _InitialTile(
                initial: initial,
                palette: palette,
                fontSize: size * 0.36,
              ),
      ),
    );
  }
}

class _InitialTile extends StatelessWidget {
  const _InitialTile({
    required this.initial,
    required this.palette,
    required this.fontSize,
  });

  final String initial;
  final PixoraPalette palette;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: palette.paleYellowSurface),
      child: Center(
        child: Text(
          initial,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            color: palette.goldAccent,
          ),
        ),
      ),
    );
  }
}

/// Interactive pill badge (`All photos`, `Favorites`, `Maya x`, etc.).
class PixoraPill extends StatelessWidget {
  const PixoraPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: selected ? palette.primaryYellow : palette.inactivePill,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: selected ? AppColors.mainText : palette.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
