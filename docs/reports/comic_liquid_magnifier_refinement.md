# Comic magnifier final visual refinement

This refines the existing held-drag implementation. The selection algorithm,
pointer ownership, release/cancel cleanup, return animation, independent artwork
zoom and reader turn engines are retained. All existing uncommitted work was
preserved. No commit or push was made.

## Issues found

The previous lens combined a rounded rectangle and a small separate cusp. A
long upper highlight and a relatively uniform gold rim made it resemble a
transparent caption bubble. Its placement score penalized every square pixel of
artwork, so the clear margin under the comic consistently won. That margin also
contained navigation buttons. Broad guessed protected areas made the lens
unnecessarily distant from its source. Text contrast needed improvement over
actual colorful artwork.

Both supplied attachment directories contain only the pasted task text. The
referenced original image was unavailable; the refinement follows the written
visual requirements and the genuine previous captures.

## Files changed in this refinement

| File | Change |
| --- | --- |
| `lib/widgets/comic_text_magnifier.dart` | Continuous glass spline, text-safe contour/insets, glyph contrast, damped motion, compact fallback, placement and viewing-area registration |
| `lib/widgets/comic_magnifier_artwork_zones.dart` | Optional manually reviewed masks for the dance and portrait illustrations |
| `lib/screens/comic_reader_screen.dart` | Layout-preserving registration of the viewing area above the navigation lane |
| `test/comic_text_magnifier_test.dart` | Hard exclusions, intermediate animation bounds, rendered transparency multilingual contour containment and side-approach reading-window regression |
| `tool/comic_magnifier_review_capture.dart` | Three-scene release captures, geometry assertions and successive real motion frames |
| `tool/comic_magnifier_artifact_server.py` | Separate final-refinement output directory, retaining loopback/name restrictions |
| `tool/comic_magnifier_contact_sheet.py` | Numbered interaction sheet, scene/language sheet, equal-scale before/after crops and real-frame GIF |
| `docs/reports/comic_liquid_magnifier.md` | Pointer from the historical implementation report to this current refinement |
| This report | Results, reproduction, evidence and limitations |

Earlier uncommitted model, shader, pubspec and reader-regression test changes
remain intact. Story text, translations, artwork, IDs, ordering and progress keys
were not modified. No shared glass component or unrelated feature was changed.

## Glass and text

The body is one continuous asymmetric cubic spline, with a softly domed crown,
curved lower edge and a small tip aimed toward the source. The rim is 0.75 logical
pixels, with a quiet neutral under-edge, short soft glints and a very faint inner
reflection. Interior tint is approximately 1–5% alpha. No blur, opaque plate,
large shadow or glow is introduced. Existing Balnadu gold/ink/glass palette roles
are reused where appropriate.

Light mode uses dark ink with a narrow pale glyph outline; Dark mode uses light
ink with a narrow dark outline. The contrast treatment follows the letters and
leaves the space between letters transparent. Font size remains 19 logical
pixels before accessibility scaling. Measurement and rendering share the same
locale font, style and text scaler. Width adapts up to 286 pixels. Normal height
is capped at 210 pixels and complete-line reading windows respect measured line
height. A two-line fallback is considered when it materially improves artwork
clearance or proximity, without reducing font size. Longer passages retain their
entire source string, full semantics and the existing hold-to-advance/manual
reading window.

Visual QA of the longer Kannada passage exposed clipping at the curved lower
corner. The contour shoulders and horizontal content inset were corrected;
multilingual tests now check all four corners of the reading area against the
actual clip path. The captured Kannada passage is recaptured after this repair.

## Placement and magnetic selection

`ComicMagnifierViewingArea` registers the actual layout rectangle above the
reserved navigation lane. The entire lens stays within that convex rectangle,
with an additional eight-pixel inset. The header, Reading Options, page
indicator, Previous/Next buttons and system insets lie outside it. Interpolated
position/size frames stay within the same region, and active-handle bounds are
hard exclusions. A potentially colliding sweep resolves immediately instead of
animating through the handle.

Candidates include nearby above/beside positions, panel edges/gutters, authored
empty pockets and sampled reader edges. Distance from the selected source now
matters substantially; the blanket artwork-area penalty is removed. The source
text and finger remain strongly protected. Authored illustration masks receive
stronger protection than the generic centre heuristic. A smaller reading window
can supply a safer fallback in dense artwork. If even that rectangle cannot fit
inside the non-interactive area, placement returns no lens rather than covering
controls.

The reviewed masks protect the main expressions/raised-arm action in the dance
page and the full close-up portrait, helping hands and disc in the portrait page.
Panel-authored `magnifierAvoidZones` override this optional map; existing
`magnifierSafeZones` remain supported. This is explicit geometry, not automatic
face, idol or object recognition. Dense pages may still need a more distant safe
position, and unannotated illustrations cannot promise universal face avoidance.

The existing 30-pixel target tolerance and 12-pixel hysteresis are preserved.
Only actual captions/dialogue from the current page can be selected. The reading-window origin now anchors at the selected text centre, so entering its magnetic radius from the side does not accidentally skip the beginning. Moving right from the centre still advances long text manually. Selection
feedback remains a fine gold outline and enlarged text switches without stacking
outgoing text over incoming text.

## Motion and lifecycle

The lens position eases over 90 ms. Its outline receives at most 2.2 pixels of
movement deformation, settling over 230 ms with an ease-out damping equivalent.
The glint alignment moves subtly with the same response. Reclip/repaint listeners
animate only the lens surface; the text and reader do not rebuild on every
settling tick. Reduced motion disables this response. The floating handle keeps
its 54-pixel touch target, original resting location and 280 ms return, with a
lighter rim and restrained active highlight.

Release removes the lens immediately. Cancellation, page/locale/theme/scaler
changes, resize, app inactivity and disposal retain safe cleanup. Page curl,
vertical-flow turns and secondary reader controls stay blocked only while held;
release restores them. Artwork pinch zoom, transformed target bounds, progress
and resume behavior are covered by the existing tests.

## Rendering backends and performance

The existing optional live backdrop shader was inspected and retained. On a
renderer reporting `ImageFilter.isShaderFilterSupported`, the clipped
`ImageFilter.shader` samples the live backdrop with restrained edge refraction.
The shader is cached separately from the page-curl shader and has the GLES
Y-axis correction. It compiles in tests. Shader load failure retains clear glass.

The actual available visual target is Flutter release web / CanvasKit. It
reports shader image filters unsupported, so all supplied screenshots demonstrate
the transparent painted fallback. The pixel test verifies that blue and gold
artwork colors remain within 14 channel levels through clear portions of the
lens in both themes. Android SDK/device/emulator is unavailable; Android/Impeller
optical refraction and mobile performance remain unverified. Compilation alone
is not presented as optical validation.

Production gestures do not take screenshots, copy full-screen bitmaps or process
artwork images. The page/curl child keeps its widget identity during pointer
moves. Text metrics and the shader program are cached, and the glass surface has
a repaint boundary. Review-only PNG capture is outside production code. A
separate release profiling run without screenshots is recorded in `profile.json`;
its measurements and sampling limitations are listed with the final validation.
No stable 60 FPS or Android performance claim is made.

## Validation and evidence

Final validation on 15 October 2026:

| Check | Result |
| --- | --- |
| `flutter pub get` | Passed; no lockfile change |
| Format all nine changed Dart files | Passed; zero pending changes |
| `flutter analyze --no-pub` | No issues |
| Focused magnifier tests | **24 passed** |
| Full `flutter test --no-pub` | **810 passed; 333 existing opt-in tests skipped; no failures** |
| `git diff --check` | Passed |
| Release CanvasKit web build | Passed, including the lens and existing curl shaders |
| Real release capture driver | All five scene/language/theme runs passed |
| Release/reset appearance | Resting and released PNG hashes are identical |
| Android | No SDK, emulator or connected device; optical refraction unverified |

The full suite includes the existing page-curl and vertical-flow reader tests,
zoom/progress/resume checks, multilingual rendering, theme changes, pointer
cancellation, secondary control exclusion, resize/lifecycle and disposal safety.
Four focused regressions were added over the previous 20-test baseline: hard
control exclusions, safe bounds through animation, painted transparency, and
side-approach reading-window acquisition. The existing language/theme cases
also verify reading-area containment inside the actual contour.

The final isolated release run (no PNG capture) supplied **5** frame timing
samples. Median build/raster durations were **6.90 / 3.90 ms**; p95 was
**18.70 / 56.70 ms**, with maxima **18.70 / 56.70 ms**. These are
Flutter browser timing samples from a short synthetic pointer path on this
computer. They do not establish stable 60 FPS or mobile performance. The real
GIF uses 35 captured frames; its longer duration includes PNG export overhead,
so it is demonstration evidence rather than a performance measurement.


All evidence is under `.codex-review/comic_liquid_magnifier/final_refinement/`.
See its [capture index](../../.codex-review/comic_liquid_magnifier/final_refinement/README.md)
for all fourteen required PNGs, the numbered interaction sheet, before/after
comparison, three-scene/language/theme sheet and real motion recording. Individual
`refinement_*.json` files record renderer support, exact source strings and the
lens/viewing-area bounds. Main captures also assert dismissal and a restored page
turn after release. The contact sheet labels sit outside the real screenshots.
The before/after uses the previous genuine dialogue capture and the same source
text in the refinement, at the same approximate crop scale. The GIF contains
successive real rendered frames, with recorded inter-frame timing and capture
overhead; no motion is synthesized from static screenshots.

Reproduce with Flutter on PATH and Python/Pillow for composition:

```powershell
python tool/comic_magnifier_artifact_server.py --refinement
flutter build web --release --no-pub --no-web-resources-cdn --no-wasm-dry-run --target tool/comic_magnifier_review.dart --output .codex-review/comic_liquid_magnifier/final_refinement/web
python -m http.server 8876 --bind 127.0.0.1 --directory .codex-review/comic_liquid_magnifier/final_refinement/web
```

Use a 430 × 900 browser viewport and `http://localhost:8876/` with these queries:

- `?capture=true&refinement=true&scene=interaction&language=en&page=1`
- `?capture=true&refinement=true&scene=caption&language=kn&page=0&target=1`
- `?capture=true&refinement=true&scene=character&language=en&page=10`
- `?capture=true&refinement=true&scene=hindi&language=hi&page=1`
- `?capture=true&refinement=true&scene=dark&language=en&page=10&dark=true`
- `?capture=true&demo=true&language=en&page=1`
- `?capture=true&profile=true&language=en&page=1`

Then run `python tool/comic_magnifier_contact_sheet.py --refinement`.
