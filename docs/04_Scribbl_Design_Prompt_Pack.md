# Scribbl: Design Prompt Pack

A copy-paste prompt set for generating every screen of the Scribbl mobile app in an AI design tool (Figma AI, Google Stitch, v0, Uizard, Galileo, Claude design, Midjourney for mood boards, and similar).

## How to Use This Pack

1. **Always paste Part A (Master Prompt) first.** It sets the design system so every screen looks like the same app.
2. **Then paste one screen prompt from Part B at a time**, plus the line: *"Use the design system above. Generate this screen only."*
3. Keep all screens in one conversation or one file so the style stays consistent.
4. After the first 3 screens, check consistency (colors, fonts, corner radius, mascot). If it drifts, re-paste the "Consistency Reminder" from Part C.
5. Generate in this order: Camera, Result, Sticker editor, Timeline, then everything else. The hero screens set the style.
6. Ask for **light mode first**, then use the dark mode prompt in Part C.

---

# PART A: MASTER PROMPT (paste first)

```
You are a senior mobile product designer. Design screens for "Scribbl", an
offline mobile scanner app for Android (design at 412 x 915 px, Material 3 spacing,
also adaptable to iOS). I will give you one screen at a time. Follow this design
system exactly for every screen.

## PRODUCT
Scribbl scans paper and whiteboards, cleans them up (flattens the page, removes
shadows), turns doodles into transparent stickers, and tracks whiteboard changes
over time. It is private and offline: no account, no cloud, no tracking.
Tagline: "Scan it. Clean it. Play with it."
Audience: students and young professionals, ages 16 to 35.
Personality: friendly, playful, trustworthy, a little handmade. Fun but never
childish. The task (scanning) always comes first; the playfulness appears in
small moments, not in the way.

## THREE MODES (one shared camera)
- Study: scan documents, notes, handwriting, whiteboards to clean PDFs.
- Create: turn a drawing on paper into a transparent sticker.
- Board: scan the same whiteboard repeatedly and replay what changed.

## VISUAL STYLE
- Concept: "a clean sheet of paper with marker doodles on top".
- Background: warm off-white paper (#FBF8F1). Subtle paper grain at 3% opacity
  allowed on large empty areas only.
- Primary text: ink black (#1F1D1A). Secondary text: warm grey (#6B665E).
- Accent (primary actions, shutter ring, active states): marker orange (#FF6B2C).
- Accent pressed: #E5561A. Accent soft tint (chips, highlights): #FFE6DA.
- Surface cards: white (#FFFFFF) with 1 px border #ECE6DA and a very soft shadow
  (0 2 8 rgba(31,29,26,0.06)).
- Success / additions: green #2E9E5B. Erasures / errors: red #D64545.
  Warning: amber #F2A93B. Info: blue ink #2F5BEA.
- Green and red are used ONLY for status and for Board change highlights, always
  paired with an icon or pattern (never color alone).
- Camera screens: dark UI over the live preview (scrim rgba(0,0,0,0.35)), white
  text and controls.

## TYPOGRAPHY
- Display / headings / mascot speech: a hand-drawn marker font (like "Caveat
  Brush", "Patrick Hand" or "Gaegu"), used sparingly, sizes 28 to 40.
- Body, buttons, numbers, captions: a clean geometric sans (like "Inter" or
  "DM Sans"). Body 16, caption 13, button 16 semibold, large numbers 48 semibold.
- Never set long paragraphs in the hand-drawn font.

## SHAPE, SPACING, ICONS
- Corner radius: cards 20, buttons 16 (pill buttons for primary), chips 999,
  bottom sheets 28 on top corners.
- Slightly imperfect "hand-drawn" touches only on decorations: wobbly underlines,
  doodle arrows, scribble circles around highlights, squiggle dividers.
  UI controls stay precise and aligned.
- 8 px spacing grid. Screen side padding 20. Minimum touch target 48 x 48.
- Icons: rounded line icons, 2 px stroke, in the style of Lucide or Phosphor
  (rounded caps). Filled style only for the active state.

## MASCOT: "Squig"
A single continuous squiggly pencil line that forms a small character: round
head, two dot eyes, tiny arms, a pencil-tip tail. One-color line art in ink black
with an orange cheek dot. Moods: happy (score 90+, curved smile), neutral (mid),
grumpy (under 50, flat brows, small frown), sleepy (empty states), proud
(badge unlocked). Appears at success moments, empty states, onboarding. Never on
the camera screen except as a small hint bubble.

## COMPONENT RULES
- Primary button: orange fill, white text, pill, 56 high, full width in flows.
- Secondary button: white fill, 1.5 px ink border, ink text.
- Chips: pill, soft tint when inactive, orange fill when active.
- Sliders: thin 4 px track, orange fill, 24 px round thumb with white center.
- Bottom sheets: drag handle 40 x 4, rounded 28 top corners.
- Toasts: dark pill at the bottom with an icon.
- No persistent bottom tab bar. The camera is the root screen.

## STATUS BAR AND SAFE AREAS
Include a realistic Android status bar and gesture navigation bar. Keep key
controls inside the bottom 40% of the screen (thumb zone). Respect safe areas.

## MOTION NOTES (annotate on the design, do not animate)
Add small annotation labels where motion matters, for example "corners spring
onto page", "score ring fills 0 to 87", "swipe divider".

## OUTPUT FORMAT FOR EVERY SCREEN
1. The high-fidelity screen at 412 x 915.
2. Realistic sample content (no lorem ipsum): use notes, a chemistry notebook
   page, a lecture whiteboard, a cat doodle, file names like "Chem notes, 2 Nov".
3. Annotations on key interactions (small orange callouts).
4. If useful, an alternate state shown beside it (loading, empty, or error).

Acknowledge with "Design system loaded" and wait for my first screen.
```

---

# PART B: SCREEN PROMPTS (paste one at a time)

> Each prompt starts with the same line. Add it every time: **"Use the Scribbl design system above. Generate this screen only."**

## Group 1: Launch

### Screen 1: Splash

```
SCREEN: Splash.
Purpose: brand moment under one second while the app warms up.
Layout: full-screen warm off-white paper background, centered logo lockup.
Content:
- The word "Scribbl" in the hand-drawn marker font, size 56, ink black, with a
  single hand-drawn orange underline stroke beneath it.
- Squig the mascot sitting on the underline, mid-wave, happy mood.
- Tagline under it in small grey sans: "Scan it. Clean it. Play with it."
- At the very bottom: a tiny lock icon and "Private. Offline. Yours."
Annotations: "Mascot draws the underline in one pen stroke (600 ms)".
Also show a dark-mode variant: chalkboard background (#1B1F1C) with chalk-white
text and orange stroke.
```

### Screen 2: Onboarding (3 cards, show all three side by side)

```
SCREEN: Onboarding, 3 cards shown side by side as a flow.
Each card: top 55% is an illustration area, then headline, one-line body, a
3-dot pager, and a primary button. "Skip" text button top-right.

Card 1: Illustration: a tilted photographed notebook page with a visible shadow
on the left and a clean flat page on the right, with a before/after divider
handle in the middle. Headline: "Scan anything. Clean it instantly." Body:
"Flatten pages and wipe away shadows in one tap." Button: "Next".

Card 2: Illustration: a cat doodle on paper turning into a sticker with a
checkerboard background and a whiteboard with green additions highlighted.
Headline: "Doodle it. Sticker it. Replay it." Body: "Turn drawings into stickers
and watch your whiteboard change over time." Button: "Next".

Card 3: Illustration: Squig holding a padlock, phone outline with a "no cloud"
crossed-out cloud icon. Headline: "Everything stays on your phone." Body: "No
account. No cloud. No tracking." Button: "Let's scribble".
```

### Screen 3: Camera permission priming

```
SCREEN: Camera permission priming (shown before the system dialog).
Layout: centered illustration at top, text, two buttons.
Content:
- Illustration: Squig peeking through a camera lens, curious mood.
- Headline: "Scribbl needs your camera".
- Body: "To find and flatten pages. Photos are processed on your phone and never
  uploaded."
- Three small reassurance rows with icons: "Works offline", "No account needed",
  "You can delete everything anytime".
- Primary button: "Allow camera". Secondary text button: "Not now, import from
  gallery instead".
Also design the denied state beside it: sleepy Squig, headline "Camera is off",
button "Open settings", secondary "Import from gallery".
```

## Group 2: Camera (the hero)

### Screen 4: Camera, Study mode (hero screen, spend the most effort)

```
SCREEN: Camera in Study mode, live detection state.
Background: full-bleed live camera preview showing a notebook page on a wooden
desk at a slight angle, with a soft lamp shadow across the left side.
Overlays:
- A bright green (#2E9E5B) quadrilateral outline with rounded corner dots snapped
  onto the page edges, with a faint green fill at 10%.
- The outline shows a circular progress ring on one corner indicating
  auto-capture stability, about 70% filled (orange).
- A guidance pill centered near the top third: "Hold steady..." with a small
  hand icon.
Top bar (over scrim): left, flash icon button; center, small chip with lock icon
and "Offline"; right, circular profile button showing a flame icon and "3" streak.
Quality meter: a thin vertical gauge along the right edge, 70% filled, orange,
with a tiny label "Quality".
Bottom area (thumb zone), from top to bottom:
1. Filter chips row: "Document" (active, orange), "Whiteboard", "Handwriting",
   "Color".
2. Mode switcher: segmented text row "Study | Create | Board" with Study active
   and an orange dot indicator, swipeable.
3. Control row: left, rounded-square thumbnail of the last scan with a small
   quality badge; center, large shutter (76 px, white ring with orange inner
   circle); right, gallery import icon button.
Annotations: "Corners spring onto page", "Ring fills, then haptic + capture",
"Thumbnail opens Library".
Show 3 alternate states in a row beneath: (a) searching: dashed grey outline and
pill "Looking for a page...", (b) glare warning: red glowing blob on the page and
pill "Glare on the left. Tilt right.", (c) low light: pill "Too dark" with a
torch button highlighted.
```

### Screen 4b: Camera, Create mode

```
SCREEN: Camera in Create mode.
Same layout as the Study camera. Differences:
- Mode switcher shows "Create" active.
- Preview shows a hand-drawn cat doodle in black marker on plain white paper.
- Instead of a green quad, show a dashed orange rounded frame around the drawing
  with the hint pill "Draw on plain paper. Good light helps."
- Filter chips replaced by: "Ink only" (active), "Keep colors".
- Top-right: small preview icon showing a checkerboard sticker preview toggle.
```

### Screen 4c: Camera, Board mode

```
SCREEN: Camera in Board mode.
Same layout. Differences:
- Mode switcher shows "Board" active.
- Preview: a classroom whiteboard with a hand-drawn diagram.
- A ghost overlay of the previous snapshot shown as a semi-transparent blue-ink
  outline (35% opacity) with the pill "Line up with the last shot".
- Top-left of the controls: a session chip "Physics lecture, shot 3".
- A small opacity slider for the ghost overlay on the right edge.
```

## Group 3: Study flow

### Screen 5: Adjust corners

```
SCREEN: Adjust corners.
Content:
- Header: back arrow, title "Adjust edges", right text button "Auto".
- The captured photo large and centered with a draggable quadrilateral: four
  orange round handles (32 px, white center) and orange edge lines.
- A circular magnifier loupe (120 px) floating above the active handle showing a
  zoomed view of the corner with a crosshair.
- Below the image: two chips "Full image" and "Reset".
- Primary button full width: "Looks good".
Annotation: "Only shown when detection confidence is low".
```

### Screen 6: Enhance and result (hero screen 2)

```
SCREEN: Enhance and result.
Header: back arrow, title "Chem notes, 2 Nov" (editable pencil icon), overflow menu.
Main area (60% of the screen): the cleaned, flat notebook page with a before/
after swipe divider. Left of the divider shows the original with a shadow, right
shows the clean result. The divider is an orange vertical line with a round
handle containing left-right arrows.
Below the image:
- Mode chips: "Document" (active), "Whiteboard", "Handwriting", "Color".
- A single slider labeled "Strength" with a value at 65.
- A Quality card (white, rounded 20): a circular score ring "87" in orange with
  "Great scan" and Squig in happy mood on the right; under it a row of three
  mini stats "Sharpness 92, Lighting 81, Edges 94"; a small orange pill
  "+25 XP".
Bottom action bar: "X-Ray" secondary button with an eye icon, "Add page"
secondary button with a plus, and a primary "Save" pill.
Annotations: "Score ring fills 0 to 87 on entry", "Slider reprocesses a small
preview instantly".
```

### Screen 7: Multi-page review

```
SCREEN: Multi-page review.
Header: back arrow, title "3 pages", right text "Select".
Content: a 2-column grid of page thumbnails with soft shadows and page numbers in
small circles. One thumbnail is mid-drag, lifted with a larger shadow and a
drop indicator. The last tile is a dashed orange rounded square with a plus and
"Add page".
Bottom: primary full-width button "Export PDF" and a text button "Rename".
Annotation: "Long-press and drag to reorder, swipe up to delete".
```

### Screen 8: Export and share (bottom sheet over the review screen)

```
SCREEN: Export bottom sheet.
A bottom sheet over a dimmed review screen. Content:
- Handle, title "Export".
- File name field with the value "Chem notes, 2 Nov" and a pencil icon.
- Three selectable option cards in a row: "PDF" (selected, "Searchable text
  included"), "Images (JPG)", "Text only (copy OCR)".
- Toggle row: "Remove location data" (on), "Optimize size" (off).
- Small estimated size text "About 1.2 MB".
- Primary button "Share", secondary text button "Save to files".
```

## Group 4: Create flow

### Screen 9: Sticker editor

```
SCREEN: Sticker editor.
Header: back arrow, title "Make a sticker", right button "Reset".
Main area: the cat doodle cut out and centered over a checkerboard transparency
background, with a thin dashed orange selection outline around it. A small
toggle row above the canvas: "Checkerboard | Color | Chat bubble preview"
(Checkerboard active).
Below the canvas: two sliders "Cutoff" (58) and "Softness" (20) with live value
labels. A segmented control "Ink only | Keep colors".
Tool row: icon buttons "Erase brush", "Restore brush", "Undo", "Redo".
Primary button: "Done".
Annotation: "Sliders update a preview in under 150 ms".
```

### Screen 10: Sticker result and share

```
SCREEN: Sticker result.
Centered large sticker (cat doodle) with a white sticker-style outline and soft
shadow, tilted 4 degrees, with small sparkle doodles around it.
Above: Squig in proud mood with a speech bubble "Fresh sticker!" in the
hand-drawn font.
Below: three round action buttons in a row "Share", "Save to pack", "Copy".
Primary pill button: "Make another". Text link: "Back to camera".
```

## Group 5: Board flow

### Screen 11: Board sessions list

```
SCREEN: Board sessions list.
Header: title "Boards" in the hand-drawn font, search icon at the right.
Content: a vertical list of white cards, each with a whiteboard thumbnail on the
left, the session name ("Physics lecture"), "5 shots, updated today", and a tiny
timeline strip of dots. Top of the list: a dashed orange "New board" card with a
plus icon. Floating primary button "Scan board" bottom-right.
Also show the empty state beside it: sleepy Squig holding a marker, text "No
boards yet. Scan one to start your timeline."
```

### Screen 12: Alignment confirm

```
SCREEN: Alignment confirm.
Header: back arrow, title "Aligning shot 3".
Content: two whiteboard images stacked vertically (previous shot above, new shot
below) with thin orange lines connecting matching feature points between them,
about 12 lines, with small dots at the ends.
Status card under it with a green check: "Aligned. 214 matches found."
Primary button: "See what changed". Secondary text link: "Adjust corners manually".
Also show the failure state: amber warning card "Couldn't line these up. Tap the
four corners of the board." and a primary button "Place corners".
```

### Screen 13: Timeline player

```
SCREEN: Timeline player.
Header: back arrow, title "Physics lecture", overflow menu.
Main area: whiteboard image where new writing is highlighted with a translucent
green overlay and a "+" icon marker, and erased content shown with a red
dashed outline and a "-" icon marker (different patterns so it works without
color). A legend row: "Added" (green, plus icon), "Erased" (red, minus icon).
Below: a scrubber track with 5 dots labeled "10:02, 10:15, 10:31, 10:48, 11:05";
the current dot is orange and larger, with a time label above it.
Controls: play/pause round button, speed chip "1x", toggle chips "Show changes"
(on) and "Only additions".
Stat chips: "+14 added", "-3 erased".
Bottom: primary button "Export as video" and a secondary "Export as GIF".
```

## Group 6: Library and extras

### Screen 14: X-Ray viewer

```
SCREEN: X-Ray viewer.
Header: back arrow, title "How Scribbl cleaned this".
Main area: a large image card showing the current stage, swipeable, with a
rounded frame. Current stage: "Edges" showing a black image with white edges of
a page.
Above the image: a stage pager as a horizontal stepper with small icons and
labels: Original, Edges, Corners, Warped, Shadow map, Final (Edges active).
Below the image: a caption card: stage name "Edge detection", one line "Canny
finds sharp brightness changes to trace the page border.", a technique chip
"Canny", and a timing chip "12 ms".
Bottom: primary button "Play as animation" and a text button "Compare with
original".
```

### Screen 15: Library

```
SCREEN: Library.
Header: title "Library" in the hand-drawn font, search icon and a select icon.
Filter chips: "All" (active), "Study", "Stickers", "Boards".
Content: 3-column grid of scan thumbnails with rounded corners; each shows a
tiny quality badge in the corner (green dot with a number). Sticker items sit on
a checkerboard tile. Section headings by date: "Today", "Last week".
Floating primary button bottom-right: orange circle with a camera icon.
Search bar state shown beside it with the text "photosynthesis" and results
highlighted (search works through scanned text).
Also show the multi-select state: top bar "3 selected" with merge, share and
delete icons.
```

### Screen 16: Scan detail

```
SCREEN: Scan detail.
Header: back arrow, title, overflow menu.
Content: the scan image large and zoomable; below it a tab row "Scan | Text |
Info". Show the "Text" tab: extracted OCR text in a selectable card with a "Copy"
button. Bottom actions: "Share", "X-Ray", "Edit", "Delete".
Info tab (shown as a small secondary frame): date, mode, size, quality score
breakdown.
```

### Screen 17: Quality report (bottom sheet)

```
SCREEN: Quality report bottom sheet over the result screen.
Content: big score ring "87", Squig happy, four horizontal bars with labels and
values: Sharpness 92, Lighting 81, Edge confidence 94, Straightness 78, each with
a one-line tip underneath the lowest one: "Try holding the phone parallel to the
page". A "Got it" button.
```

### Screen 18: Badges and profile

```
SCREEN: Badges and profile.
Header: back arrow, title "Your desk".
Top card: Squig in proud mood, XP bar "Level 4, 340 / 500 XP", streak card with
a flame "5 day streak" and a small week row with 5 filled and 2 empty dots.
Badge grid (3 columns): unlocked badges in full color ("Steady Hands", "Shadow
Slayer", "Doodle Master", "Glare Dodger") and locked ones as grey silhouettes
with a small lock and a progress hint "7 / 10 scans".
Also show a badge-unlock moment as a small overlay: confetti burst, badge
"Shadow Slayer", text "Unlocked!" auto-dismiss note.
```

## Group 7: System

### Screen 19: Settings

```
SCREEN: Settings.
Header: back arrow, title "Settings".
Grouped list sections with rounded white cards:
- Scanning: Default mode, Auto-capture sensitivity (slider), Save quality
  (Standard/High), Haptics (toggle), Sound (toggle).
- Privacy and security: App lock (toggle, "Fingerprint or face"), Lock after
  (dropdown "1 minute"), Hide in app switcher (toggle).
- Storage: "Used 214 MB" with a bar, "Keep X-Ray images" (toggle), "Clear
  temporary files".
- Developer: "Show performance overlay" (toggle).
- Danger zone: red text "Delete everything".
Footer: "Scribbl v1.0, made for DIP".
```

### Screen 20: Privacy screen

```
SCREEN: Privacy.
Header: back arrow, title "Your privacy".
Content: Squig holding a padlock at the top. A list of 5 rows each with a green
check or a crossed-out icon: "No account needed", "Works with no internet",
"No tracking or analytics", "No ads", "Scans never leave this phone".
A card: "Try it: turn on airplane mode and scan anyway." with a small plane icon.
Link at the bottom: "How is my data stored?" opening a short explanation.
```

### Screen 21: App lock

```
SCREEN: App lock.
Centered Squig holding a key, headline "Scribbl is locked", subtext "Unlock to see
your scans". Large fingerprint icon button with a ring, plus a text button "Use
PIN instead". Blurred paper-texture background, nothing from the user's scans
visible.
```

### Screen 22: Empty, loading and error states (one sheet of states)

```
SCREEN: States sheet. Show 8 small phone-fragment frames in a grid, each with
Squig and a short message:
1. Processing: skeleton shimmer of a page and a progress bar "Cleaning shadows...".
2. No page found after 5 seconds: pill and tip "Try a darker surface".
3. Empty library: sleepy Squig "Nothing here yet. Scan your first page!".
4. Storage almost full: amber banner "Low storage. Clear X-Ray images?".
5. Camera busy or failed: red icon, "Camera isn't available", button "Retry".
6. Save succeeded: dark toast "Saved to Library" with a check.
7. Registration failed (Board): amber card with "Place corners" button.
8. Out-of-memory retry: "Image was large. Retrying smaller..." with a spinner.
```

---

# PART C: UTILITY PROMPTS

### Consistency Reminder (paste if the style drifts)

```
Stay consistent with the Scribbl design system: warm off-white paper background
#FBF8F1, ink black #1F1D1A text, marker orange #FF6B2C accent, white cards with
20 px radius and soft borders, pill primary buttons 56 px high, hand-drawn marker
font only for headings, Inter-style sans for everything else, rounded 2 px line
icons, Squig the squiggly-line mascot used only at success and empty moments,
8 px spacing grid, 412 x 915 frame. Regenerate the last screen with these rules.
```

### Dark Mode Variant

```
Generate the dark ("chalkboard") version of the last screen. Background #1B1F1C,
cards #252A26 with 1 px border #333A35, primary text #F4EFE6, secondary text
#A6A196, accent orange stays #FF6B2C, green #4CC38A, red #FF7A7A. Keep the
hand-drawn headings in chalk white. Mascot lines turn chalk white with the same
orange cheek.
```

### Responsive and Tablet Variant

```
Adapt the last screen to a tablet in landscape (1280 x 800). Camera becomes a
two-pane layout: controls in a right-side rail, preview on the left. Result
screen: image on the left 65%, Quality card and actions on the right 35%.
Keep the same design system.
```

### Interactive Prototype Flow (after all screens exist)

```
Create a clickable prototype linking the screens in these flows:
Flow 1 (first launch): Splash, Onboarding 1 to 3, Permission priming, Camera.
Flow 2 (scan): Camera (Study), auto-capture, Result, Multi-page, Export sheet.
Flow 3 (sticker): Camera (Create), Sticker editor, Sticker result, share.
Flow 4 (board): Camera (Board), Alignment confirm, Timeline player.
Flow 5 (explore): Result, X-Ray viewer; Library, Scan detail; Camera, Badges.
Use smart-animate transitions 250 ms ease-out; shutter press triggers a white
flash; the score ring animates; bottom sheets slide up.
```

### App Icon and Store Assets

```
Design the Scribbl app icon: a rounded-square icon with a marker-orange
background and Squig's squiggly line forming the letter "S" in white, with a
small page-corner fold at the top-right. Provide 3 variations, a monochrome
version for Android themed icons, and a 1024 x 500 Play Store feature graphic
with the tagline "Scan it. Clean it. Play with it." and three phone mockups
(Camera, Result, Timeline).
```

---

# PART D: QUICK REVIEW CHECKLIST

Run this against every generated screen before accepting it:

- [ ] Uses only the defined colors, with orange as the single accent
- [ ] Primary action is obvious and within thumb reach
- [ ] Touch targets are at least 48 px
- [ ] Text contrast is readable on both paper and camera backgrounds
- [ ] Green and red are never the only signal (icons or patterns are present)
- [ ] Hand-drawn font appears only in headings and mascot speech
- [ ] Realistic sample content, no lorem ipsum
- [ ] Mascot appears only where planned
- [ ] Back path is clear on every screen
- [ ] Empty, loading and error states exist for that screen
- [ ] Same corner radius, shadow and spacing as the other screens
