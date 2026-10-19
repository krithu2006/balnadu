# Reader wheel visual refinement

Refined both production readers against the supplied reference on 19 October 2026. The comparison baseline is commit `c3e9ea7` (`new wheel`).

## Appearance and layout

- Three visible numbers in a wheel capped at **176dp wide × 48dp high** at normal text size. Actual compact captures measure 158–176dp wide. The full wheel retains its 48dp touch height.
- A fixed **42dp-high** rounded selection frame, with a brighter accent rim, a narrow glow, a broader soft halo and a diagonal glass reflection. Neighboring numbers smoothly change between 14dp and 24dp as they approach the center. The glow stays steady.
- A matching **36dp-high** counter capsule, 8dp below the wheel, with the existing localized label, a small book icon and side dashes where room permits. Text wraps at larger accessibility sizes instead of being truncated.
- The material reuses `GlassSurface` and the active palette. Peacock gives the reference's cyan/teal appearance; other palettes keep their own accents. Light mode uses weaker halos and dark foreground text.
- Both readers align their existing arrows with the wheel. The footer reserves 112dp at normal scale so the counter and glow clear the page; extra space is reserved for scaled text. The story stack allows the halo to paint outside its bounds.

The wheel's preview/commit lifecycle, snapping physics, tap selection, synchronization, semantics, reduced-motion behavior and Android haptic rules are unchanged. Reader controllers, narration, separate story/comic counts, persistence, translations, page engines, shaders, magnifier and zoom implementations are unchanged.

## Exact files changed

| File | Change |
| --- | --- |
| `lib/widgets/reader_page_wheel.dart` | Compact dimensions, shared glass treatment, fixed selection frame, counter capsule and footer clearance |
| `lib/screens/story_reader_screen.dart` | Arrow alignment, wheel inset and unclipped footer halo |
| `lib/screens/comic_reader_screen.dart` | Shared footer row aligning arrows with the wheel; reserved clearance |
| `test/reader_page_wheel_test.dart` | Existing tests adapted to three visible slots and fractional geometry; interrupted taps still verify a single final commit |
| `test/floating_header_comic_test.dart` | Existing border assertion targets the outer wheel glass among the three glass surfaces |
| `tool/reader_page_wheel_refinement_review_test.dart` | Real reader before/after captures and dimension assertions |
| `tool/reader_page_wheel_refinement_review.py` | Comparison crops and local review gallery |
| `docs/reports/reader_page_wheel_refinement.md` | This report |

## Before/after screenshots

Open [the comparison gallery](../../.codex-review/page_wheel_refinement/index.html). Each pair uses the same real reader page, locale, theme and viewport, including the original artwork and fonts. Flutter's test shadow suppression is disabled during rendering so halos are visible. The source images are unretouched; the detail comparisons only crop and juxtapose them.

Both Story and Comic Reader are captured in:

1. Kannada, Peacock dark, 390dp, Page Curl.
2. Hindi, Peacock light, 320dp, Layered Manuscript.
3. English, Signature light, 320dp, Page Curl.

The selected page is 20 in every pair. Prose correctly reports 42 pages and comic 41 pages for Chanakya Muni. Capture assertions check the 150–180dp width range, 48dp wheel height, 42dp selection height, centered frame, 34–40dp counter height and 8dp gap.

The existing regression suite also exercises all eight palettes in both appearances, all three languages, compact readers at 200% text scaling, scrubbing and previews, flings, taps, external page changes, narration, both engines, progress, moral pages, magnifier and zoom.

## Validation

Final validation logs are `pub-get.log`, `analyze.log`, `tests.log`, `build.log`, `before-captures.log`, `after-captures.log` and `diff-check.log` under `.codex-review/page_wheel_refinement/`. The same directory holds source-integrity evidence and comparison images.

| Command | Result |
| --- | --- |
| `flutter pub get` | Passed; dependency files unchanged |
| `flutter analyze --no-pub` | Passed: no issues, 167.8 seconds |
| `flutter test --no-pub --concurrency 2 --reporter expanded` | Passed: 900 tests, 333 opt-in visual cases skipped, 0 failures; 8m 35s |
| `flutter build apk --release --no-pub` | Passed: 297.5 MB release APK; 887.8 seconds |
| `git diff --check` | Passed |
| Before and after production capture tests | Passed: 6 before and 6 final after captures; all dimension assertions passed |

Release output: `build/app/outputs/flutter-apk/app-release.apk`.

## Limits

Screenshots use Flutter's host software renderer. `adb devices` lists no connected Android device, so physical-device glow rendering, GPU performance, vibration and speech output have not been verified. No dependency or Gradle changes are included.

The release build completed with existing dependency warnings about Kotlin Gradle Plugin migration and unchecked operations in Firestore. Android's R8 optimizer accounted for the long build; release optimizations were retained.

No commit, push or deployment was performed.
