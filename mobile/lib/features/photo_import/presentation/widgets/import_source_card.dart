import 'package:flutter/material.dart';
import 'package:pixora/core/theme/app_colors.dart';

/// Rounded source-selection card for Screen 10 with subtle press scale and
/// active highlight border.
class ImportSourceCard extends StatefulWidget {
  const ImportSourceCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
    this.isSelected = false,
    this.isBusy = false,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback? onTap;
  final bool isSelected;
  final bool isBusy;

  @override
  State<ImportSourceCard> createState() => _ImportSourceCardState();
}

class _ImportSourceCardState extends State<ImportSourceCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return AnimatedScale(
      scale: _isPressed && !disableAnimations ? 0.985 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: Material(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: widget.isBusy ? null : widget.onTap,
          onHighlightChanged: (pressed) {
            if (_isPressed != pressed) {
              setState(() => _isPressed = pressed);
            }
          },
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: widget.isSelected
                    ? AppColors.primaryYellow
                    : AppColors.inputBorder,
                width: widget.isSelected ? 1.8 : 1.2,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  widget.icon,
                  size: 22,
                  color: AppColors.mainText,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.mainText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.description,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (widget.isBusy)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.darkGold,
                    ),
                  )
                else
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 22,
                    color: AppColors.secondaryText,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
