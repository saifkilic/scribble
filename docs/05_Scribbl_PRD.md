# Scribbl: Product Requirements Document (PRD)

| Field | Value |
|---|---|
| Product | Scribbl |
| Tagline | Scan it. Clean it. Play with it. |
| Platform | Android first (Flutter + GetX), iOS-ready |
| Context | Digital Image Processing course project, built as a real mobile app |
| Version | 1.0 (MVP) |
| Status | Draft for build |
| Related docs | 01 Project Structure, 02 Project Execution, 03 Project Architecture, 04 Design Prompt Pack |

---

## 1. Summary

Scribbl is a private, offline mobile scanner that does more than capture pages. It flattens and cleans paper and whiteboards, turns doodles into transparent stickers, replays how a whiteboard changes over time, and lets users see every image-processing step through X-Ray Mode. A quality score and light gamification make scanning feel rewarding instead of chore-like.

The product has two jobs at once: be a genuinely useful everyday tool, and be a clear, measurable demonstration of digital image processing concepts for a university course.

## 2. Problem Statement

1. **Existing scanners feel heavy and untrustworthy.** Popular apps push subscriptions, watermarks, cloud accounts, and in some cases have had privacy and security issues. Users scanning IDs, notes, and receipts want their data to stay on the phone.
2. **Whiteboards and handwriting are poorly served.** Most scanners are tuned for printed paper. Glare, faint marker colors, and uneven lighting give weak results.
3. **Scanning is boring and opaque.** Users get a filtered image with no sense of what happened or whether the result is good.
4. **Students lack a tool that fits how they actually capture information:** lecture whiteboards that evolve, handwritten notes, and quick sketches.

## 3. Vision and Goals

**Vision:** the friendliest, most private way to turn the physical world into clean digital pages.

### 3.1 Product Goals

| ID | Goal |
|---|---|
| G1 | Produce clean, flat, shadow-free scans from a single tap on the common case |
| G2 | Work entirely offline with no account, no cloud, no tracking |
| G3 | Offer creative outputs (stickers, whiteboard timeline) that existing scanners lack |
| G4 | Make quality visible and fun through scores, X-Ray Mode, and badges |
| G5 | Provide quantitative evidence that each processing step improves results |

### 3.2 Non-Goals (v1.0)

- Cloud sync, accounts, collaboration, or social sharing feeds.
- Curved book-page dewarping.
- Handwriting recognition beyond what on-device OCR already supports.
- Desktop or web versions.
- Monetization (no ads, subscriptions, or in-app purchases).
- Business document workflows (e-signatures, forms, templates).

## 4. Target Users and Personas

### Persona 1: Ayesha, the university student (primary)
- 20, takes lecture notes by hand, photographs whiteboards, shares notes with classmates on WhatsApp.
- **Needs:** fast clean scans, readable whiteboard photos, searchable notes, free with no watermark.
- **Pain:** shadows from her phone, glare on boards, blurry photos, apps that demand sign-up.

### Persona 2: Bilal, the young professional (secondary)
- 27, scans receipts, contracts, and ID copies, cares about privacy.
- **Needs:** multi-page PDFs, offline operation, app lock, no data leaving the phone.
- **Pain:** distrust of cloud scanners, subscription pressure.

### Persona 3: Sara, the creator (secondary)
- 18, draws on paper and wants to share her art as stickers.
- **Needs:** clean cutouts, transparent PNGs, fun interface.
- **Pain:** removing backgrounds takes multiple apps and uploads.

### Persona 4: Dr. Khan, the course instructor / evaluator (stakeholder)
- Evaluates DIP concepts, correctness, and measurable results.
- **Needs:** visible algorithms, quantitative evaluation, working demo.

## 5. User Stories

### 5.1 Study (scan)
- As a student, I want the app to find the page automatically so I don't have to crop manually.
- As a student, I want shadows removed so my notes are readable.
- As a student, I want to choose Document, Whiteboard, Handwriting, or Color enhancement.
- As a user, I want to combine multiple pages into one searchable PDF.
- As a user, I want to copy the text from my scan.

### 5.2 Create (sticker)
- As a creator, I want to turn a drawing on paper into a transparent sticker in a few taps.
- As a creator, I want to adjust how much of the background is removed and how soft the edges are.
- As a creator, I want to share the sticker directly into chat apps.

### 5.3 Board (time machine)
- As a student, I want to scan the same whiteboard multiple times and see what was added or erased.
- As a student, I want to replay the board's progress like a timeline.
- As a user, I want to correct alignment manually when automatic alignment fails.

### 5.4 Understanding and fun
- As a curious user, I want to see how my scan was processed, step by step.
- As a user, I want a quality score and tips so I can improve my next scan.
- As a user, I want streaks and badges that reward good scanning habits without getting in my way.

### 5.5 Privacy
- As a privacy-conscious user, I want assurance that nothing leaves my phone.
- As a user, I want to lock the app and delete my data easily.

## 6. Scope and Release Plan

| Release | Contents |
|---|---|
| **MVP (v1.0)** | F1 Core Scan, F2 Sticker, F3 Board, F4 X-Ray, F5 Quality Score, Library, Settings, Onboarding, offline and privacy guarantees |
| **v1.1** | Badges and streak polish, app lock, Privacy screen, dark mode, export as video or GIF |
| **v1.2 (stretch)** | Glare Hunter overlay, signature extraction, ID card mode, redact tool |
| **Future** | Page dewarping, handwriting vs printed separation, optional encrypted backup, tablet layout, iOS release |

Cut order if time runs short: badge polish, then animations, then X-Ray polish. Never cut the core pipeline or the evaluation.

## 7. Functional Requirements

Priority key: **P0** must have, **P1** should have, **P2** nice to have.

### 7.1 F1: Core Scan Pipeline

| ID | Requirement | Priority |
|---|---|---|
| F1.1 | App opens directly to a live camera preview on launch (after first-run onboarding) | P0 |
| F1.2 | Detect a document or whiteboard in the live preview and draw a quadrilateral overlay in real time | P0 |
| F1.3 | Auto-capture when corners are stable for N frames and sharpness exceeds a threshold; manual shutter always available | P0 |
| F1.4 | Perspective-correct the page to a flat rectangle at full resolution | P0 |
| F1.5 | Remove shadows and uneven lighting using background estimation | P0 |
| F1.6 | Provide four enhancement modes: Document, Whiteboard, Handwriting, Color | P0 |
| F1.7 | Show a before/after comparison with a swipe divider | P0 |
| F1.8 | Allow manual corner adjustment with a magnifier loupe; skip this step when detection confidence is high | P0 |
| F1.9 | Deskew rotated pages automatically | P1 |
| F1.10 | Support multi-page scans with reorder, delete, and add-page | P0 |
| F1.11 | Run on-device OCR and embed an invisible text layer in exported PDFs | P0 |
| F1.12 | Export as searchable PDF, JPG images, or copied text | P0 |
| F1.13 | Import existing photos from the gallery and run the same pipeline | P1 |
| F1.14 | Fallback to Hough-line detection when contour detection fails | P1 |
| F1.15 | Show live guidance (searching, move closer, hold steady, low light, glare) | P1 |

### 7.2 F2: Doodle-to-Sticker

| ID | Requirement | Priority |
|---|---|---|
| F2.1 | Create mode captures a drawing on paper and extracts the drawing with a transparent background | P0 |
| F2.2 | Provide Cutoff (threshold) and Softness (edge feather) sliders with live preview under 150 ms | P0 |
| F2.3 | Provide Ink only and Keep colors options | P0 |
| F2.4 | Remove small specks via connected-component filtering | P0 |
| F2.5 | Show the result over a checkerboard, a solid color, or a chat-bubble preview | P1 |
| F2.6 | Offer erase and restore brushes for manual mask touch-up | P2 |
| F2.7 | Export a transparent PNG with a tight crop and padding, and share via the system share sheet | P0 |
| F2.8 | Strip metadata from the exported PNG | P0 |

### 7.3 F3: Whiteboard Time Machine

| ID | Requirement | Priority |
|---|---|---|
| F3.1 | Users can create a Board session and add multiple snapshots over time | P0 |
| F3.2 | Show a ghost overlay of the previous snapshot in the camera to help alignment | P1 |
| F3.3 | Align each new snapshot to the base using feature matching and a robust homography | P0 |
| F3.4 | Normalize lighting before comparing, so lighting changes are not flagged as content changes | P0 |
| F3.5 | Highlight additions (green, plus icon) and erasures (red, minus icon) | P0 |
| F3.6 | If alignment fails (too few matches), prompt the user to confirm corners manually | P0 |
| F3.7 | Play an animated timeline with a scrubber, play/pause, and speed control | P0 |
| F3.8 | Display counts of added and erased regions per step | P1 |
| F3.9 | Export the timeline as video or GIF | P2 |

### 7.4 F4: X-Ray Mode

| ID | Requirement | Priority |
|---|---|---|
| F4.1 | Every scan stores its intermediate images (edges, contours, corners, warped, shadow map, final) | P0 |
| F4.2 | A swipeable viewer shows each stage with a one-line plain-language caption, the technique name, and processing time | P0 |
| F4.3 | Offer an animated playback that morphs between stages | P1 |
| F4.4 | Let users delete stage images to save storage | P1 |
| F4.5 | X-Ray works for Study, Create, and Board outputs | P1 |

### 7.5 F5: Quality Score and Gamification

| ID | Requirement | Priority |
|---|---|---|
| F5.1 | Compute a 0 to 100 score per scan: 40% sharpness, 30% lighting evenness, 20% corner confidence, 10% skew | P0 |
| F5.2 | Show a score breakdown with one actionable tip for the weakest metric | P0 |
| F5.3 | Show a live quality meter in the camera view | P1 |
| F5.4 | Award XP per scan, scaled by quality score | P1 |
| F5.5 | Track daily streaks | P2 |
| F5.6 | Unlock badges (for example Steady Hands, Shadow Slayer, Glare Dodger, Doodle Master) | P2 |
| F5.7 | A mascot (Squig) reacts to score ranges: happy 90+, neutral 50 to 89, grumpy below 50 | P2 |
| F5.8 | Gamification never blocks or delays the core scan flow; overlays dismiss automatically | P0 |

### 7.6 Library and Settings

| ID | Requirement | Priority |
|---|---|---|
| L1 | Library grid of all scans, stickers, and boards, with filters and date sections | P0 |
| L2 | Search through scanned text (OCR) | P1 |
| L3 | Multi-select to share, merge, or delete | P1 |
| L4 | Scan detail view with Scan, Text, and Info tabs | P0 |
| L5 | Rename scans, with smart default names (for example "Notes, 2 Nov") | P1 |
| S1 | Settings for default mode, auto-capture sensitivity, save quality, haptics, and sound | P1 |
| S2 | Storage usage display and clear-temporary-files action | P1 |
| S3 | "Delete everything" with confirmation | P0 |
| S4 | Optional performance overlay (FPS, per-stage times) for demos | P1 |

### 7.7 Privacy and Security

| ID | Requirement | Priority |
|---|---|---|
| P1 | The release build needs no internet permission and makes no network calls | P0 |
| P2 | No accounts, analytics, ads, or third-party tracking SDKs | P0 |
| P3 | Scans stored in app-private storage; saving to the public gallery or sharing is an explicit user action | P0 |
| P4 | Strip EXIF and location data from all exports by default | P0 |
| P5 | Optional app lock using biometrics with device PIN fallback, plus auto-lock timeout | P1 |
| P6 | Optional encryption at rest for scan files and metadata, with the key held in the platform keystore | P1 |
| P7 | Block screenshots and hide previews in the app switcher on sensitive screens when app lock is on | P2 |
| P8 | Release builds are signed and obfuscated, with debug logging disabled and no OCR text or paths logged | P0 |
| P9 | A dedicated Privacy screen explains exactly what the app does and does not do | P1 |

### 7.8 Onboarding and First Run

| ID | Requirement | Priority |
|---|---|---|
| O1 | Splash screen under one second, with the app warming up in the background | P0 |
| O2 | Three skippable onboarding cards on first launch | P1 |
| O3 | Camera permission priming screen with a "not now, import from gallery" alternative | P0 |
| O4 | Coach mark on the shutter at first use | P2 |
| O5 | After first launch, the app opens straight to the camera in the last-used mode | P0 |

## 8. Non-Functional Requirements

### 8.1 Performance

| Metric | Target |
|---|---|
| Cold start to camera | Under 2 seconds |
| Live detection | 15 FPS or higher, under 60 ms per frame on a mid-range phone |
| Capture to cleaned result | Under 2 seconds |
| Sticker slider response | Under 150 ms |
| Board alignment | Under 3 seconds |
| Gallery scroll | 60 FPS with 500 items |
| Memory during scan | Under 300 MB, no growth across 100 captures |
| APK size | Under 60 MB with ABI splits |

### 8.2 Accuracy

| Metric | Target |
|---|---|
| Page detection success on the labeled test set | 85% or higher |
| OCR character error rate | Measurably lower on processed output than on raw photos |
| Board change detection overlap (IoU) with hand-marked changes | 0.6 or higher |
| Quality Score correlation with OCR accuracy | Positive and statistically meaningful (reported in the evaluation) |

### 8.3 Reliability

- No crashes across the full demo script, run ten times consecutively.
- Native failures return errors and never crash the app.
- Interrupted scans are recoverable from an autosaved draft.

### 8.4 Usability and Accessibility

- A first scan is achievable in under 10 seconds from launch with no instructions.
- Touch targets at least 48 dp, with text contrast meeting WCAG AA.
- Status is never conveyed by color alone (icons and patterns accompany green and red).
- Dark mode support in v1.1.

### 8.5 Compatibility

- Android 8.0 (API 26) or higher, ARM64 first with ARMv7 support if size allows.
- Tested on at least two physical devices, including one low or mid-range phone.
- Portrait orientation for v1.0.

### 8.6 Maintainability

- Layered architecture (View, GetX Controller, Service, FFI bridge, native engine).
- Python reference implementation and C++ port must produce visually matching output.
- Thresholds and parameters live in one shared constants file.

## 9. Key User Flows

1. **First launch:** Splash, Onboarding (3 cards), Permission priming, Camera with coach mark.
2. **Quick scan:** Camera, auto-capture, Result (before/after, score), Save or Add page, Export sheet.
3. **Sticker:** Camera (Create), capture, Sticker editor, Sticker result, Share.
4. **Board session:** Camera (Board) with ghost overlay, capture, Alignment confirm, Timeline player.
5. **Understand:** Result, X-Ray viewer.
6. **Revisit:** Camera, Library, Scan detail, Share or search text.

## 10. Success Metrics

### 10.1 Course Project Metrics (primary)

| Metric | Target |
|---|---|
| All five features working end to end on a physical device | Yes |
| Detection rate on labeled test set | 85% or higher |
| Live preview speed | 15 FPS or higher |
| OCR error rate reduction from processing | Reported with ablations |
| Evaluation tables and figures complete | Every experiment in the execution plan |
| Demo script runs cleanly | 10 of 10 runs |

### 10.2 Product Metrics (if released beyond the course)

| Metric | Target |
|---|---|
| Time to first scan from install | Under 60 seconds |
| Scans per active user per week | 5 or more |
| Percentage of scans needing manual corner adjustment | Under 15% |
| Day-7 retention | 25% or higher |
| Crash-free sessions | 99% or higher |
| Average Quality Score | 80 or higher |

Metrics beyond the course version would be measured with opt-in, on-device summaries or user studies, since the app collects no telemetry.

## 11. Evaluation Plan Summary

| Experiment | Purpose |
|---|---|
| OCR error rate, raw vs processed | Prove processing improves readability |
| Shadow removal ablation | Show each step matters |
| Global vs adaptive vs Sauvola thresholding | Justify the thresholding choice |
| Detection rate against labeled corners | Measure core accuracy |
| FPS and per-stage timing on two devices | Verify real-time claims |
| Registration IoU on board sequences | Measure Time Machine accuracy |
| Score vs OCR accuracy correlation | Validate the Quality Score |

Dataset: at least 60 labeled images (30+ documents, 15+ whiteboards including sequences, 15+ doodles) captured on at least two phones under varied lighting.

## 12. Competitive Positioning

| Aspect | CamScanner / Adobe Scan / MS Lens | Scribbl |
|---|---|---|
| Privacy | Cloud-centric, accounts, history of privacy concerns (varies by app) | Offline, no account, no tracking |
| Watermarks and paywalls | Common on free tiers | None |
| Whiteboard handling | Basic filter | Dedicated mode, change tracking |
| Creative output | Rare | Sticker maker, timeline replay |
| Transparency | None | X-Ray Mode shows each processing step |
| Quality feedback | Rare | Score, tips, live meter |

Scribbl is not trying to replace full document-management suites. It aims to be the best private, fun, and explainable capture tool.

## 13. Assumptions and Dependencies

### Assumptions
- Users have a mid-range Android phone with a working camera and 3 GB RAM or more.
- Users photograph pages in reasonable lighting on a reasonably contrasting surface.
- On-device OCR quality from ML Kit is sufficient for printed text and neat handwriting.

### Dependencies
- Flutter and GetX, the camera plugin, and Dart FFI.
- OpenCV (native C++ build for Android, with iOS framework later).
- Google ML Kit on-device text recognition.
- Hive or Isar for storage, flutter_secure_storage and local_auth for security features.
- A labeled dataset the team collects itself.

## 14. Risks and Mitigations

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| White page on white surface defeats detection | High | Medium | Manual corner adjust, hint to use a darker surface |
| Whiteboard glare ruins output | High | Medium | Glare detection prompt, documented limitation |
| FFI or NDK build problems | Medium | High | Early native setup in week 3, emergency fallback with a Dart OpenCV package |
| Live preview too slow on mid-range phones | Medium | High | Downscaled frames, frame skipping, device adaptation profile |
| Registration fails on blank or low-texture boards | Medium | Medium | Require content, offer manual corner confirmation |
| Scope too large for the schedule | Medium | High | Prioritized cut list, feature freeze at end of week 5 |
| Demo-day device failure | Low | High | Backup phone, backup APK, recorded demo video |
| Gamification feels gimmicky | Low | Low | Keep it small, never block the scan flow, make it optional in settings |

## 15. Milestones

| Week | Milestone |
|---|---|
| 1 | Dataset collected and labeled, detection and warp prototype in Python |
| 2 | Shadow removal, enhancement modes, and sticker prototype |
| 3 | Time Machine prototype, Flutter skeleton with GetX, routes and camera preview |
| 4 | Native port of the core pipeline, live overlay, auto-capture |
| 5 | Sticker, Board, X-Ray, Quality Score, OCR and PDF ported; feature freeze |
| 6 | Evaluation, polish, report, demo rehearsal, release APK |

## 16. Acceptance Criteria (Definition of Done)

1. All P0 requirements in section 7 are implemented and verified on a physical device.
2. Page detection reaches 85% or more on the labeled test set, with live preview at 15 FPS or higher.
3. The app works fully in airplane mode, and a permissions audit shows no internet permission in the release build.
4. Exported PDFs and PNGs contain no EXIF or location data.
5. Evaluation results exist for every experiment in section 11.
6. The full demo script runs ten times in a row without a crash.
7. A signed release APK installs cleanly on a fresh device.
8. Report, slides, README, and a backup demo video are complete.

## 17. Open Questions

| # | Question | Owner | Needed by |
|---|---|---|---|
| 1 | Android only for the course, or also an iOS build? | Team | Week 1 |
| 2 | Is encryption at rest required for the demo, or is app lock enough? | Team | Week 3 |
| 3 | Which Dart OpenCV fallback, if any, is allowed by the course rules? | Instructor | Week 2 |
| 4 | Final decision on Hive vs Isar for metadata storage | Mobile lead | Week 3 |
| 5 | Should Board timeline export (video or GIF) be in the MVP? | Team | Week 4 |
| 6 | Which languages must OCR support (English only, or Urdu as well)? | Team | Week 2 |

## 18. Appendix: Glossary

| Term | Meaning |
|---|---|
| Homography | A mapping between two views of a flat surface, used for perspective correction and alignment |
| Canny | An edge detection algorithm |
| Sauvola | A local adaptive thresholding method, good for uneven lighting |
| ORB | A fast feature detector and descriptor used for matching images |
| RANSAC | A robust method to fit a model (such as a homography) while ignoring outliers |
| CER | Character error rate, a standard OCR accuracy measure |
| IoU | Intersection over union, an overlap measure between predicted and true regions |
| FFI | Foreign function interface, how Dart calls native C++ code |
| X-Ray Mode | The Scribbl feature that shows every processing stage of a scan |
| Squig | The Scribbl mascot, a squiggly pencil-line character |
