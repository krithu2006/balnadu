# Comic Reader liquid glass text magnifier

> Historical implementation report. The final refinement, current placement rules, validation and evidence are recorded in [comic_liquid_magnifier_refinement.md](comic_liquid_magnifier_refinement.md). Its hard navigation exclusions replace the initial navigation-lane fallback described below.

The floating magnifier now works as a held drag: move toward a caption or
dialogue, read its original text in a clear lens, then lift to dismiss the lens
and return the handle. There are no release, close, pin or persistent-popup
controls. Work is uncommitted and has not been pushed.

## Previous behavior and scope

`_ComicReaderZoomStage` in `lib/screens/comic_reader_screen.dart` previously
owned `_zoomEnabled`, `_toggleZoom` and an `InteractiveViewer`. Tapping the
floating button enabled whole-page pan/scale; tapping again reset it. Dragging
the button merely changed its permanent floating position.

The same reader, controller, page surfaces, panels and navigation are retained.
The button now starts text magnification. Artwork pinch zoom remains available
independently, from 1x to 4x; returning to 1x restores page turning. A page jump
resets artwork zoom and the transient selection. Story Mode, story content,
artwork, ordering, IDs and progress storage keys are unchanged.

## Files

| File | Purpose |
| --- | --- |
| `lib/widgets/comic_text_magnifier.dart` | Geometry registration, magnetic selection, placement, drag lifecycle, glass lens and overflow reading window |
| `lib/screens/comic_reader_screen.dart` | Attach actual rendered overlay boxes; coordinate existing reader, header, zoom and turn engines |
| `lib/models/comic_page.dart` | Optional panel-local `magnifierSafeZones` and `magnifierAvoidZones` |
| `shaders/comic_liquid_lens.frag` | Optional live backdrop refraction for supported Impeller renderers |
| `pubspec.yaml` | Register the shader; no dependency changes |
| `test/comic_text_magnifier_test.dart` | Focused behavior, sizing, multilingual, theme, cleanup and shader tests |
| `test/comic_page_curl_test.dart` | Keep artwork zoom/curl regression aligned with independent pinch zoom |
| `test/vertical_flow_readers_test.dart` | Verify a held magnifier blocks flow navigation and release restores it |
| `tool/comic_magnifier_review.dart` | Review launcher using the production reader and isolated in-memory preferences |
| `tool/comic_magnifier_review_capture.dart` | Real pointer-event driver and running Flutter web PNG captures |
| `tool/comic_magnifier_artifact_server.py` | Receive captures on loopback only |
| `tool/comic_magnifier_contact_sheet.py` | Compose labeled sheets from captured frames |
| This report | Implementation, validation, evidence and limitations |

## Interaction and detection

`ComicMagnifierTarget` is a size-preserving render proxy around each actual
caption box and speech/thought bubble, inside the existing `FittedBox` layout.
Its render transform supplies the final onscreen bounds, including artwork
scaling and pan. Registration is scoped to the reader and filtered by the
current page asset. It cannot select header, menu, navigation or baked artwork
text. Each caption is independently selectable; all authored panels participate.

Selection uses distance to the nearest rectangle, a 30 logical pixel tolerance,
and 12 pixels of retention hysteresis. A farther target does not remain selected
in empty space. A fine gold outline identifies the source. Target changes fade
in one new text surface; outgoing text is not stacked over incoming text.

The lens renders the original `String` and speaker label again. No OCR or text
screenshots are used. The selected reader locale chooses Noto Sans Kannada,
Noto Sans Devanagari or Nunito through existing `AppFonts`. Measuring and
rendering use the same explicit style and accessibility text scaler. Width
adapts up to 320 logical pixels, bounded by viewport width; height is at most
240 logical pixels or 31% of the reader stage. Very long passages retain their
font size and use a reading window: hold to advance slowly, or move right within
the source box to advance manually. Reduced motion disables automatic movement
and keeps manual movement available. Full text also remains in semantics.

## Glass and renderer support

The lens has a custom asymmetric contour, a small directional cusp, a thin
silver/gold rim and a restrained specular highlight. Its fill is approximately
2.5–12% alpha. There is no Gaussian blur, opaque card, page bitmap copy, halo or
heavy shadow. The illustration or reader background remains genuinely visible
through the lens. Theme colors reuse `AppColors` and the current ink palette.

When `ui.ImageFilter.isShaderFilterSupported` is true, a clipped
`BackdropFilter` uses `ImageFilter.shader` to sample the live background with
subtle edge refraction. Flutter supplies the input texture and texture size.
The GLES Y-axis correction is included. The shader is independent of both
existing curl shaders. Shader loading failure retains clear glass, and each
shader instance is disposed when the lens disappears.

**Optical refraction was implemented, but not device-verified.** The available
CanvasKit web target reports shader image filters unsupported and therefore
demonstrates the transparent fallback. Flutter documents this API as
[Impeller-only](https://api.flutter.dev/flutter/dart-ui/ImageFilter/ImageFilter.shader.html).
No Android device or emulator was available, so Android/Impeller visual and
performance validation remains necessary before release.

## Placement and gesture coordination

Placement evaluates positions above/beside the finger, available outer margins,
panel gutters and optional authored empty pockets. It strongly penalizes
protected zones, the selected text, other text boxes and the finger. Without
specific artwork annotations, it conservatively protects each panel's centre.
It clamps the entire lens to the safe reader stage and animates position changes.
The pointer cusp indicates the selected source. The reviewed phone frames use
clear space below the artwork so the main illustration stays unobscured.

This is geometry-based placement, **not face or object detection**. Optional
zones support reviewed faces, idols, gestures or objects in unusual compositions;
no story artwork or story placement data was rewritten. On a densely filled
viewport the lens can occupy the navigation lane while the gesture is held.
Those controls are blocked until release.

The original handle owns a single pointer from down through move/up/cancel.
Secondary pointers meet a transparent barrier over the reader. Both
`PageFlipView.turnsEnabled`/`gesturesEnabled` and
`VerticalFlowView.turnsEnabled` are disabled while held. The existing header is
also guarded against secondary activation. Release removes selection/lens
immediately, restores navigation, and eases the handle home in 280 ms; reduced
motion returns immediately. Cancellation, inactive lifecycle, resizing,
locale/theme/scaler changes, direct page changes and disposal clear temporary
state. Stale pointer events after disposal are ignored.

## Performance

Pointer movement rebuilds the magnifier overlay; the comic/curl child keeps its
widget identity. Text measurements are cached by text, label, style, scaler and
viewport. Production dragging performs no `toImage`, bitmap allocation, asset
decoding or screenshot capture. Existing page image decoding and curl capture
policies are preserved. Controllers, render registrations and shader instances
have explicit cleanup.

The review-only driver captures PNGs on demand; its screenshot rasterization is
deliberately outside production code. A separate release web run without PNG
capture recorded only six timing samples (median build 22.35 ms, median raster
25.7 ms). These sparse browser samples do not establish a stable frame rate or
Android performance. No 60 fps or memory-profile claim is made.

## Screenshot evidence and reproduction

All output is in `.codex-review/comic_liquid_magnifier/`. The PNGs are rasterized
frames of the running production `ComicReaderScreen` on Flutter web, driven
through actual Flutter pointer events while the pointer remains held. They are
not widget-test render mocks or generated images. The review launcher isolates
preferences and omits authentication startup; it uses unchanged production
artwork, translations, overlays and page turning.

| Capture | State |
| --- | --- |
| `01_resting_button.png` | Reader with resting handle, lens hidden |
| `02_drag_started.png` | Held pointer; displaced handle |
| `03_caption_detected.png` | Actual caption selected and magnified |
| `03b_magnified_caption.png` | Second held-caption frame |
| `04_dialogue_detected.png` | Actual dialogue and speaker |
| `05_moving_between_text_boxes.png` | Selection changes to another caption |
| `06_edge_position.png` | Near-edge target with fully visible lens |
| `07_released_reset.png` | Lens removed and handle back at rest |
| `08_kannada_magnification.png` | Actual Kannada text |
| `09_hindi_magnification.png` | Actual Hindi text |
| `10_english_magnification.png` | Actual English dialogue |
| `11_comic_page_turn_after_drag.png` | Page turn after release |
| `12_dark_theme.png` | Representative Dark theme lens |
| `interaction_contact_sheet.png` | Seven requested steps, in order |
| `language_theme_contact_sheet.png` | Kannada, Hindi, English and Dark theme |
| `navigation_edge_contact_sheet.png` | Switching, safe edge and restored page turn |
| `before_after_comparison.png` | Genuine baseline vs implemented interaction |

The baseline screenshot records the existing reader appearance. The previous
tap-to-zoom behavior was identified in source; no active before-zoom screenshot
was reconstructed. No animation was synthesized from still images.

To reproduce using Flutter on PATH:

```powershell
python tool/comic_magnifier_artifact_server.py
flutter run -d web-server --web-port 8876 --target tool/comic_magnifier_review.dart
```

Open the web app at a viewport at least 430 × 900. Add
`?capture=true&language=en` for the continuous interaction, `language=kn` or
`language=hi` for language captures, and `language=en&dark=true` for Dark theme.
The driver waits for actual page artwork and fonts before capture. For release
mode, build the same launcher with `flutter build web --release` and serve the
result on port 8876. Run `tool/comic_magnifier_contact_sheet.py` with Pillow after
all captures finish.

## Validation results — 15 October 2026

| Check | Result |
| --- | --- |
| Initial `git status --short` | Clean |
| `flutter pub get` | Passed; lockfile unchanged |
| `dart format` on changed Dart files | Passed |
| `flutter analyze --no-pub` | No issues |
| Full `flutter test --no-pub` suite | **806 passed, 333 existing opt-in tests skipped**, no failures |
| Final focused magnifier tests after disposal/tooltip cleanup | **20 passed** |
| Existing reader regression run | **59 passed** |
| Lens shader asset compilation | Passed in focused tests |
| Release web build | Passed |
| Real web pointer/capture driver | English sequence, Kannada, Hindi and Dark theme all reported passed |
| `git diff --check` | Passed |
| Android device/emulator | None available; not claimed as validated |

The first release build also performed Flutter's optional Wasm dry run, which
reported existing `flutter_tts` JS-interop compatibility warnings. The supported
CanvasKit release build succeeded. The final build used `--no-wasm-dry-run`.
No TTS or plugin source was changed.

The final contact sheets and source PNGs were visually reviewed. Kannada and
Devanagari glyphs are shaped and readable in the captured captions; the English
dialogue and speaker fit completely. Source selection changes without stacked
text, the edge lens stays visible, release restores the exact resting state,
and the final capture shows page 3 after a page turn. Clear glass is visible in
both appearances, including navigation/background showing through it. No
long-press tooltip remains in the final drag captures.

The report does not establish automatic face avoidance, Android/Impeller
refraction correctness, universal artwork-safe placement or Android frame rate.
Those are the remaining limits of this environment and the optional metadata
approach. The current implementation and all review assets remain local; no
commit or push was performed.
