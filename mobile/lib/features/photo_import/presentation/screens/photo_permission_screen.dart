import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/constants/app_constants.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/features/onboarding/presentation/widgets/photo_stack_illustration.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_permission_status.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/features/photo_import/presentation/widgets/import_flow_header.dart';
import 'package:pixora/routing/app_router.dart';

/// Screen 09: Requests and reflects actual OS photo-library permissions.
class PhotoPermissionScreen extends ConsumerStatefulWidget {
  const PhotoPermissionScreen({super.key});

  @override
  ConsumerState<PhotoPermissionScreen> createState() =>
      _PhotoPermissionScreenState();
}

class _PhotoPermissionScreenState extends ConsumerState<PhotoPermissionScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  late final Animation<double> _illustrationOpacity;
  late final Animation<double> _illustrationScale;
  late final Animation<double> _cardOpacity;
  late final Animation<Offset> _cardSlide;

  bool _hasStarted = false;
  bool _isRequesting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _illustrationOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.75, curve: Curves.easeOutCubic),
    );
    _illustrationScale = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.75, curve: Curves.easeOutCubic),
      ),
    );
    _cardOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.25, 1.0, curve: Curves.easeOutCubic),
    );
    _cardSlide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.25, 1.0, curve: Curves.easeOutCubic),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasStarted) return;
    _hasStarted = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1.0;
    } else {
      _controller.forward();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(photoPermissionControllerProvider.notifier).refresh();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleAllowPhotoAccess() async {
    if (_isRequesting) return;
    setState(() => _isRequesting = true);
    try {
      final result = await ref
          .read(photoPermissionControllerProvider.notifier)
          .requestAccess();
      if (!mounted) return;
      if (result.hasAccess) {
        context.push(AppRoutes.importSource);
      }
    } finally {
      if (mounted) {
        setState(() => _isRequesting = false);
      }
    }
  }

  Future<void> _handleChooseSelectedPhotos() async {
    if (_isRequesting) return;
    setState(() => _isRequesting = true);
    try {
      final result = await ref
          .read(photoPermissionControllerProvider.notifier)
          .chooseSelectedPhotos();
      if (!mounted) return;
      if (result.hasAccess) {
        context.push(AppRoutes.importSource);
      }
    } finally {
      if (mounted) {
        setState(() => _isRequesting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final permissionAsync = ref.watch(photoPermissionControllerProvider);
    final permissionState = permissionAsync.value;
    final hasError = permissionAsync.hasError;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.backgroundCream,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.backgroundCream,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final maxWidth = math.min(
                constraints.maxWidth,
                AppConstants.maxContentWidth,
              );
              final isCompactHeight = constraints.maxHeight < 650;
              final illustrationSize = isCompactHeight ? 124.0 : 186.0;

              return Center(
                child: SizedBox(
                  width: maxWidth,
                  height: constraints.maxHeight,
                  child: Column(
                    children: [
                      ImportFlowHeader(
                        title: 'A home for your photos',
                        onBack: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(AppRoutes.home);
                          }
                        },
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppConstants.spacingLg,
                          ),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: math.max(0, constraints.maxHeight - 64),
                            ),
                            child: IntrinsicHeight(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(height: isCompactHeight ? 8 : 16),
                                  Center(
                                    child: FadeTransition(
                                      opacity: _illustrationOpacity,
                                      child: ScaleTransition(
                                        scale: _illustrationScale,
                                        child: PhotoStackIllustration(
                                          size: illustrationSize,
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: isCompactHeight ? 16 : 24),
                                  Text(
                                    'Let the memories in',
                                    style: textTheme.headlineMedium,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'Allow photo access so Pixora can organize your library and find your favorite people.',
                                    style: textTheme.bodyLarge,
                                  ),
                                  SizedBox(height: isCompactHeight ? 14 : 18),
                                  FadeTransition(
                                    opacity: _cardOpacity,
                                    child: SlideTransition(
                                      position: _cardSlide,
                                      child: _PrivacyNoteCard(),
                                    ),
                                  ),
                                  if (hasError ||
                                      permissionState ==
                                          PhotoPermissionState.denied ||
                                      permissionState ==
                                          PhotoPermissionState
                                              .permanentlyDenied ||
                                      permissionState ==
                                          PhotoPermissionState.limited) ...[
                                    const SizedBox(height: 12),
                                    _PermissionStatusBanner(
                                      state: permissionState,
                                      errorText: hasError
                                          ? permissionAsync.error.toString()
                                          : null,
                                      onOpenSettings: () => ref
                                          .read(
                                            photoPermissionControllerProvider
                                                .notifier,
                                          )
                                          .openSettings(),
                                      onContinueLimited: () => context.push(
                                        AppRoutes.importSource,
                                      ),
                                    ),
                                  ],
                                  const Spacer(),
                                  const SizedBox(height: 16),
                                  SizedBox(
                                    width: double.infinity,
                                    child: FilledButton(
                                      onPressed: _isRequesting
                                          ? null
                                          : _handleAllowPhotoAccess,
                                      child: _isRequesting
                                          ? const SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2.2,
                                                color: AppColors.mainText,
                                              ),
                                            )
                                          : const Text('Allow photo access'),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    width: double.infinity,
                                    child: FilledButton(
                                      onPressed: _isRequesting
                                          ? null
                                          : _handleChooseSelectedPhotos,
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppColors.paleYellow,
                                        foregroundColor: AppColors.mainText,
                                      ),
                                      child: const Text(
                                        'Choose selected photos',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Center(
                                    child: Text(
                                      'You can change access anytime in Settings.',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: AppColors.secondaryText,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  SizedBox(height: isCompactHeight ? 12 : 18),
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

class _PrivacyNoteCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.paleYellow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.lock_outline_rounded,
              size: 20,
              color: AppColors.mainText,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Only on your device',
                  style: textTheme.titleMedium?.copyWith(
                    color: AppColors.mainText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Your photos and face data are never sold or used to train AI.',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionStatusBanner extends StatelessWidget {
  const _PermissionStatusBanner({
    required this.state,
    required this.onOpenSettings,
    required this.onContinueLimited,
    this.errorText,
  });

  final PhotoPermissionState? state;
  final String? errorText;
  final VoidCallback onOpenSettings;
  final VoidCallback onContinueLimited;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isPermanent = state == PhotoPermissionState.permanentlyDenied;
    final isLimited = state == PhotoPermissionState.limited;

    final String message;
    if (errorText != null) {
      message = errorText!;
    } else if (isPermanent) {
      message =
          'Photo access is currently turned off in Settings. Open Settings to allow access, or import directly from Files & folders.';
    } else if (isLimited) {
      message =
          'Limited access active. You can select additional photos or continue with the ones you shared.';
    } else {
      message =
          'Photo access was not granted yet. Allow access above or choose specific photos to continue.';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isLimited ? AppColors.privacyGreen : AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isLimited
              ? AppColors.privacyGreenBorder
              : AppColors.inputBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.mainText,
            ),
          ),
          if (isPermanent) ...[
            const SizedBox(height: 6),
            TextButton(
              onPressed: onOpenSettings,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Open Settings'),
            ),
          ] else if (isLimited) ...[
            const SizedBox(height: 6),
            TextButton(
              onPressed: onContinueLimited,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Continue with selected photos'),
            ),
          ],
        ],
      ),
    );
  }
}
