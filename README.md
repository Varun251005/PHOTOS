# Pixora

**Pixora** is a privacy-first, on-device AI photo organizer built with Flutter and an offline Python AI evaluation engine. All face detection, face alignment, embedding generation, and People album organization run locally on the user's device with zero cloud uploads.

---

## Core Features

- **On-Device Photo Import & Deduplication:** Import photos from the device gallery or local files/folders, generate local thumbnails, and store photo metadata in SQLite via Drift.
- **On-Device Face Detection & Embeddings (ONNX Runtime):**
  - **SCRFD (`scrfd_10g.onnx`)** detects faces and 5-point facial landmarks.
  - **ArcFace (`arcface_w600k_r50.onnx`)** computes 512-dimensional unit L2-normalized embeddings from 112×112 similarity-aligned crops.
  - Sequential background isolate execution (`PersistentAiWorker`) with cooperative cancellation and per-photo state recovery (`PhotoAiStates`).
- **Calibrated Identity Matching & Review Workflow:**
  - `CosineIdentityMatcher` compares query embeddings against confirmed `People` centroids while separating candidate scoring, suggestion eligibility (`suggestionSimilarityThreshold`), and automatic confirmation (`allowAutoConfirm`, `autoConfirmSimilarityThreshold`, `autoConfirmMargin`).
  - **Review Queue (`Who's this?` / `Meet a familiar face`):** Separates suggested matches, unidentified faces, and processing failures, with support for confirming (`user_confirmed`), reassigning, marking as unidentified, dismissing, and viewing full-photo context.
  - Production thresholds and `commercialLicenseVerified` remain conservatively disabled (`null` / `false`) until an external 50+ identity calibration dataset is evaluated.
- **Shared Full-Screen Photo Viewer:** Unified swipeable photo viewer across **People albums**, **Recently Added**, and **Search**, with pinch-to-zoom, pan, double-tap zoom reset, position indicator, favorites, and separate **Remove from Pixora** vs. **Delete original from device** actions.
- **Global Typography & Theme:** Pixora yellow/cream palette (`#FFC801`, `#FFFDF6`, `#FFF1B8`) with bundled **JetBrains Mono** typography across light and dark themes.

---

## App Screens & User Flow

| Welcome | Photo Access | Photos |
| :---: | :---: | :---: |
| <img src="docs/screenshots/01_personalized_welcome.jpg" width="210" alt="Welcome Screen" /> | <img src="docs/screenshots/02_photo_permission.jpg" width="210" alt="Photo Access Screen" /> | <img src="docs/screenshots/03_home_photos.jpg" width="210" alt="Photos Screen" /> |

| People | Search | Settings |
| :---: | :---: | :---: |
| <img src="docs/screenshots/04_people.jpg" width="210" alt="People Screen" /> | <img src="docs/screenshots/05_search.jpg" width="210" alt="Search Screen" /> | <img src="docs/screenshots/06_settings.jpg" width="210" alt="Settings Screen" /> |

1. **Splash & Onboarding**
   - `SplashScreen` (`/`) — App launch screen and initial profile/onboarding check.
   - `OnboardingScreen` (`/onboarding`) — Multi-step privacy-first introduction to on-device photo organization.
2. **Welcome & Local Profile**
   - `WelcomeScreen` (`/welcome`) — Entry screen inviting users to create a local profile or get started.
   - `ProfileCreationScreen` (`/profile/create`) — Local name and date-of-birth profile setup.
   - `PersonalizedWelcomeScreen` (`/welcome/personalized`) — Personalized greeting before entering the library.
3. **Home, Gallery & Photo Viewer**
   - `HomeScreen` (`/home`) — Dashboard with import status, People summary, **A little trip back**, and **Recently added** strip.
   - `GalleryScreen` (`/gallery`) — Full local photo grid with `All photos`, `Favorites`, and `Albums` filters plus multi-select management.
   - `AlbumPhotoViewerScreen` (`/viewer`, `/people/album/:id/viewer`) — Full-screen swipeable viewer with pinch-to-zoom, pan, zoom reset, favorites, and safe Pixora-only vs. device-original deletion.
   - `PhotoDetailsScreen` (`/photo/:id`) — Individual photo metadata and detected face/person tags.
4. **Photo Import & On-Device AI**
   - `ImportSourceScreen` (`/import/source`), `PhotoPermissionScreen` (`/import/permission`), `PhotoSelectionScreen` (`/import/select`) — Gallery/folder photo selection.
   - `AiProcessingScreen` (`/import/processing`) & `ImportCompleteScreen` (`/import/complete`) — Local thumbnail ingestion, scoped on-device AI scan, and import summary.
   - `ExplicitAiProcessingScreen` (`/people/ai-process`) — Manual batch AI processing & ONNX model provisioning status.
5. **People & Face Review**
   - `PeopleScreen` (`/people`) — Confirmed People profiles and pending review banner.
   - `PersonAlbumScreen` (`/people/album/:id`) — Confirmed photos for a person with multi-select removal and viewer launch.
   - `UnidentifiedFacesScreen` (`/people/unidentified`) — Review queue separated into **Suggested matches**, **Unidentified faces**, and **Processing failures**.
   - `FaceReviewScreen` (`/people/review`) — Step-by-step confirmation (`Is this <Name>?`), full-photo context toggle, `Mark as unidentified`, and `Dismiss face`.
   - `CorrectPersonScreen`, `NamePersonScreen`, `MergePeopleScreen`, `SplitPeopleScreen`, `SplitCompleteScreen` — Reassignment, naming, merging, and splitting workflows.
6. **Search**
   - `SearchScreen` (`/search`), `SearchSuggestionsScreen` (`/search/suggestions`), `SearchResultsScreen` (`/search/results`) — Local search by name, person, month/year, and source with integrated full-screen viewer.
7. **Settings**
   - `SettingsScreen` (`/settings`), `ProfileSettingsScreen`, `SwitchProfileScreen`, `AppearanceSettingsScreen` (light/dark mode), `PrivacySettingsScreen`, `StorageSettingsScreen`.

---

## Repository Structure

```text
PHOTO/
├── mobile/          # Flutter mobile application (Drift SQLite, Riverpod, GoRouter, flutter_onnxruntime)
│   ├── lib/
│   │   ├── core/        # Database schema/migrations, theme, constants, utilities
│   │   ├── features/    # face_recognition, gallery, people, photo_import, search, settings, profile, onboarding
│   │   ├── routing/     # GoRouter routes & profile guards
│   │   └── shared/      # Reusable UI components & local/photo media widgets
│   ├── assets/      # Bundled JetBrains Mono fonts & image assets
│   └── test/        # Unit, widget, and end-to-end integration tests
└── ai-engine/       # Python ONNX validation, alignment, clustering, and calibration evaluation suite
    ├── src/
    └── tests/
```

---

## Development & Verification

### Mobile App (`/home/jod/projects/PHOTO/mobile`)

```bash
flutter analyze
flutter test -r expanded
flutter build apk --debug --target-platform android-arm64
```

**Developer debug threshold overrides (debug builds only):**

```bash
flutter build apk --debug --target-platform android-arm64 \
  --dart-define=PIXORA_DEBUG_SUGGESTION_THRESHOLD=<value>
```

> **Note:** ONNX model weights (`scrfd_10g.onnx`, `arcface_w600k_r50.onnx`) are intentionally excluded from APK bundling and Git history; in developer evaluations they are provisioned locally to the app support `pixora_models/` directory.

### AI Engine (`/home/jod/projects/PHOTO/ai-engine`)

```bash
.venv/bin/python -m unittest discover -s tests -v
```
