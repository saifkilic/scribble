# Scribbl: Complete Project Execution Plan

*Document 2 of 3 | Digital Image Processing Course Project | Flutter + GetX*

This document explains how to build Scribbl from day one to demo day: the schedule, the exact algorithm steps for each feature, the tuning process, testing, evaluation, risk handling, and the final demo.

## 1. Execution Principles

1. **Prototype in Python first.** Never debug an algorithm and a mobile port at the same time.
2. **Evaluate early.** Build the dataset in week 1 so every decision is backed by numbers.
3. **One shared pipeline.** Every feature calls the same native functions, so X-Ray Mode and the Quality Score come almost for free.
4. **Downscale to detect, full-res to process.** Live preview works on small frames, final output on the full image.
5. **Always demo-ready.** `main` should always build and run.

## 2. Six-Week Schedule

| Week | Focus | Main outputs |
| --- | --- | --- |
| 1 | Dataset and detection prototype | 60+ labeled images, Python detect and warp |
| 2 | Enhancement and sticker prototypes | Shadow removal, 3 enhance modes, sticker cutout |
| 3 | Time Machine prototype and app skeleton | Registration and diff, Flutter project with GetX, routes, camera preview |
| 4 | Native port of core pipeline | C++ library, FFI bridge, live detection overlay |
| 5 | Port remaining features and extras | Sticker, Time Machine, X-Ray, Quality Score, OCR and PDF |
| 6 | Evaluation, polish, demo | Results tables, report, bug fixes, rehearsed demo |

Buffer rule: if any week slips by more than two days, cut from the bottom of the priority list (badges, then animations, then X-Ray polish). Never cut the core pipeline or the evaluation.

## 3. Week 1: Dataset and Detection Prototype

### 3.1 Tasks

- Set up the repo, Python environment, and Jupyter notebooks.
- Capture the dataset with at least two phones: 30+ document pages, 15+ whiteboards (with a few sequences of 3 shots), 15+ doodles.
- Vary conditions on purpose: desk-lamp shadows, low light, cluttered tables, white page on white desk, glare, tilted angles.
- Label ground truth: page corners in `corners.csv`, typed transcripts for OCR, hand-marked board changes.

### 3.2 Page Detection Algorithm (Python reference)

1. Resize the image so the long side is about 480 px; remember the scale factor.
2. Convert to grayscale and apply Gaussian blur (5x5).
3. Run Canny edge detection (thresholds from the median intensity, for example 0.66 and 1.33 of the median).
4. Apply morphological closing to join broken edges.
5. Find external contours, sort by area, and keep the top five.
6. For each contour, run `approxPolyDP` with epsilon about 2% of the perimeter. Accept the first one with four points, convex shape, and area above 20% of the frame.
7. Fallback: if none passes, run the Hough line transform, cluster lines into near-horizontal and near-vertical groups, and intersect the strongest two of each.
8. Order the corners (top-left, top-right, bottom-right, bottom-left) and scale them back to full resolution.
9. Compute a confidence value: contour area ratio multiplied by rectangularity (how close the angles are to 90 degrees).

### 3.3 Perspective Warp

- Compute output width and height from the longest opposite edges.
- Use `getPerspectiveTransform` and `warpPerspective` with bicubic interpolation.

### 3.4 Exit Criteria for Week 1

- Detection works on at least 80% of the dataset in Python (the 85% target is for the final mobile build).
- Failure cases are listed with a reason each (low contrast, clutter, glare).

## 4. Week 2: Shadow Removal, Enhancement, Sticker

### 4.1 Shadow and Illumination Removal

1. Work on the grayscale or the L channel of Lab.
2. Dilate with a large kernel (about 7x7, applied several times) to erase the text and keep the paper background.
3. Median blur (kernel about 21) to smooth the background estimate.
4. Divide the original by the background estimate and normalize to 0 to 255.
5. Save the background map: it feeds the lighting-evenness score and X-Ray Mode.

### 4.2 Enhancement Modes

| Mode | Steps |
| --- | --- |
| Document | Shadow removal, then Sauvola or adaptive Gaussian thresholding, then light opening to remove speckle |
| Whiteboard | Shadow removal on each color channel, saturation boost, optional gamma, keep color strokes and whiten the board |
| Handwriting | Shadow removal, contrast stretch, stroke-preserving local threshold, slight closing to reconnect thin pen lines |
| Color | Shadow removal, CLAHE on the L channel, mild sharpening with unsharp mask |

Tune window size and constants on the dataset, and record the final values in `pipeline_params`.

### 4.3 Deskew

- Threshold the cleaned image, find the text pixels, use `minAreaRect` (or the median Hough angle) and rotate if the skew is above 0.5 degrees.

### 4.4 Doodle-to-Sticker

1. Warp and shadow-remove as above.
2. Threshold with Otsu (or adaptive for uneven paper) to get an ink mask.
3. Opening to remove specks, closing to fill pen gaps.
4. Connected components: drop components below a minimum area, keep the rest.
5. Optional: keep colored marker strokes by building the mask from saturation as well as darkness.
6. Feather the mask edge with a small Gaussian blur, then use it as the alpha channel.
7. Crop to the bounding box with padding and export as a transparent PNG.

### 4.5 Exit Criteria for Week 2

- Four enhancement modes produce clean output on at least 90% of the document set.
- Sticker cutouts show no paper texture on 10 of 12 test doodles.

## 5. Week 3: Time Machine Prototype and App Skeleton

### 5.1 Registration and Differencing

1. Warp both snapshots to a flat board view.
2. Normalize illumination of each snapshot (background division).
3. Detect ORB features on both images (about 2000 keypoints), and match with a Hamming brute-force matcher plus a ratio test (0.75).
4. Estimate a homography with RANSAC (reprojection threshold about 3 px). Require a minimum inlier count (for example 30); otherwise ask the user to confirm the corners manually.
5. Warp the new snapshot onto the base.
6. Compute the absolute difference of the cleaned images, then blur lightly.
7. Threshold, apply morphology (open then close), and run connected components to drop tiny regions.
8. Classify each region: pixels that are darker in the new image are **added** (green), pixels that were dark in the base and are now light are **erased** (red).
9. Render a timeline: frame per snapshot, with additions fading in.

### 5.2 Flutter App Skeleton

- Create the project, add dependencies, and configure GetX (`GetMaterialApp`, routes, bindings).
- Build HomeView with three mode cards (Study, Create, Board).
- Implement permission handling and a camera preview with a frame stream.
- Create stub services (ImagePipelineService, OcrService, PdfService) returning mock data so UI work is not blocked.
- Apply the Scribbl theme: paper-white background, hand-drawn font, marker accent color.

### 5.3 Exit Criteria for Week 3

- Two whiteboard shots from different angles align with only real content highlighted.
- App runs on a real device with camera preview and navigation between empty screens.

## 6. Week 4: Native Port of the Core Pipeline

### 6.1 Steps

1. Set up the C++ library with CMake and the OpenCV Android SDK (and iOS framework if targeting iOS).
2. Port functions in this order: `warp_page`, `detect_page`, `remove_shadow`, `enhance`.
3. Expose a small C API and generate Dart bindings with `ffigen`.
4. Write `cv_bridge.dart` that copies camera frames into native memory, calls the function, copies results back, and always frees buffers.
5. Run native work in a Dart isolate (or a small pool) so the UI thread never blocks.
6. Build the live overlay: a custom painter draws the detected quadrilateral over the preview.
7. Add the stability logic: when the corners move less than a threshold for N consecutive frames and sharpness is above a limit, trigger auto-capture.

### 6.2 Correctness Check

Run the C++ pipeline and the Python reference on the same 20 images and compare outputs (mean absolute pixel difference and visual spot checks). Fix mismatches before moving on.

### 6.3 Performance Targets

| Metric | Target |
| --- | --- |
| Live detection | 15+ FPS on a mid-range phone |
| Full-resolution processing per page | Under 2 seconds |
| Memory | No growth over 100 consecutive captures |

### 6.4 Exit Criteria for Week 4

- Point the phone at a page: the overlay snaps on, auto-capture fires, and a flattened, shadow-free result appears.

## 7. Week 5: Remaining Features

### 7.1 Port Sticker and Time Machine

- Port `extract_sticker` and `register_and_diff` using the same order: correctness against Python first, then performance.
- Build StickerEditView with a threshold slider, feather slider, and background preview (checkerboard to show transparency).
- Build the Board flow: create a session, capture snapshots, auto-align, view diff, play the timeline.

### 7.2 OCR and PDF

- Run ML Kit text recognition on the processed image.
- Build PDFs with the page image and an invisible text layer using the recognized text and bounding boxes.
- Support multi-page scans with reorder and delete.

### 7.3 X-Ray Mode

- Make every pipeline function return its intermediates: edges, contours, corners, warped image, background map, thresholded result.
- Save them as PipelineStage entries with title, one-line explanation, and duration.
- Build XRayView as a swipeable pager with an animated morph between stages.

### 7.4 Quality Score and Badges

- Compute metrics in native code: Laplacian variance for sharpness, standard deviation of the background map for lighting, detection confidence, and skew angle.
- Score formula: 40% sharpness, 30% lighting evenness, 20% corner confidence, 10% skew. Normalize each metric to 0 to 100 using ranges learned from your dataset.
- GamificationController awards XP per scan (more for higher scores), tracks streaks, and unlocks badges.
- Mascot reacts to the score (happy above 90, grumpy below 50).

### 7.5 Exit Criteria for Week 5

- All five features work end to end on a real device.
- A feature freeze is declared at the end of the week.

## 8. Week 6: Evaluation, Polish, Demo

### 8.1 Evaluation Experiments

| Experiment | Method | Output |
| --- | --- | --- |
| OCR error rate | Run OCR on raw photo and processed output, compare to transcript using character error rate | Table: raw vs processed, per condition |
| Shadow ablation | Same pipeline with and without shadow removal | Before/after images and CER |
| Threshold ablation | Global (Otsu) vs adaptive vs Sauvola | CER and visual comparison |
| Detection rate | Compare detected corners to labeled corners (error under 2% of the diagonal counts as correct) | Percentage, plus failure list |
| Speed | Log FPS and per-stage milliseconds on at least two devices | Table and bar chart |
| Registration accuracy | Overlap (IoU) between detected changes and hand-marked changes | Mean IoU |
| Score validity | Pearson or Spearman correlation between Quality Score and OCR accuracy | Scatter plot and coefficient |

### 8.2 Polish List

- Loading states and progress indicators for slow steps.
- Empty states, error messages, and permission-denied screens.
- Haptic feedback on auto-capture, sound optional.
- App icon, splash screen, and screenshots.
- Fix crashes found while running the full demo script ten times.

### 8.3 Report Outline

1. Introduction and motivation
2. Related apps and what Scribbl does differently
3. Methods (one subsection per feature, with the DIP concepts used)
4. System design (summary of the architecture document)
5. Experiments and results
6. Limitations and future work
7. Conclusion

## 9. Testing Strategy During Execution

- **Every algorithm change:** rerun the Python evaluation script and record the numbers.
- **Every native change:** run GoogleTest fixtures and the Python-vs-C++ comparison.
- **Every feature merge:** run unit tests for controllers and services, then a manual pass on a real device.
- **Before the demo:** run the full demo script ten times on the demo phone, then once more on a second phone as backup.

## 10. Risk Register

| Risk | Likelihood | Impact | Mitigation |
| --- | --- | --- | --- |
| White page on white table breaks detection | High | Medium | Manual corner adjust, show a hint to use a darker surface |
| FFI and NDK build problems eat days | Medium | High | Start the native setup in week 3, keep a Dart-side fallback with the `opencv_dart` package for emergencies |
| Live preview too slow | Medium | High | Downscale frames, skip frames, run detection every second or third frame |
| Whiteboard glare ruins results | High | Medium | Glare detection and prompt, document as a known limitation |
| Registration fails on blank boards | Medium | Medium | Require existing content or manual corner confirmation |
| Time runs out | Medium | High | Feature freeze at end of week 5, cut badges first |
| Phone dies or breaks before the demo | Low | High | Backup APK on a second device and a recorded demo video |

## 11. Definition of Done

Scribbl is complete when:

- All five features work on a physical device without crashing.
- Detection rate is 85% or higher on the labeled set and live preview runs at 15 FPS or more.
- Evaluation tables and figures exist for every experiment above.
- The report, slides, README, and demo video are finished.
- A release APK is built and tested on a clean install.

## 12. Demo Day Plan

### 12.1 Five-Minute Script

1. **Hook (30 s):** Show a messy photo of a notebook page under a lamp shadow. Say what Scribbl does in one sentence.
2. **Study mode (90 s):** Scan the page live, show the clean result, open X-Ray Mode and swipe through stages, show the Quality Score.
3. **Create mode (60 s):** Draw a doodle, scan it, share it as a sticker to a chat app.
4. **Board mode (90 s):** Scan a whiteboard, add writing, scan again from another angle, play the Time Machine.
5. **Numbers (30 s):** Show the OCR before and after chart and the detection rate.

### 12.2 Preparation Checklist

- Charged phone with the release build installed, plus a backup phone.
- Props ready: printed page, lamp, notebook, markers, small whiteboard.
- Screen recording running as insurance.
- Slides with one results chart per experiment.
- Three likely questions rehearsed: why Canny plus contours instead of deep learning, how registration handles lighting changes, and how you prove the shadow removal helps.
