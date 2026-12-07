import 'package:flutter/material.dart';
import 'package:pixora/core/theme/app_colors.dart';

/// Bottom selection count card and dynamic Import CTA for Screen 11.
class PhotoSelectionSummary extends StatelessWidget {
  const PhotoSelectionSummary({
    super.key,
    required this.selectedCount,
    required this.onImport,
    this.isPreparing = false,
  });

  final int selectedCount;
  final VoidCallback? onImport;
  final bool isPreparing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final photoWord = selectedCount == 1 ? 'photo' : 'photos';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.paleYellow,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.check_rounded,
                size: 20,
                color: AppColors.mainText,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$selectedCount $photoWord selected',
                      style: textTheme.titleMedium?.copyWith(
                        color: AppColors.mainText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'You can add more photos any time.',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: selectedCount > 0 && !isPreparing ? onImport : null,
            style: FilledButton.styleFrom(
              disabledBackgroundColor: AppColors.inactiveIndicator,
              disabledForegroundColor: AppColors.secondaryText,
            ),
            child: isPreparing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppColors.mainText,
                    ),
                  )
                : Text(
                    selectedCount == 0
                        ? 'Select photos to import'
                        : 'Import $selectedCount $photoWord',
                  ),
          ),
        ),
      ],
    );
  }
}
