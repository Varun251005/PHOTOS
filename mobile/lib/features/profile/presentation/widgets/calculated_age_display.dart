import 'package:flutter/material.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/features/profile/domain/models/user_profile.dart';

/// Displays the dynamically calculated age below the date-of-birth selector.
class CalculatedAgeDisplay extends StatelessWidget {
  const CalculatedAgeDisplay({
    super.key,
    required this.dateOfBirth,
    this.asOf,
  });

  final DateTime dateOfBirth;
  final DateTime? asOf;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final age = UserProfile.calculateAgeFor(dateOfBirth, asOf: asOf);
    final unit = age == 1 ? 'year' : 'years';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.paleYellow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.cake_outlined,
            size: 18,
            color: AppColors.darkGold,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'You are $age $unit old.',
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.mainText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
