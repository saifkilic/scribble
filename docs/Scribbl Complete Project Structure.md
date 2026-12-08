# Scribbl: Complete Project Structure

*Document 1 of 3 | Digital Image Processing Course Project | Flutter + GetX*

**Tagline:** Scan it. Clean it. Play with it.

## 1. Project Overview

Scribbl is a private, offline mobile scanner built with Flutter and GetX. It cleans up paper and whiteboards, turns doodles into transparent stickers, tracks whiteboard changes over time, and exposes every processing stage so users (and graders) can see how it works.

### 1.1 Goals

- Demonstrate core digital image processing concepts on a real, usable mobile app.
- Work fully offline with no accounts, no cloud, and no watermarks.
- Produce measurable results (OCR error rate, detection rate, FPS) for the course report.
- Be fun enough to demo: stickers, time-machine playback, scores and badges.

### 1.2 Non-Goals

- Cloud sync, user accounts, or social features.
- Dewarping of curved book pages (stretch goal only).
- Competing commercially with CamScanner or Adobe Scan.

## 2. Feature Scope

| # | Feature | Mode | Priority |
| --- | --- | --- | --- |
| 1 | Core Scan Pipeline | Study | Must have |
| 2 | Doodle-to-Sticker | Create | Must have |
| 3 | Whiteboard Time Machine | Board | Must have |
| 4 | X-Ray Mode | All | Should have |
| 5 | Quality Score and Badges | All | Nice to have |

If time runs short, cut Feature 5 polish first, then Feature 4. Never cut Feature 1 or the evaluation work.

## 3. Technology Stack

| Concern | Choice | Reason |
| --- | --- | --- |
| Framework | Flutter (stable channel) | One codebase, strong camera and UI tooling |
| State, routing, DI | GetX | Single package for controllers, routes, bindings, and snackbars; low boilerplate |
| Image processing | OpenCV (native C++ via Dart FFI) | Pixel loops in Dart are too slow for live preview |
| Camera | camera plugin (CameraX under the hood on Android) | Frame stream access for live detection |
| OCR | Google ML Kit Text Recognition (on-device) | Offline and accurate |
| PDF | pdf package | Builds multi-page PDFs with invisible text layer |
| Local storage | Hive or Isar for metadata, app documents folder for images | Fast, offline, no server |
| Local key-value | GetStorage | Settings, XP, streaks |
| Prototyping | Python 3 + OpenCV + Jupyter | Tune algorithms before porting |

## 4. Repository Layout

Use a single monorepo with three top-level areas: the Flutter app, the Python prototypes, and the project documentation and evaluation material.

```
scribbl/
├── app/                      # Flutter application
├── prototypes/               # Python + OpenCV experiments
├── dataset/                  # Test images and ground truth
├── evaluation/               # Scripts and results for the report
├── docs/                     # Specs, report, slides, diagrams
├── .github/workflows/        # CI (analyze, test)
├── README.md
└── LICENSE
```

## 5. Flutter App Structure

The app uses a feature-first layout. Each feature owns its UI, controller, and binding. Shared logic lives under `core/`. GetX controllers never touch OpenCV directly; they call services, which call the native layer.

```
app/
├── android/                  # Android project + native CMake build
├── ios/                      # iOS project
├── native/                   # Shared C++ image-processing library
│   ├── CMakeLists.txt
│   ├── include/scribbl_cv.h
│   └── src/
│       ├── detect_page.cpp
│       ├── warp.cpp
│       ├── shadow_removal.cpp
│       ├── enhance.cpp
│       ├── sticker.cpp
│       ├── register_diff.cpp
│       └── quality.cpp
├── lib/
│   ├── main.dart
│   ├── app/
│   │   ├── app.dart                  # GetMaterialApp, theme, locale
│   │   ├── routes/
│   │   │   ├── app_pages.dart        # GetPage list
│   │   │   └── app_routes.dart       # Route name constants
│   │   └── bindings/
│   │       └── initial_binding.dart  # Global services
│   ├── core/
│   │   ├── ffi/
│   │   │   ├── scribbl_bindings.dart # Generated FFI bindings
│   │   │   └── cv_bridge.dart        # Safe wrapper, memory handling
│   │   ├── services/
│   │   │   ├── image_pipeline_service.dart
│   │   │   ├── ocr_service.dart
│   │   │   ├── pdf_service.dart
│   │   │   ├── storage_service.dart
│   │   │   ├── quality_service.dart
│   │   │   ├── permission_service.dart
│   │   │   └── isolate_pool.dart     # Background workers
│   │   ├── models/
│   │   │   ├── scan_model.dart
│   │   │   ├── pipeline_stage.dart
│   │   │   ├── quality_report.dart
│   │   │   ├── board_session.dart
│   │   │   └── badge_model.dart
│   │   ├── utils/
│   │   │   ├── image_utils.dart
│   │   │   ├── file_utils.dart
│   │   │   └── logger.dart
│   │   └── constants/
│   │       ├── app_constants.dart
│   │       └── pipeline_params.dart  # Thresholds, kernel sizes
│   ├── features/
│   │   ├── home/
│   │   ├── scan/                     # Feature 1 (Study)
│   │   │   ├── views/
│   │   │   ├── controllers/
│   │   │   ├── widgets/
│   │   │   └── bindings/
│   │   ├── sticker/                  # Feature 2 (Create)
│   │   ├── board/                    # Feature 3 (Board)
│   │   ├── xray/                     # Feature 4
│   │   ├── gallery/                  # Saved scans, export
│   │   ├── gamification/             # Feature 5: XP, streaks, badges
│   │   └── settings/
│   └── shared/
│       ├── widgets/                  # Buttons, cards, mascot, sliders
│       ├── theme/
│       │   ├── app_theme.dart
│       │   ├── colors.dart
│       │   └── typography.dart
│       └── animations/
├── assets/
│   ├── fonts/
│   ├── mascot/
│   ├── badges/
│   └── sample_images/
├── test/
│   ├── unit/
│   ├── widget/
│   └── golden/
├── integration_test/
└── pubspec.yaml
```

### 5.1 Layer Responsibilities

| Layer | Contains | May depend on |
| --- | --- | --- |
| View | Widgets, screens | Controller only |
| Controller (GetX) | Reactive state (Rx), UI logic, navigation | Services, models |
| Service | Business logic, orchestration, I/O | FFI bridge, storage, models |
| FFI bridge | Dart to C++ calls, memory management | Native library |
| Native (C++) | OpenCV algorithms | OpenCV only |

Dependencies only point downward. A view never calls a service directly, and a service never imports a controller.

## 6. Feature Module Breakdown

### 6.1 Scan (Study mode)

- **Views:** CameraScanView, CropAdjustView, EnhanceView, ScanResultView.
- **Controllers:** ScanController (camera, live detection state, auto-capture), EnhanceController (mode, sliders, preview).
- **Services used:** ImagePipelineService, OcrService, PdfService, QualityService.
- **Key state:** detected corners, stability counter, sharpness score, selected mode, captured pages list.

### 6.2 Sticker (Create mode)

- **Views:** StickerCaptureView, StickerEditView, StickerShareView.
- **Controller:** StickerController (threshold, feather radius, background preview, export).
- **Output:** transparent PNG, shared through the system share sheet.

### 6.3 Board (Whiteboard Time Machine)

- **Views:** BoardSessionsView, BoardCaptureView, TimelinePlayerView, DiffView.
- **Controllers:** BoardController (sessions, snapshots), TimelineController (playback, scrubber).
- **Data:** a BoardSession holds an ordered list of aligned snapshots and their diff masks.

### 6.4 X-Ray

- **View:** XRayView, a swipeable pager over the saved stages of any scan.
- **Controller:** XRayController.
- **Dependency:** every pipeline call must return a list of PipelineStage objects (image, title, one-line explanation).

### 6.5 Gamification

- **Controller:** GamificationController listens to scan events and awards XP, updates streaks, and unlocks badges.
- **Storage:** GetStorage for counters, Hive for badge history.

## 7. Native (C++) Library Structure

One shared C++ library compiled for Android (CMake and NDK) and iOS (static library or XCFramework). The Dart side only sees a small C API.

| Native function | Purpose |
| --- | --- |
| `detect_page(frame, out_corners, out_confidence)` | Fast detection on a downscaled frame |
| `warp_page(image, corners, out_image)` | Perspective correction at full resolution |
| `remove_shadow(image, out_image, out_bg_map)` | Background estimation and division |
| `enhance(image, mode, params, out_image)` | Document, Whiteboard, Handwriting filters |
| `extract_sticker(image, params, out_rgba)` | Mask creation and alpha output |
| `register_and_diff(base, new, out_aligned, out_diff)` | ORB, RANSAC, differencing |
| `quality_metrics(image, corners, out_metrics)` | Sharpness, lighting, skew |
| `free_buffer(ptr)` | Release native memory |

Rules: every allocation has a matching free, images cross the boundary as raw byte buffers with width, height and channel count, and no OpenCV types are exposed to Dart.

## 8. Data Models

| Model | Key fields |
| --- | --- |
| ScanModel | id, createdAt, mode, originalPath, processedPath, pageCount, ocrText, qualityReport |
| PipelineStage | name, imagePath, explanation, durationMs |
| QualityReport | sharpness, lighting, cornerConfidence, skew, totalScore |
| BoardSession | id, title, snapshots, createdAt |
| BoardSnapshot | id, imagePath, alignedPath, addedMaskPath, erasedMaskPath, timestamp |
| BadgeModel | id, name, description, iconAsset, unlockedAt |

## 9. Navigation and Routes

| Route | Screen | Binding |
| --- | --- | --- |
| `/home` | HomeView (three mode cards) | HomeBinding |
| `/scan` | CameraScanView | ScanBinding |
| `/scan/adjust` | CropAdjustView | ScanBinding |
| `/scan/result` | ScanResultView | ScanBinding |
| `/sticker` | StickerCaptureView | StickerBinding |
| `/board` | BoardSessionsView | BoardBinding |
| `/board/timeline` | TimelinePlayerView | BoardBinding |
| `/xray` | XRayView | XRayBinding |
| `/gallery` | GalleryView | GalleryBinding |
| `/badges` | BadgesView | GamificationBinding |
| `/settings` | SettingsView | SettingsBinding |

All routes live in `app_routes.dart` as constants. Controllers are created lazily by bindings and disposed when the route is removed.

## 10. Python Prototype Structure

```
prototypes/
├── 01_detect_and_warp.ipynb
├── 02_shadow_and_enhance.ipynb
├── 03_sticker.ipynb
├── 04_register_and_diff.ipynb
├── 05_quality_score.ipynb
├── scribbl_cv/                 # Pure Python reference implementation
│   ├── detect.py
│   ├── warp.py
│   ├── shadow.py
│   ├── enhance.py
│   ├── sticker.py
│   ├── register.py
│   └── quality.py
└── requirements.txt
```

The Python package is the reference. The C++ port must produce visually matching output on the same test images, and you can diff the two outputs as a correctness check.

## 11. Dataset and Evaluation Structure

```
dataset/
├── documents/       # 30+ printed and handwritten pages
│   ├── clean/
│   ├── shadowed/
│   ├── low_light/
│   └── cluttered_background/
├── whiteboards/     # 15+ boards, some with sequences
│   ├── single/
│   └── sequences/   # board_01/t0.jpg, t1.jpg, t2.jpg
├── doodles/         # 15+ drawings on varied paper
└── ground_truth/
    ├── corners.csv          # Hand-labeled page corners
    ├── transcripts/         # Typed text for OCR scoring
    └── board_changes/       # Hand-marked added/erased regions

evaluation/
├── ocr_error_rate.py
├── detection_rate.py
├── ablation_shadow.py
├── ablation_threshold.py
├── registration_accuracy.py
├── score_correlation.py
├── benchmark_fps.md
└── results/         # CSVs and charts used in the report
```

Target at least 60 labeled images total. Capture them with at least two phone models and varied lighting so results are credible.

## 12. Testing Structure

| Level | Tooling | What it covers |
| --- | --- | --- |
| Unit | flutter\_test | Controllers, score formula, XP and badge logic |
| Widget | flutter\_test | Key screens render and respond to state |
| Golden | golden\_toolkit | Theme and mascot states |
| Integration | integration\_test | Scan to PDF flow, sticker export |
| Native | GoogleTest | C++ functions on fixture images |
| Algorithm | Python scripts | Accuracy numbers for the report |

## 13. Naming and Code Conventions

- Files: `snake_case.dart`. Classes: `PascalCase`. Private members: leading underscore.
- Suffixes: `_view.dart`, `_controller.dart`, `_binding.dart`, `_service.dart`, `_model.dart`.
- Reactive variables use `.obs` and are named for the thing, not the type (`corners`, not `cornersRx`).
- No magic numbers: every threshold and kernel size lives in `pipeline_params.dart` and the matching C++ header.
- Lint with `flutter_lints` and fail CI on analyzer warnings.
- Commit messages: `feat:`, `fix:`, `docs:`, `test:`, `refactor:`.

## 14. Git Workflow

- `main` is always demo-ready.
- Branches per feature: `feat/scan-pipeline`, `feat/sticker`, `feat/board`, `feat/xray`, `feat/gamification`.
- Merge by pull request, even if you are working alone, so each feature has a reviewable history.
- Tag milestones: `v0.1-prototype`, `v0.5-core-pipeline`, `v1.0-demo`.

## 15. Deliverables Checklist

| Deliverable | Location | Status |
| --- | --- | --- |
| Working Flutter app (APK) | `app/` and release build | Pending |
| Python reference prototypes | `prototypes/` | Pending |
| Labeled dataset | `dataset/` | Pending |
| Evaluation scripts and results | `evaluation/` | Pending |
| Project report | `docs/report/` | Pending |
| Demo slides | `docs/slides/` | Pending |
| Demo video (backup) | `docs/demo/` | Pending |
| README with setup steps | root | Pending |

## 16. Roles (If Working in a Team)

| Role | Owns |
| --- | --- |
| Algorithm lead | Python prototypes, C++ port, evaluation |
| Mobile lead | Flutter UI, GetX controllers, FFI bridge |
| QA and data | Dataset collection, labeling, testing, report figures |

If working solo, follow the same split as a weekly rotation so no area is left to the last week.
