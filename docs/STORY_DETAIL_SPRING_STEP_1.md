# Step 1 — Story Detail spring press feedback

Only the two existing Story Detail reading actions are integrated. This step does not extend to other screens. No locked controls, content, settings, reader engines, user data, dependencies, or existing Motion Lab files were changed. Existing unrelated uncommitted files were preserved. No commit, push or deployment was performed.

## Implementation

Production Flutter changes:

- `lib/widgets/spring_press_feedback.dart`: reusable `SpringPressFeedback` and `SpringPressFeedback.builder`.
- `lib/screens/story_detail_screen.dart`: import the wrapper; wrap the complete existing `_LiquidActionButton` glass surface and connect its original InkWell to the wrapper's native `WidgetStatesController`.

`_LiquidActionButton` has exactly two call sites, keyed `story_detail_read_story` and `story_detail_read_comic`. The existing direct `Get.to(() => StoryReaderScreen(story: story))` / `Get.to(() => ComicReaderScreen(story: story))` callbacks were retained verbatim. Navigation never waits for animation completion.

The original buttons do not have loading or disabled states. The wrapper supports those states for future consumers without inventing either state on Story Detail. Its `enabled` and `loading` flags suppress the visual effect; the original child remains responsible for whether an action may execute. Builder-based Material controls also automatically suppress and reset feedback when their native disabled state changes.

Applied all four installed skills: apple-design, animate, emil-design-eng, and animation-performance. Reused the Motion Lab's press/release physics as the baseline, while keeping production independent of development-only code. The lab is unchanged. This is occasional, purposeful action feedback, with no ambient motion or additional decoration.

| Before | After | Why |
| --- | --- | --- |
| Existing GlassSurface.chrome, luminous rim, original shadow, Material and InkWell | Same widget subtree inside a visual scale transform | Preserve appearance while adding touch response |
| Native taps and ink feedback; no spring | Native taps plus one immediate pointer-down spring | Tactile feedback without delaying reader navigation |
| Original callback, semantics, focus and keyboard handling | Same child owns all activation behavior | Avoid duplicate callbacks and competing gesture recognizers |
| Fixed logical action bounds, minimum height 58; resumed minimum height 72 | Same layout and hit-test bounds, with temporary visual compression | Keep targets and neighboring widgets stable |

## Reuse

For an existing Material control, prefer the builder constructor:

```dart
SpringPressFeedback.builder(
  enabled: canActivate,
  loading: isLoading,
  builder: (context, states) => InkWell(
    statesController: states,
    onTap: originalOnTap,
    child: originalButtonContent,
  ),
)
```

The production integration wraps the whole original glass/material surface so the fill, rim, shadow, icon and text compress as one object. No styling is moved or replaced. The existing native InkWell owns gesture arbitration. The wrapper observes native pressed-state release to handle arena cancellation, without adding a competing tap recognizer or another action callback.

The simple `SpringPressFeedback(child: ...)` constructor is available for controls without native state integration. It observes raw up/cancel/movement and preserves original hit bounds, but cannot observe every stationary arena loss in arbitrary custom recognizers. Use `.builder` for Material controls. Pass matching loading/disabled flags where those conditions exist; do not wrap controls that already scale on press.

## Motion specification

| Phase | Scale target | Mass | Stiffness | Damping ratio | Damping coefficient |
| --- | --- | --- | --- | --- | --- |
| Rest | 1.0 | — | — | — | — |
| Press | 0.97 | 1 | 900 | 1.0 | 60 |
| Release/cancel | 1.0 | 1 | 500 | 0.78 | approximately 34.88 |

Flutter `AnimationController.unbounded` and `SpringSimulation` drive a normalized compression value. Each retarget starts from the current rendered value and velocity. Held-state gating prevents repeated restarts; rapid taps can reverse a live spring. There is no fixed tween duration, delay, or navigation lock. Tolerances are .001 units for displacement and velocity, with `snapToEnd: true` restoring the exact rest value when settled. There is no animated blur, color, border, shadow, size, or layout.

`Transform.scale(transformHitTests: false)` preserves the original logical touch region. `AnimatedBuilder.child` holds the original material subtree, so per-frame rebuilds stay confined to the transform. No new repaint boundaries or backdrop filters were added.

The first primary pointer owns the effect; extra fingers and secondary mouse presses do not restart it. Movement beyond Flutter's device-specific hit slop, native pressed-state release, platform cancellation, pointer-up, and navigation/disposal release or reset the visual. Native state changes published during child build are safely applied after that frame. Post-disposal pointer events and pending native-state callbacks are guarded.

System reduced motion removes scale feedback and immediately resets any active simulation. Native ink/focus/semantic feedback remains available. Keyboard activation remains native and does not start a scale animation. TickerMode changes, application lifecycle changes and disposal also clear held state and stop/reset controllers.

## Visual evidence

Gallery: `.codex-review/story_detail_spring/index.html`.

The capture harness uses the actual production detail screen, hero artwork, fonts, existing services with mock local data, and test pointer events. It captures Signature light/dark in new and resumed states, with both action buttons. Before captures were completed before editing the production screen. The gallery includes before/rest, after/rest, pressed, release and settled PNGs plus full-screen and cropped animated GIFs.

Release recordings use pointer cancellation to exercise the real return spring while leaving the detail screen visible. A normal valid pointer-up immediately navigates to the reader; that behavior is tested separately. The recording does not delay or replace the production callback.

The GIFs sample real Flutter-rendered frames at 33ms test-clock intervals. They are not Android recordings, interpolated mockups, or frame-rate measurements.

Reproduce using the existing SDK:

```powershell
$flutter = 'C:/Users/Lenovo/Documents/Codex/2026-10-21/files-mentioned-by-the-user-aashraya/work/flutter-sdk/bin/flutter.bat'
& $flutter --no-version-check test --no-pub test/spring_press_feedback_test.dart test/story_detail_spring_feedback_test.dart test/story_detail_title_layout_test.dart
# Run before capture only against the original production screen.
& $flutter --no-version-check test --no-pub tool/story_detail_spring_review_test.dart --dart-define=STORY_SPRING_PHASE=after
python tool/package_story_detail_spring.py
```

## Validation

Focused component coverage includes immediate first-frame compression, natural hold/release, restrained overshoot, cancellation, native long-press/scroll arena loss, exact callback counts, primary mouse/multitouch, unchanged compressed-edge hit targets, disabled/loading behavior, mid-press accessibility/lifecycle changes, native keyboard/semantics behavior, static child reuse, and disposal. Tests specifically guard build-phase native disabled updates and pointer-up arriving after disposal.

Production coverage checks both wrapped buttons, canceled presses without navigation or progress changes, exactly one immediate route push to each real reader, independent resume indices, and all eight palettes × two appearances × three locales at 320dp. Existing Story Detail layout/resume tests remain unchanged and are run as regressions.

- Focused reusable component suite: **23 passed**.
- Production Story Detail integration plus existing title/layout/resume regressions: **9 passed**.
- Production Flutter Web debug build: **passed** (`flutter build web --debug --no-pub`). The build emitted existing WebAssembly compatibility notices; a Wasm build was not requested or claimed.
- Actual Flutter captures: **4 before + 4 after tests passed**. All four resting images have **0 changed pixels**, all eight settled images return to **0 changed pixels**, and logical action bounds match exactly.
- `git diff --check`: **passed**.
- Final full `flutter analyze --no-pub`: **no issues found** (16.4s), after fixing three initial lint notices.
- Final focused recheck after lint fixes: **27 passed** (23 component + 4 production integration tests).
- Full `flutter test --no-pub`: **954 passed, 333 skipped, 1 failed** (10m06s). The single failure is the unchanged Account font-loading case described below. The existing skipped tests are not counted as validation.
- Isolated unchanged Account test recheck: **1 passed**. The full run is therefore reported with its recorded failure, not described as completely clean.
- The full run recorded one runtime font-loading failure in the unchanged cloud Account test (`Account keeps authentication without sync status claims`). Its unchanged isolated recheck **passed**. That route renders AccountSection, not Story Detail or the spring wrapper. The failed font path falls through to Flutter's test HTTP stub (400); no external Google outage is established. Cache/fixture timing is plausible but not established.

Logs and captures are retained under `.codex-review/story_detail_spring/`.

## Device status and extension risks

`flutter devices` detected Windows, Chrome and Edge, with no Android target attached. Android performance, physical touch/haptics and TalkBack were not verified; no 60/120 FPS claim is made. No haptic behavior was added.

Before applying the wrapper elsewhere, check whether that control already animates, connect its native state controller, preserve its loading/disabled contract, and verify its gesture arbitration. Profile the existing blurred material while it scales on a mid-range Android device; a static widget subtree alone is not proof of low raster cost. This task stops after Step 1.


Additional files created for validation/reporting:

- `test/spring_press_feedback_test.dart`
- `test/story_detail_spring_feedback_test.dart`
- `tool/story_detail_spring_review_test.dart`
- `tool/package_story_detail_spring.py`
- `docs/STORY_DETAIL_SPRING_STEP_1.md`

Raw results: `flutter_analyze_final.log`, `final_focused_tests.log`, `story_regressions.log`, `flutter_test.log`, `cloud_font_recheck.log`, `web_build.log`, and `comparison.json` under the evidence directory. No additional production Flutter files were modified. Step 2 has not been started.
