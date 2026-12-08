# Scribbl: Complete Project Architecture

*Document 3 of 3 | Digital Image Processing Course Project | Flutter + GetX*

This document covers the full system design: layers, data flow, state management with GetX, the native image-processing engine, performance and smooth-experience strategy, security and privacy, storage, error handling, observability, and release.

## 1. Architecture Goals

| Goal | What it means in practice |
| --- | --- |
| Smooth | UI stays at 60 FPS, live detection at 15+ FPS, no frozen screens |
| Private | All processing on device, no network permission needed for core use |
| Reliable | No crashes, no memory leaks, graceful handling of bad input |
| Maintainable | Clear layers, one place for each concern, easy to add features |
| Explainable | Every processing stage can be inspected (powers X-Ray Mode) |
| Testable | Each layer can be tested in isolation |

## 2. High-Level Architecture

Scribbl is a layered, offline-first app. The UI talks to GetX controllers, controllers talk to services, services talk to a native C++ OpenCV engine through FFI, and everything persists locally.

```
+-----------------------------------------------------------+
|                    PRESENTATION LAYER                     |
|   Flutter Views / Widgets / Animations / Theme            |
+-----------------------------+-----------------------------+
                              |  (observes Rx state, calls methods)
+-----------------------------v-----------------------------+
|                  STATE / LOGIC LAYER (GetX)               |
|   Controllers  |  Bindings  |  Routes  |  Middleware      |
+-----------------------------+-----------------------------+
                              |
+-----------------------------v-----------------------------+
|                       SERVICE LAYER                       |
| ImagePipeline | OCR | PDF | Storage | Quality | Permission |
+---------------+-------------+-----------------------------+
                |             |
+---------------v----+  +-----v-----------------------------+
|  FFI BRIDGE (Dart) |  |  PLATFORM / PLUGINS               |
|  Isolate pool,     |  |  Camera, ML Kit, Share, Files,    |
|  memory mgmt       |  |  Secure storage                   |
+---------------+----+  +-----------------------------------+
                |
+---------------v-----------------------------------------+
|        NATIVE ENGINE (C++ / OpenCV)                     |
|  detect | warp | shadow | enhance | sticker | register  |
+---------------+-----------------------------------------+
                |
+---------------v-----------------------------------------+
|                  LOCAL PERSISTENCE                      |
|  Hive/Isar (metadata) | GetStorage (settings) | Files   |
+---------------------------------------------------------+
```

### 2.1 Why These Choices

- **Flutter:** one codebase, GPU-rendered UI that suits animations (page curl, timeline playback).
- **GetX:** reactive state, dependency injection, and navigation in one lightweight package, which keeps controllers small and the code fast to write.
- **Native C++ via FFI:** OpenCV runs at native speed with zero-copy-style buffer passing, which is the only realistic way to hit real-time detection in Flutter.
- **Offline-first:** the privacy story and the reliability story are the same decision.

## 3. Layer Details

### 3.1 Presentation Layer

- Views are stateless where possible and rebuild only the parts that change using `Obx` or `GetBuilder` around small widgets.
- Heavy visuals (camera overlay, timeline) use `CustomPainter` and `RepaintBoundary` to isolate repaints.
- Images are decoded at display size (`cacheWidth`) to avoid memory spikes.
- A single theme file defines colors, fonts, spacing, and the mascot states so the look stays consistent.

### 3.2 State and Logic Layer (GetX)

| GetX concept | How Scribbl uses it |
| --- | --- |
| `GetxController` | One per screen or feature, holds Rx state and UI logic only |
| `GetxService` | Long-lived singletons: StorageService, GamificationService, SettingsService |
| `Bindings` | Each route declares its controllers with `Get.lazyPut`, so they are created on demand |
| `Get.put(permanent: true)` | Only for global services that must never be disposed |
| `GetMiddleware` | Route guards (for example, redirect to a permission screen if the camera is denied) |
| `Rx` types | `.obs` variables for corners, scores, progress, selected mode |
| `ever` / `debounce` / `interval` workers | React to state changes (for example, debounce slider changes before reprocessing) |

**Rules:**

1. Controllers never import OpenCV, FFI, or platform plugins. They call services.
2. Controllers dispose subscriptions and streams in `onClose`.
3. Only one controller owns the camera at a time.
4. State that outlives a screen lives in a service, not a controller.

### 3.3 Service Layer

| Service | Responsibility |
| --- | --- |
| ImagePipelineService | Orchestrates native calls, returns the result plus a list of PipelineStage entries |
| OcrService | Wraps ML Kit, returns text blocks with bounding boxes |
| PdfService | Builds multi-page searchable PDFs |
| StorageService | Saves and loads scans, sessions, thumbnails, with encryption if enabled |
| QualityService | Combines native metrics into the 0 to 100 score |
| GamificationService | XP, streaks, and badge rules |
| PermissionService | Camera and storage permission flow |
| IsolatePool | Runs heavy work off the UI thread |

Services are plain Dart classes with interfaces, so tests can swap in fakes.

### 3.4 FFI Bridge

- Dart passes image data as a raw pointer plus width, height, channels, and stride.
- The native function writes into a buffer that Dart allocated (or returns a native-owned buffer that Dart must free through `free_buffer`).
- A wrapper class owns each pointer and frees it in a `finally` block, so leaks cannot happen on error paths.
- Result structs are small and fixed (corners as eight floats, confidence as one float, metrics as a struct).

### 3.5 Native Engine (C++)

- Stateless pure functions, so they are thread-safe and easy to unit test.
- Each function has a "debug" variant or flag that returns intermediate images for X-Ray Mode.
- Parameters come from a single header shared with the Dart constants, so Python, C++, and Dart stay in sync.
- Compiled with optimization flags and NEON SIMD on ARM; OpenCV built with only the needed modules (core, imgproc, features2d, calib3d) to keep the APK small.

## 4. Key Data Flows

### 4.1 Live Detection (preview loop)

```
Camera frame (YUV)
   -> skip if previous frame still processing (backpressure)
   -> downscale to ~480 px (native)
   -> detect_page() in worker isolate
   -> corners + confidence
   -> ScanController updates Rx corners
   -> CustomPainter draws overlay
   -> stability counter increments if corners steady and sharp
   -> auto-capture triggered at N stable frames
```

### 4.2 Capture and Process

```
Trigger capture
   -> take full-resolution photo
   -> worker isolate: warp_page() at full-res
   -> remove_shadow() -> background map saved as stage
   -> enhance(mode) -> result
   -> quality_metrics() -> QualityReport
   -> save stages + result + thumbnail to local storage
   -> GamificationService awards XP and badges
   -> navigate to result screen
   -> OCR runs in background, PDF export is on demand
```

### 4.3 Whiteboard Time Machine

```
New snapshot -> warp + normalize
   -> register_and_diff(base, new) in worker isolate
   -> inlier check passes?  yes -> aligned image + added/erased masks
                            no  -> ask user to confirm corners, retry
   -> store snapshot + masks in BoardSession
   -> TimelineController plays frames with fading overlays
```

### 4.4 Sticker Export

```
Captured image -> warp + shadow removal
   -> extract_sticker() -> RGBA bitmap
   -> user adjusts threshold/feather (debounced reprocess on a small preview)
   -> final full-res render
   -> save PNG with alpha -> system share sheet
```

## 5. Smooth Experience and Performance Strategy

This is the section that makes the app feel fast.

### 5.1 Threading Model

| Thread | Work |
| --- | --- |
| UI isolate | Rendering, input, light state updates only |
| Worker isolate pool (2 workers) | All FFI calls, image encode/decode, PDF building |
| Platform thread | Camera and ML Kit callbacks |

Never call a native image function on the UI isolate. Use `Isolate.run` or a long-lived worker with message passing, and send large buffers using `TransferableTypedData` to avoid copies.

### 5.2 Techniques

| Technique | Benefit |
| --- | --- |
| Process small, finish large | Detection on 480 px frames, final output only once at full resolution |
| Frame skipping and backpressure | Drop frames while the worker is busy, so latency never builds up |
| Detect every 2nd or 3rd frame | Keeps CPU and heat low, interpolate the overlay between detections |
| Corner smoothing | Exponential moving average on corners to stop overlay jitter |
| Progressive results | Show the cheap result (warped image) instantly, refine in the background |
| Preview-resolution sliders | Slider changes reprocess a 720 px copy, full-res only on save |
| Caching | Cache the background map and intermediates so mode switches do not recompute shadow removal |
| Lazy GetX controllers | Created when a route opens, disposed when it closes |
| Thumbnail generation | Gallery uses small thumbnails, never full images |
| Image memory discipline | Release large buffers immediately, limit decoded images in memory |
| Pre-warming | Initialize the isolate pool and native library at app start behind the splash screen |
| Skeleton and shimmer UI | Perceived speed while work completes |
| Animations on the GPU | Use transforms and opacity, not layout changes |
| Release builds only for benchmarks | Profile mode on a real device, never judge speed in debug |

### 5.3 Performance Budgets

| Item | Budget |
| --- | --- |
| Cold start to camera | Under 2 seconds |
| Live detection | 15+ FPS, under 60 ms per frame |
| Capture to result | Under 2 seconds |
| Sticker slider response | Under 150 ms |
| Time Machine alignment | Under 3 seconds |
| Gallery scroll | 60 FPS with 500 items |
| APK size | Under 60 MB (use ABI splits) |
| RAM during scan | Under 300 MB |

### 5.4 Battery and Thermal Care

- Pause detection when the app is backgrounded or the screen is off.
- Lower the detection rate if the device reports thermal pressure or battery saver.
- Release the camera as soon as the user leaves the scan screen.

### 5.5 Device Adaptation

On first launch, run a quick benchmark. Low-end phones get a lower preview resolution and detection every third frame; high-end phones get higher resolution and every second frame. Store the profile in settings.

## 6. Security and Privacy Architecture

Scribbl handles photos of documents, IDs, notes, and whiteboards, which are sensitive by nature. The design is privacy-by-default.

### 6.1 Threat Model

| Threat | Example | Control |
| --- | --- | --- |
| Data leaves the device | Cloud upload, analytics, ad SDKs | No network code in the core app, no third-party analytics or ads |
| Another app reads scans | File access on shared storage | Store in the app's private directory, never in the public gallery by default |
| Lost or stolen phone | Someone opens the app | Optional app lock with biometrics, encrypted storage |
| Malicious input file | Corrupted image crashes native code | Input validation and bounds checks, fuzz tests |
| Memory exposure | Sensitive buffers linger | Zero and free native buffers after use |
| Tampered APK | Repackaged app with malware | Release signing, code obfuscation, integrity checks |
| Leaky metadata | GPS in EXIF shared with a sticker | Strip EXIF on every export |
| Dependency compromise | Malicious package update | Pin versions, audit dependencies, minimal plugin set |
| Screenshot or recents leak | Task switcher shows a scan | Secure flag and blur overlay on sensitive screens |

### 6.2 Data Privacy Rules

1. **Offline by design:** the app works with no network. On Android, do not declare the INTERNET permission in the release manifest unless a feature truly needs it (this is also a strong demo claim you can verify).
2. **No accounts, no tracking, no telemetry.** Crash logs stay on the device and are exportable manually.
3. **Private storage:** scans live in the app-private documents directory. Exporting to the gallery or sharing is always an explicit user action.
4. **Minimal permissions:** camera only. Storage permission is requested only if the user chooses to save to the public gallery (or use the system share sheet and scoped storage to avoid it).
5. **EXIF stripping:** exported PDFs and PNGs contain no location or device metadata.
6. **Easy deletion:** one tap deletes a scan, a session, or everything, and deletion overwrites file contents before unlinking where the platform allows.

### 6.3 Encryption and Secure Storage

| Item | Approach |
| --- | --- |
| Scan files and database | Optional encryption at rest: Hive supports AES encrypted boxes, and files can be encrypted with AES-256-GCM |
| Encryption key | Generated on first use, stored in the platform keystore (Android Keystore, iOS Keychain) through `flutter_secure_storage` |
| App lock | `local_auth` for fingerprint or face unlock, with fallback to the device PIN |
| Auto-lock | Lock after a configurable timeout in the background |
| Key rotation | Re-encrypt on password or lock changes if you add a custom passphrase option |

### 6.4 Native Code Safety

- Validate dimensions, channel counts, and buffer sizes before every native call; reject anything over a sane limit (for example, 100 megapixels).
- Bounds-check all array access, prefer `cv::Mat` and `std::vector` over raw pointers, and enable compiler hardening flags (stack protector, fortify source).
- Catch all C++ exceptions at the FFI boundary and return error codes, because an uncaught exception would crash the app.
- Run native unit tests under AddressSanitizer and fuzz inputs with malformed images.

### 6.5 App Hardening

- Sign release builds with a protected keystore.
- Enable code shrinking and obfuscation: `flutter build apk --obfuscate --split-debug-info=...`.
- Disable debug logging in release builds and never log file paths or OCR text.
- Set `android:allowBackup="false"` (or exclude scan folders) so scans do not leak into cloud backups.
- Use `FLAG_SECURE` on sensitive screens to block screenshots and hide the preview in the app switcher when app lock is enabled.
- Clear temporary files on app start and exit.

### 6.6 Privacy Features That Also Look Good in a Demo

- A "Privacy" screen listing exactly what the app can and cannot do (no network, no accounts, no analytics).
- Airplane-mode demo: run the entire flow with no connection.
- Optional **Redact tool**: blur faces or text regions before export (reuses existing filters).

## 7. Storage Architecture

```
<app private dir>/
├── scans/
│   └── <scanId>/
│       ├── original.jpg
│       ├── processed.jpg
│       ├── thumb.jpg
│       └── stages/        # X-Ray images (edges, warp, shadow map...)
├── boards/
│   └── <sessionId>/
│       ├── snap_0.jpg ... snap_n.jpg
│       └── masks/
├── stickers/
├── exports/            # Temporary PDFs and PNGs for sharing (auto-cleaned)
└── db/                 # Hive or Isar boxes (metadata, badges)
```

| Concern | Decision |
| --- | --- |
| Metadata | Hive or Isar (fast, offline, supports encryption) |
| Settings, XP, streaks | GetStorage |
| Images | Files on disk, only paths in the database |
| Stage images | Saved as lower-quality JPEG or PNG, deleted on request to save space |
| Cleanup policy | Temp exports deleted after sharing, stage images optional |
| Migrations | Version number in the database, migration functions when models change |

## 8. Error Handling and Resilience

| Failure | Behavior |
| --- | --- |
| Camera permission denied | Friendly screen explaining why, button to open settings |
| Page not detected | Hint ("try a darker surface"), allow manual corner placement |
| Native call fails | Error code surfaced to the service, user sees a retry option, nothing crashes |
| Out of memory | Downscale and retry once, then show a message |
| Registration fails | Ask the user to confirm corners or retake |
| Low storage | Warn before saving, offer to delete stage images |
| Isolate crash | Restart the worker and keep the UI alive |
| App killed mid-scan | Autosave drafts so the scan can resume |

Use a typed `Result` object (success or failure with a reason) between services and controllers instead of throwing exceptions across layers. A global error handler catches anything else, writes it to a local log, and shows a polite message.

## 9. Observability (Local Only)

- A debug overlay shows FPS, per-stage milliseconds, and memory use (enabled in settings for the demo and report).
- A local ring-buffer log keeps the last 500 entries, with no sensitive data in it.
- Benchmark mode runs the pipeline on bundled sample images and writes timings to a file, which feeds the evaluation tables.

## 10. Testing Architecture

| Layer | Test type | Examples |
| --- | --- | --- |
| Native | GoogleTest, sanitizers, fuzzing | Corners on fixture images, malformed input rejected |
| FFI bridge | Dart integration tests | No leaks across 1000 calls |
| Services | Unit tests with fakes | Score formula, XP rules, PDF page count |
| Controllers | Unit tests with GetX test mode | State transitions, debounce behavior |
| Views | Widget and golden tests | Mascot states, empty states |
| End to end | integration\_test | Scan to PDF, sticker export, Time Machine flow |
| Security | Manual checklist | No network calls, no EXIF in exports, lock works |
| Performance | Profile mode on device | FPS and latency against the budgets in section 5.3 |

## 11. Build, CI, and Release

- **CI (GitHub Actions):** run `flutter analyze`, unit tests, and native tests on every pull request.
- **Build flavors:** `dev` (debug overlay, verbose logs) and `release` (obfuscated, no logs, no INTERNET permission).
- **ABI splits:** build per architecture (arm64-v8a, armeabi-v7a) to keep APK size down.
- **Versioning:** semantic versions tied to Git tags.
- **Release checklist:** signed build, clean install test, airplane-mode test, permissions audit, size check, second-device test.

## 12. Scalability and Future Extensions

The architecture leaves clean seams for later features without rewrites:

| Future idea | Where it plugs in |
| --- | --- |
| Page dewarping for curved books | New native function, new stage in ImagePipelineService |
| ML-based page detection (TFLite) | Alternative implementation behind the same `detect_page` interface |
| Handwriting vs printed separation | New native function plus a Create mode option |
| Optional encrypted cloud backup | New service behind a feature flag, off by default, user-held keys |
| Desktop or tablet layout | Responsive views, controllers unchanged |

## 13. Architecture Decision Summary

| Decision | Choice | Main reason |
| --- | --- | --- |
| UI framework | Flutter | Single codebase, smooth animation |
| State management | GetX | Minimal boilerplate, built-in DI and routing |
| Image engine | C++ OpenCV via FFI | Real-time speed |
| Concurrency | Worker isolates with backpressure | Keeps UI at 60 FPS |
| Storage | Hive or Isar plus private files | Fast, offline, encryptable |
| OCR | ML Kit on-device | Accurate and private |
| Network | None in release | Privacy guarantee and simple threat model |
| Security | Private storage, optional encryption and biometric lock, EXIF stripping, obfuscated signed builds | Documents are sensitive |
| Explainability | Every stage returns its intermediates | Powers X-Ray Mode and the report |
