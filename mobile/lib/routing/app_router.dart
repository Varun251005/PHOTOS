import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/features/face_recognition/presentation/screens/explicit_ai_processing_screen.dart';
import 'package:pixora/features/gallery/presentation/home_screen.dart';
import 'package:pixora/features/gallery/presentation/screens/album_photo_viewer_screen.dart';
import 'package:pixora/features/gallery/presentation/screens/gallery_screen.dart';
import 'package:pixora/features/gallery/presentation/screens/library_state_screens.dart';
import 'package:pixora/features/gallery/presentation/screens/photo_details_screen.dart';
import 'package:pixora/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:pixora/features/onboarding/presentation/screens/splash_screen.dart';
import 'package:pixora/features/people/presentation/people_screen.dart';
import 'package:pixora/features/people/presentation/screens/correct_person_screen.dart';
import 'package:pixora/features/people/presentation/screens/face_review_screen.dart';
import 'package:pixora/features/people/presentation/screens/merge_people_screen.dart';
import 'package:pixora/features/people/presentation/screens/name_person_screen.dart';
import 'package:pixora/features/people/presentation/screens/person_album_screen.dart';
import 'package:pixora/features/people/presentation/screens/split_complete_screen.dart';
import 'package:pixora/features/people/presentation/screens/split_people_screen.dart';
import 'package:pixora/features/people/presentation/screens/unidentified_faces_screen.dart';
import 'package:pixora/features/photo_import/presentation/screens/ai_processing_screen.dart';
import 'package:pixora/features/photo_import/presentation/screens/import_complete_screen.dart';
import 'package:pixora/features/photo_import/presentation/screens/import_source_screen.dart';
import 'package:pixora/features/photo_import/presentation/screens/photo_permission_screen.dart';
import 'package:pixora/features/photo_import/presentation/screens/photo_selection_screen.dart';
import 'package:pixora/features/profile/domain/models/user_profile.dart';
import 'package:pixora/features/profile/presentation/providers/profile_providers.dart';
import 'package:pixora/features/profile/presentation/screens/personalized_welcome_screen.dart';
import 'package:pixora/features/profile/presentation/screens/profile_creation_screen.dart';
import 'package:pixora/features/profile/presentation/screens/welcome_screen.dart';
import 'package:pixora/features/search/presentation/screens/search_results_screen.dart';
import 'package:pixora/features/search/presentation/screens/search_screen.dart';
import 'package:pixora/features/search/presentation/screens/search_suggestions_screen.dart';
import 'package:pixora/features/settings/presentation/screens/appearance_settings_screen.dart';
import 'package:pixora/features/settings/presentation/screens/privacy_settings_screen.dart';
import 'package:pixora/features/settings/presentation/screens/profile_settings_screen.dart';
import 'package:pixora/features/settings/presentation/screens/settings_screen.dart';
import 'package:pixora/features/settings/presentation/screens/storage_settings_screen.dart';
import 'package:pixora/features/settings/presentation/screens/switch_profile_screen.dart';

/// Named route paths for Pixora navigation.
abstract final class AppRoutes {
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String welcome = '/welcome';
  static const String profileCreate = '/profile/create';
  static const String welcomePersonalized = '/welcome/personalized';
  static const String importPermission = '/import/permission';
  static const String importSource = '/import/source';
  static const String photoSelection = '/import/select';
  static const String importProcessing = '/import/processing';
  static const String importComplete = '/import/complete';
  static const String home = '/home';
  static const String gallery = '/gallery';
  static const String people = '/people';
  static const String aiProcessing = '/people/ai-process';
  static const String search = '/search';
  static const String settings = '/settings';
}

class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

CustomTransitionPage<void> _slideFadePage({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  final disableAnimations = MediaQuery.disableAnimationsOf(context);
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: Duration(milliseconds: disableAnimations ? 0 : 280),
    reverseTransitionDuration: Duration(
      milliseconds: disableAnimations ? 0 : 240,
    ),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (disableAnimations) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: Tween<double>(begin: 0.75, end: 1.0).animate(curved),
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.08, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Provides the application's GoRouter configuration with local-profile guards
/// and restrained horizontal slide/fade transitions.
final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref.onDispose(refreshNotifier.dispose);

  ref.listen<AsyncValue<UserProfile?>>(
    profileControllerProvider,
    (_, _) => refreshNotifier.refresh(),
  );

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final profileAsync = ref.read(profileControllerProvider);
      final hasProfile = profileAsync.value != null;
      final location = state.matchedLocation;

      final requiresProfile = location == AppRoutes.home ||
          location == '/viewer' ||
          location.startsWith('/gallery') ||
          location.startsWith('/photo') ||
          location.startsWith('/people') ||
          location.startsWith('/search') ||
          location.startsWith('/settings') ||
          location.startsWith('/import') ||
          location.startsWith('/error');

      if (requiresProfile) {
        if (profileAsync.isLoading || profileAsync.hasError) {
          return AppRoutes.splash;
        }
        if (!hasProfile) {
          return AppRoutes.welcome;
        }
      }

      if (location == AppRoutes.welcomePersonalized &&
          !profileAsync.isLoading &&
          !hasProfile) {
        return AppRoutes.welcome;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        pageBuilder: (context, state) => _slideFadePage(
          context: context,
          state: state,
          child: const OnboardingScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.welcome,
        name: 'welcome',
        pageBuilder: (context, state) => _slideFadePage(
          context: context,
          state: state,
          child: const WelcomeScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.profileCreate,
        name: 'profileCreate',
        pageBuilder: (context, state) => _slideFadePage(
          context: context,
          state: state,
          child: const ProfileCreationScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.welcomePersonalized,
        name: 'welcomePersonalized',
        pageBuilder: (context, state) => _slideFadePage(
          context: context,
          state: state,
          child: const PersonalizedWelcomeScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.importPermission,
        name: 'importPermission',
        pageBuilder: (context, state) => _slideFadePage(
          context: context,
          state: state,
          child: const PhotoPermissionScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.importSource,
        name: 'importSource',
        pageBuilder: (context, state) => _slideFadePage(
          context: context,
          state: state,
          child: const ImportSourceScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.photoSelection,
        name: 'photoSelection',
        pageBuilder: (context, state) => _slideFadePage(
          context: context,
          state: state,
          child: const PhotoSelectionScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.importProcessing,
        name: 'importProcessing',
        pageBuilder: (context, state) => _slideFadePage(
          context: context,
          state: state,
          child: const AiProcessingScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.importComplete,
        name: 'importComplete',
        pageBuilder: (context, state) => _slideFadePage(
          context: context,
          state: state,
          child: const ImportCompleteScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.home,
        name: 'home',
        pageBuilder: (context, state) => _slideFadePage(
          context: context,
          state: state,
          child: const HomeScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.gallery,
        name: 'gallery',
        pageBuilder: (context, state) => _slideFadePage(
          context: context,
          state: state,
          child: const GalleryScreen(),
        ),
      ),
      GoRoute(
        path: '/photo/:id',
        name: 'photoDetails',
        pageBuilder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return _slideFadePage(
            context: context,
            state: state,
            child: PhotoDetailsScreen(photoId: id),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.people,
        name: 'people',
        pageBuilder: (context, state) => _slideFadePage(
          context: context,
          state: state,
          child: const PeopleScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.aiProcessing,
        name: 'aiProcessing',
        pageBuilder: (context, state) {
          final selectedIds = state.extra is Set<String>
              ? state.extra as Set<String>
              : const <String>{};
          return _slideFadePage(
            context: context,
            state: state,
            child: ExplicitAiProcessingScreen(
              initialSelectedPhotoIds: selectedIds,
            ),
          );
        },
      ),
      GoRoute(
        path: '/people/unidentified',
        name: 'unidentifiedFaces',
        pageBuilder: (context, state) => _slideFadePage(
          context: context,
          state: state,
          child: const UnidentifiedFacesScreen(),
        ),
      ),
      GoRoute(
        path: '/people/review',
        name: 'faceReview',
        pageBuilder: (context, state) => _slideFadePage(
          context: context,
          state: state,
          child: FaceReviewScreen(
            initialPersonId: state.uri.queryParameters['personId'],
          ),
        ),
      ),
      GoRoute(
        path: '/people/name/:id',
        name: 'namePerson',
        pageBuilder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return _slideFadePage(
            context: context,
            state: state,
            child: NamePersonScreen(personId: id),
          );
        },
      ),
      GoRoute(
        path: '/people/merge',
        name: 'mergePeople',
        pageBuilder: (context, state) => _slideFadePage(
          context: context,
          state: state,
          child: MergePeopleScreen(
            preselectedPersonId: state.uri.queryParameters['preselect'],
          ),
        ),
      ),
      GoRoute(
        path: '/people/split/:id',
        name: 'splitPeople',
        pageBuilder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return _slideFadePage(
            context: context,
            state: state,
            child: SplitPeopleScreen(personId: id),
          );
        },
      ),
      GoRoute(
        path: '/people/split-complete',
        name: 'splitComplete',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? const {};
          return _slideFadePage(
            context: context,
            state: state,
            child: SplitCompleteScreen(
              newPersonId: (extra['newPersonId'] as String?) ?? '',
              sourceName: (extra['sourceName'] as String?) ?? 'Group',
              movedCount: (extra['movedCount'] as int?) ?? 0,
              previewPaths:
                  (extra['previewPaths'] as List<dynamic>?)?.cast<String?>() ??
                      const [],
            ),
          );
        },
      ),
      GoRoute(
        path: '/viewer',
        name: 'photoViewer',
        pageBuilder: (context, state) {
          final args = state.extra is AlbumPhotoViewerArgs
              ? state.extra as AlbumPhotoViewerArgs
              : const AlbumPhotoViewerArgs(
                  photos: [],
                  initialIndex: 0,
                  source: PhotoViewerSource.recentlyAdded,
                );
          return _slideFadePage(
            context: context,
            state: state,
            child: AlbumPhotoViewerScreen(
              photos: args.photos,
              initialIndex: args.initialIndex,
              source: args.source,
              personId: args.personId,
              albumTitle: args.albumTitle,
              searchParams: args.searchParams,
              originalImageLoaderOverride: args.originalImageLoaderOverride,
            ),
          );
        },
      ),
      GoRoute(
        path: '/people/album/:id/viewer',
        name: 'personAlbumViewer',
        pageBuilder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          final args = state.extra is AlbumPhotoViewerArgs
              ? state.extra as AlbumPhotoViewerArgs
              : AlbumPhotoViewerArgs(
                  photos: const [],
                  initialIndex: 0,
                  personId: id,
                );
          return _slideFadePage(
            context: context,
            state: state,
            child: AlbumPhotoViewerScreen(
              photos: args.photos,
              initialIndex: args.initialIndex,
              source: args.source,
              personId: args.personId ?? id,
              albumTitle: args.albumTitle,
              searchParams: args.searchParams,
              originalImageLoaderOverride: args.originalImageLoaderOverride,
            ),
          );
        },
      ),
      GoRoute(
        path: '/people/correct',
        name: 'correctPerson',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, String?>? ?? const {};
          return _slideFadePage(
            context: context,
            state: state,
            child: CorrectPersonScreen(
              photoId: extra['photoId'],
              personId: extra['personId'],
              faceId: extra['faceId'],
              suggestedPersonId: extra['suggestedPersonId'],
            ),
          );
        },
      ),
      GoRoute(
        path: '/people/album/:id',
        name: 'personAlbum',
        pageBuilder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return _slideFadePage(
            context: context,
            state: state,
            child: PersonAlbumScreen(
              personId: id,
              updatedStatus: state.uri.queryParameters['updated'],
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.search,
        name: 'search',
        pageBuilder: (context, state) => _slideFadePage(
          context: context,
          state: state,
          child: const SearchScreen(),
        ),
      ),
      GoRoute(
        path: '/search/suggestions',
        name: 'searchSuggestions',
        pageBuilder: (context, state) => _slideFadePage(
          context: context,
          state: state,
          child: SearchSuggestionsScreen(
            initialQuery: (state.extra as String?) ?? '',
          ),
        ),
      ),
      GoRoute(
        path: '/search/results',
        name: 'searchResults',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, String?>? ?? const {};
          return _slideFadePage(
            context: context,
            state: state,
            child: SearchResultsScreen(
              initialQuery: extra['query'] ?? '',
              personId: extra['personId'],
              monthYear: extra['monthYear'],
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.settings,
        name: 'settings',
        pageBuilder: (context, state) => _slideFadePage(
          context: context,
          state: state,
          child: const SettingsScreen(),
        ),
      ),
      GoRoute(
        path: '/settings/profile',
        name: 'profileSettings',
        pageBuilder: (context, state) => _slideFadePage(
          context: context,
          state: state,
          child: const ProfileSettingsScreen(),
        ),
      ),
      GoRoute(
        path: '/settings/privacy',
        name: 'privacySettings',
        pageBuilder: (context, state) => _slideFadePage(
          context: context,
          state: state,
          child: const PrivacySettingsScreen(),
        ),
      ),
      GoRoute(
        path: '/settings/appearance',
        name: 'appearanceSettings',
        pageBuilder: (context, state) => _slideFadePage(
          context: context,
          state: state,
          child: const AppearanceSettingsScreen(),
        ),
      ),
      GoRoute(
        path: '/settings/storage',
        name: 'storageSettings',
        pageBuilder: (context, state) => _slideFadePage(
          context: context,
          state: state,
          child: const StorageSettingsScreen(),
        ),
      ),
      GoRoute(
        path: '/settings/switch-profile',
        name: 'switchProfile',
        pageBuilder: (context, state) => _slideFadePage(
          context: context,
          state: state,
          child: const SwitchProfileScreen(),
        ),
      ),
      GoRoute(
        path: '/error/import',
        name: 'importError',
        pageBuilder: (context, state) => _slideFadePage(
          context: context,
          state: state,
          child: const ImportErrorScreen(),
        ),
      ),
      GoRoute(
        path: '/error/permission',
        name: 'permissionDenied',
        pageBuilder: (context, state) => _slideFadePage(
          context: context,
          state: state,
          child: const PermissionDeniedScreen(),
        ),
      ),
    ],
  );
});
