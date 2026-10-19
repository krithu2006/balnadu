# Reader page navigation wheel

Implemented for both production readers on 19 October 2026. Changes are local and uncommitted.

## Behavior

The shared `lib/widgets/reader_page_wheel.dart` displays three numbers on compact phones and five when space permits. It uses the existing glass surface, localized body fonts, and the active palette's gold/accent color across all eight themes.

Dragging previews a page without changing the book, narration, or saved progress. The caption explicitly labels a differing preview in Kannada, Hindi, or English. Settlement commits one selection. Neighbor taps center the chosen number in 230 ms before committing. Fling travel is bounded, snaps exactly to a number, and limits settling velocity to avoid overshooting and highlighting an unwanted page before returning.

The reader's `currentPage` remains authoritative. Wheel highlights are temporary previews, never a second committed reading position. Previous/Next, page-curl gestures, manuscript swipes, saved positions, and the existing comic page picker synchronize through that same index. Long jumps use the engines' existing direct-position input instead of playing intermediate book transitions.

Resizing replaces the wheel viewport with one centered on the committed page, without carrying a fractional position across changed slot widths. If a scrub is disabled, its preview stays explicitly labeled until cancellation has returned the wheel to the committed position.

`ReaderController` now passes its committed index to the existing controlled `PageFlipView.currentPage` input, as the comic reader already did. Both controllers reject invalid and duplicate commits, and clamp restored indices to their own page lists. Comic counts come from the same resolver used to render its pages. Chanakya's 42 prose pages, including its moral, remain separate from its 41 comic pages.

## Preserved reading behavior

- Existing Next/Previous and gesture turns retain their normal curl/manuscript animations.
- Progress continues to remember the furthest page reached, with separate story/comic keys. Re-reading an earlier page does not erase a later bookmark. Completion still clears the appropriate resume point.
- Narration uses the existing page-change lifecycle. Previewing does not stop/restart speech; a committed selection does. An obsolete asynchronous restart cannot start narration after a newer page request.
- Comic selections reset artwork zoom through the existing worker. The wheel is disabled while the magnifier owns the pointer; existing direct navigation still clears an active lens safely.
- Artwork, captions, speech bubbles, internal prose scrolling, and nearby-image preloading retain their existing implementations.
- The old dots and separate comic counter are replaced by one wheel/caption. Existing arrows remain outside the page gesture surface. The comic footer retains its previous arrow-and-counter clearance, which is needed for magnifier placement.
- Large localized text receives additional footer space. Number text can scale down within its slot, and the footer is checked at 320dp with 200% text scaling.
- Screen-reader page labels, selected states, page buttons, and increase/decrease actions are provided. Reduced-motion preferences remove programmatic wheel animation. Haptic selection ticks are requested only for intentional Android interactions, never automatic synchronization or Web.

## Regression coverage

| Area | Evidence |
| --- | --- |
| Initial position, neighbors, tap and automatic synchronization | `test/reader_page_wheel_test.dart` |
| Labeled previews, settlement, actual page 2 → 20 jumps | Wheel tests and both readers in both reading styles |
| Rapid interrupted taps, multi-page flings, very fast fling without reversal | Wheel tests, including sampled intermediate scroll positions |
| First/last, one/two pages, count changes, resize during synchronization, disabled scrubs, backgrounding and disposal | Wheel tests |
| Actual curl and manuscript gestures update the wheel | `test/reader_page_wheel_readers_test.dart` and production capture sequences |
| Different counts, moral, completion, restored positions and independent bookmarks | Reader integration tests; existing story/comic/content suites |
| Narration commits once; duplicate commands are silent | Reader integration tests and existing narration suites |
| Magnifier, pending pointers, direct jumps, zoom and pan | Existing `comic_text_magnifier_test.dart` plus wheel integration |
| Kannada/Hindi/English; all eight palettes in light/dark; reduced motion | Wheel tests plus the existing theme/localization suites |
| Compact layouts and 200% text scaling without covering the page | Six production-reader integration configurations at 320dp |
| Protected rendering and gesture source | Git blob comparison in `.codex-review/page_wheel/protected-sources.json` |

These protected files are byte-for-byte unchanged from the starting HEAD:

- `lib/widgets/page_flip_view.dart`
- `lib/widgets/vertical_flow_view.dart`
- `lib/widgets/manuscript_page_view.dart`
- `shaders/page_curl.frag`
- `shaders/comic_page_curl.frag`
- `lib/widgets/comic_text_magnifier.dart`

## Validation results

Final logs are in `.codex-review/page_wheel/handoff-*.log`.

| Command | Result |
| --- | --- |
| `flutter pub get` | Passed; no dependency manifest/lockfile changes |
| `flutter analyze --no-pub` | Passed: no issues, 78.6 seconds |
| `flutter test --no-pub --concurrency 2` | Passed: 900 tests, 333 opt-in visual cases skipped, 0 failures; 6m 44s |
| `flutter build apk --release --no-pub` | Passed: release APK, 297.5 MB; 176.8 seconds |
| `git diff --check` | Passed; checked again at handoff |
| Production capture tests, comic + story | 6 passed from final source; 5m 34s |

All 27 focused wheel/reader regressions passed, including the 8,000px/s fling, resize and cancellation cases. The existing optional visual-export cases remain opt-in; the six requested navigation recordings are run separately.

An increased-parallelism validation attempt encountered external Google Fonts download errors in existing account tests. The final full run uses two workers, matching the earlier successful configuration.

The build reports the existing plugins' Kotlin Gradle Plugin migration warning. No application dependency or Gradle configuration was changed for this feature.

## Actual Flutter screenshots and gesture videos

Open `.codex-review/page_wheel/index.html`. It contains six MP4 sequences, original PNG captures, and per-frame JSON state traces:

1. Story Reader, Page Curl, English dark, 390dp.
2. Comic Reader, Page Curl, English dark, 390dp.
3. Story Reader, Layered Manuscript, Kannada light, 390dp.
4. Comic Reader, Layered Manuscript, Kannada light, 390dp.
5. Story Reader, Layered Manuscript, Hindi light, 320dp.
6. Comic Reader, Layered Manuscript, English dark, 320dp.

Each sequence shows page 1, a multi-number wheel drag, a labeled preview, magnetic settlement, the resulting real page change, a neighboring-number tap, and an existing reader gesture updating the wheel. Comic sequences also show the floating magnifier and a wheel selection safely exiting artwork zoom. Settled wheel positions, committed indices, and localized captions are asserted against each other. The packaging script additionally checks that every captured differing highlight has an explicit preview label.

The videos encode 696 actual production Flutter frames at 20 fps. No intermediate frames or page mockups were invented. These are **host software-renderer captures**, using real artwork and fonts, rather than Android recordings. The installed Android emulator could not boot because its hypervisor driver is missing; `adb devices` reported no connected device. Physical-device speech output, haptic feel, and GPU performance remain unverified. The emulator failure is preserved in `.codex-review/page_wheel/emulator.log`.

To reproduce the visual review, run `flutter test tool/reader_page_wheel_review_test.dart --concurrency 1` with the existing review font fixtures, then `python tool/reader_page_wheel_review.py --ffmpeg <ffmpeg executable>`. The packaging script can also discover `imageio-ffmpeg` if installed in the Python environment.

## Outputs

- Release APK: `build/app/outputs/flutter-apk/app-release.apk`.
- Shared widget: `lib/widgets/reader_page_wheel.dart`.
- Regression tests: `test/reader_page_wheel_test.dart` and `test/reader_page_wheel_readers_test.dart`.
- Reproducible capture/packaging tools: `tool/reader_page_wheel_review_test.dart` and `tool/reader_page_wheel_review.py`.
- Local review gallery, videos, screenshots, traces, logs and source-integrity evidence: `.codex-review/page_wheel/`.

No commit, push, or deployment was performed.
