import 'package:flutter/material.dart';
import 'package:pixora/core/constants/app_constants.dart';
import 'package:pixora/core/theme/app_colors.dart';

/// Three circular portrait avatars paired with the "Together, without the effort"
/// pale-yellow highlight card shown on the Your People onboarding page.
class PeopleAvatarGroup extends StatelessWidget {
  const PeopleAvatarGroup({
    super.key,
    this.avatarSize = 80,
  });

  final double avatarSize;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _CircularPortrait(
              assetPath: AppConstants.mayaPortraitAsset,
              semanticLabel: 'Maya',
              size: avatarSize,
            ),
            const SizedBox(width: 12),
            _CircularPortrait(
              assetPath: AppConstants.leoPortraitAsset,
              semanticLabel: 'Leo',
              size: avatarSize,
            ),
            const SizedBox(width: 12),
            _CircularPortrait(
              assetPath: AppConstants.sofiaPortraitAsset,
              semanticLabel: 'Sofia',
              size: avatarSize,
            ),
          ],
        ),
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 16,
          ),
          decoration: BoxDecoration(
            color: AppColors.paleYellow,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Text(
                'Together, without the effort',
                style: textTheme.titleMedium?.copyWith(
                  color: AppColors.mainText,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                'Maya · Leo · Sofia',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.secondaryText,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CircularPortrait extends StatelessWidget {
  const _CircularPortrait({
    required this.assetPath,
    required this.semanticLabel,
    required this.size,
  });

  final String assetPath;
  final String semanticLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.paleYellow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        assetPath,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        semanticLabel: semanticLabel,
      ),
    );
  }
}
