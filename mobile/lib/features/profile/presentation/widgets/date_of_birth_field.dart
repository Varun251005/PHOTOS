import 'package:flutter/material.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/core/utils/date_formatter.dart';

/// Tappable rounded white date-of-birth selector field.
class DateOfBirthField extends StatelessWidget {
  const DateOfBirthField({
    super.key,
    required this.selectedDate,
    required this.onTap,
    this.enabled = true,
    this.errorText,
  });

  final DateTime? selectedDate;
  final VoidCallback onTap;
  final bool enabled;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasDate = selectedDate != null;
    final hasError = errorText != null && errorText!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Date of birth',
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.mainText,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          button: true,
          enabled: enabled,
          label: 'Date of birth',
          value: hasDate
              ? DateFormatter.formatReadableDate(selectedDate!)
              : 'Select your date of birth',
          child: Material(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: enabled ? onTap : null,
              borderRadius: BorderRadius.circular(16),
              child: InputDecorator(
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.white,
                  errorText: hasError ? errorText : null,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  suffixIcon: const Padding(
                    padding: EdgeInsets.only(right: 12),
                    child: Icon(
                      Icons.calendar_today_rounded,
                      size: 20,
                      color: AppColors.darkGold,
                    ),
                  ),
                  suffixIconConstraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 24,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: AppColors.inputBorder,
                      width: 1.2,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: hasError
                          ? AppColors.errorRed
                          : AppColors.inputBorder,
                      width: hasError ? 1.3 : 1.2,
                    ),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: AppColors.errorRed,
                      width: 1.3,
                    ),
                  ),
                ),
                child: Text(
                  hasDate
                      ? DateFormatter.formatReadableDate(selectedDate!)
                      : 'Select your date of birth',
                  style: textTheme.bodyLarge?.copyWith(
                    color: hasDate
                        ? AppColors.mainText
                        : AppColors.inputPlaceholder,
                    fontWeight: hasDate ? FontWeight.w500 : FontWeight.w400,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
