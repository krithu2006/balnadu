# Balnadu magnifier: final artwork safety correction

Validated 16 October 2026 (Asia/Calcutta). No commit or push.

## Exact changes

- `lib/widgets/comic_text_magnifier.dart`: replaced weighted artwork penalties on an inset rectangle with hard exclusions for the **entire lens rectangle**, with 3 logical pixels of clearance. Existing 8-pixel viewing-area bounds and 5-pixel handle exclusions remain. Enlarged text is clipped by both its reading window and the drop contour.
- `lib/widgets/comic_magnifier_artwork_zones.dart`: manually expanded Bahubali Page 2 masks to include the crowned king, complete dance, audience expressions, fallen figure and divine figure. Expanded Page 11 portrait, helping action, thrower, disc and audience masks. Coordinates are normalized panel geometry transformed with the real artwork, including pinch zoom. No face detection or centre heuristic remains; unreviewed panels are protected in full.
- The entire swept placement rectangle is checked against protected artwork and the handle. Unsafe transitions snap to the safe destination; fading and drop motion stay within the envelope.
- Existing proximity scoring still prefers nearby clear space. Normal and compact two-line placements are tried before the margin fallback. The fallback preserves 19-point type and existing hold/manual reading progression, with an inline speaker when needed. If no clear space exists, a temporary clear gutter is reserved at the nearest end that clears the held handle. Artwork fitting/clipping adjusts while held; its zoom controller is unchanged. The gutter and lens disappear on lift/cancel and the original framing returns.
- Margin text uses theme ink and a restrained shadow (alpha .28, previously .85), without a duplicate outline. Over artwork the glyph halo is .3 pixels at .45 alpha, previously .85 pixels at .96 alpha. No opaque backing was added.
- The directional tip is 9 pixels instead of 7, with a narrower falloff (.025 instead of .04). Horizontal body inset is 10 instead of 9; spline points/control points stay inside the existing rectangle. Lens maximum dimensions, transparency, rim and shader are preserved.
- Added six focused regressions, plus full-artwork checks to existing language/theme, animation and zoom tests. The review driver now waits for rendered fallback frames, records collision geometry, and uses genuine pointer events and raster captures.

No story, image, translation, authentication or unrelated feature source was changed in this correction. Earlier uncommitted work remains. No Release, Close or Pin controls were added. Drag ownership, magnetic selection/hysteresis, lift dismissal, curl locking/unlocking, both reader styles and pinch zoom remain covered.

## Validation

| Check | Result |
| --- | --- |
| Flutter analysis | No issues |
| Focused magnifier tests | 30 passed |
| Full suite with the existing local-font fixture | 816 passed, 333 existing skips, 0 failures |
| Release web review build | Passed |
| Genuine visual runs | 6 passed; 622 visible-lens frames checked; 0 collisions |
| Final geometry cross-check | Full envelope inside viewing bounds; clear of protected artwork and handle |

Commands used (Flutter executable: `C:/Users/Lenovo/.codex/runtimes/flutter-chanakya/flutter/bin/flutter.bat`):

```text
flutter analyze --no-pub
flutter test --no-pub test/comic_text_magnifier_test.dart --reporter expanded
flutter test --no-pub --dart-define=AUTH_UI_FONT_DIR=F:/KJ/Program/balnadu/.codex-review/comic_liquid_magnifier/artwork_safety/test_fonts --reporter expanded
flutter build web --release --no-pub --no-web-resources-cdn --no-wasm-dry-run --target tool/comic_magnifier_review.dart --output .codex-review/comic_liquid_magnifier/artwork_safety/web
```

A plain full run initially had one existing account-screen Google Fonts loading failure (815 passed / 333 skipped / 1 failed). Its supported local-font retry passed 16/16, and the complete suite above then passed with that same existing fixture. No unrelated app/test source was changed to mask that failure. Logs: `full_tests.log`, `font_fixture_retry.log`, `full_tests_local_fonts.log`, `focused.log`, `analyze.log`, `release_build.log` in the artifact directory.

Visuals were verified on **Flutter release web CanvasKit**, which reports shader backdrop refraction unsupported; these captures show the transparent fallback. Android/Impeller visual rendering was not verified in this environment. The existing lens shader compilation test passes.

## Genuine screenshots

All paths below are under `F:/KJ/Program/balnadu/.codex-review/comic_liquid_magnifier/artwork_safety/`. Raw images are unaltered 860×1800 PNGs from a 430×900 logical viewport. Comparison sheets add labels and crops only. `screenshot_manifest.json` records SHA-256 hashes; `validation_summary.json` records both compiled build hashes and current magnifier source hashes.

| Scene | Before | After | Comparison |
| --- | --- | --- | --- |
| Bahubali Page 2 English dialogue | `before_english_page2.png` | `after_en_page2.png` | `before_after_english.png` |
| Kannada Page 2 caption | `before_kannada.png` | `after_kn_page2.png` | `before_after_kannada.png` |
| Hindi Page 2 caption | `before_hindi.png` | `after_hi_page2.png` | `before_after_hindi.png` |
| Dark Mode Page 2 caption | `before_dark.png` | `after_en_dark_page2.png` | `before_after_dark.png` |

The English/Hindi before images are preserved genuine captures of the previous build. Kannada/Dark before images were freshly captured from the previous compiled build with caching disabled, using the same Page 2 caption. The original English lens `(22,74,276,94)` extended into the crown/dance artwork. The corrected full sentence is visible at `(22,77,276,94)` above the protected artwork, which begins at y=177: the lens is the same size.

Additional evidence: `languages_and_dark.png`, `after_en_page2_caption_1.png`, `after_en_page2_caption_2.png`, `after_release.png`, `after_page_turn.png`, `after_en_page1.png` (whole unreviewed artwork protected), `after_en_page11.png` (portrait/action masks). Each `safety_*.json` stores actual viewing bounds, transformed artwork masks, handle bounds, selected source text and checked-frame count.

Final captured rectangles are `(left, top, width, height)` in logical pixels; the complete painted lens, including text and tip, is constrained by each rectangle:

| Capture | Lens envelope | Artwork/control collision |
| --- | --- | --- |
| after_en_dark_page2.png | 122, 74, 286, 98 | Clear |
| after_en_page1.png | 122, 673, 286, 98 | Clear |
| after_en_page11.png | 22, 74, 286, 98 | Clear |
| after_en_page2.png | 22, 77, 276, 94 | Clear |
| after_en_page2_caption_1.png | 122, 74, 286, 98 | Clear |
| after_en_page2_caption_2.png | 122, 74, 286, 98 | Clear |
| after_hi_page2.png | 122, 74, 286, 98 | Clear |
| after_kn_page2.png | 122, 74, 286, 98 | Clear |
