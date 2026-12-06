import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/constants/app_constants.dart';
import 'package:pixora/core/errors/app_exceptions.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/features/profile/domain/models/user_profile.dart';
import 'package:pixora/features/profile/presentation/providers/profile_providers.dart';
import 'package:pixora/features/profile/presentation/widgets/calculated_age_display.dart';
import 'package:pixora/features/profile/presentation/widgets/date_of_birth_field.dart';
import 'package:pixora/features/profile/presentation/widgets/profile_name_field.dart';
import 'package:pixora/routing/app_router.dart';

/// Screen 06: Local profile creation form (display name + date of birth).
class ProfileCreationScreen extends ConsumerStatefulWidget {
  const ProfileCreationScreen({super.key});

  @override
  ConsumerState<ProfileCreationScreen> createState() =>
      _ProfileCreationScreenState();
}

class _ProfileCreationScreenState extends ConsumerState<ProfileCreationScreen> {
  late final TextEditingController _nameController;
  late final FocusNode _nameFocusNode;

  DateTime? _selectedDateOfBirth;
  String? _nameError;
  String? _dobError;
  String? _submitError;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _nameFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nameFocusNode.dispose();
    super.dispose();
  }

  Future<void> _pickDateOfBirth() async {
    if (_isSaving) return;
    _nameFocusNode.unfocus();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final defaultInitial = DateTime(today.year - 21, today.month, today.day);
    final initialDate = _selectedDateOfBirth ??
        (defaultInitial.isAfter(today) ? today : defaultInitial);

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1900, 1, 1),
      lastDate: today,
      helpText: 'Select your date of birth',
      builder: (context, child) {
        final theme = Theme.of(context);
        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(
              primary: AppColors.primaryYellow,
              onPrimary: AppColors.mainText,
              surface: AppColors.backgroundCream,
              onSurface: AppColors.mainText,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked == null || !mounted) return;
    setState(() {
      _selectedDateOfBirth = DateTime(picked.year, picked.month, picked.day);
      _dobError = null;
      _submitError = null;
    });
  }

  bool _validateInputs() {
    final trimmedName = _nameController.text.trim();
    final dob = _selectedDateOfBirth;
    final now = DateTime.now();

    String? nextNameError;
    String? nextDobError;

    if (trimmedName.isEmpty) {
      nextNameError = 'Please enter your name.';
    }

    if (dob == null) {
      nextDobError = 'Please select your date of birth.';
    } else if (UserProfile.isFutureDate(dob, asOf: now)) {
      nextDobError = 'Date of birth cannot be in the future.';
    }

    setState(() {
      _nameError = nextNameError;
      _dobError = nextDobError;
    });

    return nextNameError == null && nextDobError == null;
  }

  Future<void> _handleCreateProfile() async {
    if (_isSaving) return;
    _nameFocusNode.unfocus();

    if (!_validateInputs()) {
      return;
    }

    setState(() {
      _isSaving = true;
      _submitError = null;
    });

    try {
      await ref.read(profileControllerProvider.notifier).createProfile(
            displayName: _nameController.text,
            dateOfBirth: _selectedDateOfBirth!,
          );

      if (!mounted) return;
      context.go(AppRoutes.welcomePersonalized);
    } on ProfileValidationException catch (error) {
      if (!mounted) return;
      setState(() {
        _submitError = error.message;
        _isSaving = false;
      });
    } on ProfileStorageException catch (error) {
      if (!mounted) return;
      setState(() {
        _submitError = error.message;
        _isSaving = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitError = 'Unable to save your profile right now. Please try again.';
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.backgroundCream,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.backgroundCream,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final maxWidth = math.min(
                constraints.maxWidth,
                AppConstants.maxContentWidth,
              );
              final isCompactHeight = constraints.maxHeight < 650;

              return Center(
                child: SizedBox(
                  width: maxWidth,
                  height: constraints.maxHeight,
                  child: Column(
                    children: [
                      _ProfileHeader(
                        onBack: _isSaving
                            ? null
                            : () {
                                if (context.canPop()) {
                                  context.pop();
                                } else {
                                  context.go(AppRoutes.welcome);
                                }
                              },
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: EdgeInsets.fromLTRB(
                            AppConstants.spacingLg,
                            isCompactHeight ? 2 : 8,
                            AppConstants.spacingLg,
                            isCompactHeight ? 12 : AppConstants.spacingLg,
                          ),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: math.max(
                                0,
                                constraints.maxHeight -
                                    (isCompactHeight ? 72 : 96),
                              ),
                            ),
                            child: IntrinsicHeight(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Let's get to know you.",
                                    style: textTheme.headlineMedium,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Create your personal space in Pixora.',
                                    style: textTheme.bodyLarge,
                                  ),
                                  SizedBox(height: isCompactHeight ? 16 : 28),
                                  ProfileNameField(
                                    controller: _nameController,
                                    focusNode: _nameFocusNode,
                                    enabled: !_isSaving,
                                    errorText: _nameError,
                                    onChanged: (_) {
                                      if (_nameError != null ||
                                          _submitError != null) {
                                        setState(() {
                                          _nameError = null;
                                          _submitError = null;
                                        });
                                      }
                                    },
                                    onSubmitted: _pickDateOfBirth,
                                  ),
                                  SizedBox(height: isCompactHeight ? 14 : 20),
                                  DateOfBirthField(
                                    selectedDate: _selectedDateOfBirth,
                                    onTap: _pickDateOfBirth,
                                    enabled: !_isSaving,
                                    errorText: _dobError,
                                  ),
                                  if (_selectedDateOfBirth != null) ...[
                                    SizedBox(height: isCompactHeight ? 10 : 14),
                                    CalculatedAgeDisplay(
                                      dateOfBirth: _selectedDateOfBirth!,
                                    ),
                                  ],
                                  if (_submitError != null) ...[
                                    const SizedBox(height: 12),
                                    Text(
                                      _submitError!,
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: AppColors.errorRed,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                  const Spacer(),
                                  SizedBox(height: isCompactHeight ? 14 : 24),
                                  SizedBox(
                                    width: double.infinity,
                                    child: FilledButton(
                                      onPressed: _isSaving
                                          ? null
                                          : _handleCreateProfile,
                                      child: _isSaving
                                          ? const SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2.2,
                                                color: AppColors.mainText,
                                              ),
                                            )
                                          : const Text('Create profile'),
                                    ),
                                  ),
                                  SizedBox(height: isCompactHeight ? 4 : 8),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.onBack});

  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spacingMd,
        vertical: AppConstants.spacingSm,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TextButton.icon(
            onPressed: onBack,
            icon: const Icon(Icons.chevron_left_rounded, size: 20),
            label: const Text('BACK'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.darkGold,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              minimumSize: const Size(48, 40),
              textStyle: textTheme.labelSmall?.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Text(
              AppConstants.wordmark,
              style: textTheme.titleLarge?.copyWith(
                color: AppColors.darkGold,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
