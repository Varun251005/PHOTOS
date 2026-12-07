import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/errors/app_exceptions.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/features/profile/presentation/providers/profile_providers.dart';
import 'package:pixora/features/profile/presentation/widgets/calculated_age_display.dart';
import 'package:pixora/features/profile/presentation/widgets/date_of_birth_field.dart';
import 'package:pixora/shared/widgets/pixora_ui.dart';

/// 28 · Edit local profile screen (name, date of birth, local avatar photo).
///
/// Pixora uses local device profiles only (no email or password fields).
class ProfileSettingsScreen extends ConsumerStatefulWidget {
  const ProfileSettingsScreen({super.key});

  @override
  ConsumerState<ProfileSettingsScreen> createState() =>
      _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends ConsumerState<ProfileSettingsScreen> {
  final TextEditingController _nameController = TextEditingController();
  DateTime? _selectedDob;
  String? _avatarPath;
  bool _clearAvatar = false;
  bool _initialized = false;
  bool _saving = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;
    final profile = ref.watch(profileControllerProvider).value;

    if (!_initialized && profile != null) {
      _nameController.text = profile.displayName;
      _selectedDob = profile.dateOfBirth;
      _avatarPath = profile.avatarPath;
      _initialized = true;
    }

    final displayName = _nameController.text.trim().isNotEmpty
        ? _nameController.text.trim()
        : (profile?.displayName ?? 'You');

    return PixoraSubpageScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PixoraTopBar(title: 'Your profile'),
            const SizedBox(height: 6),
            Text(
              'The person behind the memories.',
              style: textTheme.bodyLarge?.copyWith(color: palette.textSecondary),
            ),
            const SizedBox(height: 18),
            Center(
              child: Column(
                children: [
                  PixoraAvatar(
                    name: displayName,
                    imagePath: _clearAvatar ? null : _avatarPath,
                    size: 96,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        onPressed: _pickLocalAvatar,
                        child: Text(
                          'Change photo',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: palette.goldAccent,
                          ),
                        ),
                      ),
                      if (!_clearAvatar && _avatarPath != null)
                        TextButton(
                          onPressed: () => setState(() => _clearAvatar = true),
                          child: Text(
                            'Remove',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: palette.textSecondary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Display name',
              style: textTheme.titleMedium?.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() => _errorMessage = null),
              decoration: InputDecoration(
                hintText: 'Your name',
                filled: true,
                fillColor: palette.cardSurface,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(color: palette.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(color: palette.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(
                    color: palette.primaryYellow,
                    width: 2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            DateOfBirthField(
              selectedDate: _selectedDob,
              onTap: _pickDateOfBirth,
            ),
            if (_selectedDob != null) ...[
              const SizedBox(height: 10),
              CalculatedAgeDisplay(
                dateOfBirth: _selectedDob!,
              ),
            ],
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                style: textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 16),
            const PixoraCalloutBanner(
              title: 'Your profile, your device',
              subtitle:
                  'Your local profile personalizes Pixora. Photos and face data stay strictly on this device with no online account required.',
            ),
          ],
        ),
      ),
      bottomActions: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PixoraActionButton(
            label: _saving ? 'Saving…' : 'Save changes',
            onPressed: _saving ? null : _saveChanges,
          ),
          const SizedBox(height: 12),
          PixoraActionButton(
            label: 'Cancel',
            secondary: true,
            onPressed: () => context.pop(),
          ),
        ],
      ),
    );
  }

  Future<void> _pickDateOfBirth() async {
    final now = DateTime.now();
    final initial = _selectedDob ?? DateTime(now.year - 20, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDob = picked;
        _errorMessage = null;
      });
    }
  }

  Future<void> _pickLocalAvatar() async {
    final picked =
        await ref.read(photoImportServiceProvider).pickFilesOrFolder();
    if (!mounted || picked.isEmpty) return;
    final asset = picked.first;
    final bytes = asset.inlinePreviewBytes;
    if (!kIsWeb && asset.filePath != null) {
      setState(() {
        _avatarPath = asset.filePath;
        _clearAvatar = false;
      });
    } else if (bytes != null && bytes.isNotEmpty) {
      final path = await ref
          .read(localPhotoStorageProvider)
          .storeThumbnailBytes('profile_avatar', bytes);
      if (!mounted) return;
      if (path != null) {
        setState(() {
          _avatarPath = path;
          _clearAvatar = false;
        });
      }
    }
  }

  Future<void> _saveChanges() async {
    final name = _nameController.text.trim();
    final dob = _selectedDob;
    if (name.isEmpty) {
      setState(() => _errorMessage = 'Please enter your name.');
      return;
    }
    if (dob == null) {
      setState(() => _errorMessage = 'Please choose your date of birth.');
      return;
    }

    setState(() => _saving = true);
    try {
      await ref.read(profileControllerProvider.notifier).updateCurrentProfile(
            displayName: name,
            dateOfBirth: dob,
            avatarPath: _clearAvatar ? null : _avatarPath,
            clearAvatarPath: _clearAvatar,
          );
      if (!mounted) return;
      context.pop();
    } on ProfileValidationException catch (e) {
      setState(() {
        _saving = false;
        _errorMessage = e.message;
      });
    } catch (e) {
      setState(() {
        _saving = false;
        _errorMessage = 'Could not update profile: $e';
      });
    }
  }
}
