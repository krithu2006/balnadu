# Home utility-menu spring implementation report

The existing Home utility menu now opens with a restrained top-right spring pop
and closes with a short fade and calm shrink. Its original resting appearance,
menu contents, placement and destinations are preserved. This task changes the
utility menu opened by `home_utility_menu_button`; the floating Home navigation
bar and desktop navigation rail are protected.

The comparison baseline is the actual entry working tree captured at
`2026-10-25T08:26:47.589921+00:00`, including all completed uncommitted work through
H2B. Git HEAD `07d91fba4c4e6df3a9c3a07805d220d30d071f20` is recorded for context;
it is not used as the visual or source baseline. The four requested motion skills
were read and applied: apple-design, animate, emil-design-eng and animation-performance.
The occasional-menu motion serves spatial consistency and readable feedback.

| Before | After | Why |
| --- | --- | --- |
| `showGeneralDialog` with a 200ms linear fade and route-wide upward slide | Menu-local native dialog route with a top-right panel scale spring and eased opacity | Make the existing menu emerge from its trigger region |
| Scale remained 1 throughout the transition | Opening starts at 0.94, makes a very small overshoot and snaps to exactly 1 | Add the requested soft pop while retaining final geometry |
| Same 200ms animation reversed on dismissal | Native reverse lasts up to 140ms while scale retargets toward 0.96 with critical damping | Keep dismissal prompt and calm |
| Original menu rows/pop callbacks | Same rows and destinations with mounted/current-route guards | Prevent a cached second outgoing callback from popping the destination |
| Existing native modal dismissal/focus | Same native lifecycle plus route-owned exit touch absorption and duplicate-open guard | Prevent duplicate menus and unintended Home taps during exit |

## Exact implementation and changed files

`lib/screens/home_screen.dart` retains `_showHomeMenu`, `_HomeMenuAction`,
`_MenuEntry` and `_HomeLanguageEntry`. `_showHomeMenu` now calls
`showHomeUtilityMenu` instead of `showGeneralDialog`. `HomeUtilityMenuTransition`
wraps the existing Material/GlassSurface panel inside its original 294dp SizedBox.
The Close button and `_MenuEntry` callbacks use `_dismissHomeMenu`, which checks
the context is mounted and the menu route is current before popping.

The dedicated `lib/widgets/home_utility_menu_route.dart` contains
`HomeUtilityMenuRoute<T>`, `HomeUtilityMenuTransition` and `showHomeUtilityMenu`.
No shared route, glass widget, button-feedback component or navigation component
was changed. Flutter's native RawDialogRoute still owns focus, native barrier,
Back/Escape, result timing, overlay removal and its main animation controller.

| File | Task change |
| --- | --- |
| `lib/screens/home_screen.dart` | Existing file; utility-menu route call/wrapper and safe menu-pop callbacks only |
| `lib/widgets/home_utility_menu_route.dart` | New menu-only native route, springs, eased fade, duplicate-open and exit-touch guards |
| `test/home_utility_menu_spring_test.dart` | New focused production-widget interaction and preservation tests |
| `tool/home_menu_spring_review_test.dart` | New deterministic production-widget raster capture harness |
| `tool/audit_home_menu_protection.py` | New entry-file and protected Home-section hash audit |
| `tool/build_home_menu_spring_review_package.py` | New offline review packaging and independent archive verification |
| `docs/HOME_MENU_SPRING_IMPLEMENTATION_REPORT.md` | This report |

Additional ignored files under `.codex-review/home_menu_spring/` contain the entry
snapshot, isolated baseline render project, capture provenance, actual PNGs/GIFs,
comparison scripts, frame traces, audit, reports and logs. `CHANGED_FILES.txt` and
the task-only source patch in the final archive are the exact packaged inventory.

## Opening and closing parameters

| Property | Opening | Closing |
| --- | --- | --- |
| Scale | 0.94 to exactly 1.0 | Current live value toward 0.96 |
| Native physics | SpringSimulation; unbounded local AnimationController | Same controller, retargeted from its current value and velocity |
| Mass / stiffness | 1 / 500 | 1 / 900 |
| Damping ratio / coefficient | 0.78 / 34.882660449 | 1.0 / 60 |
| Spring tolerance | Distance 0.00001; velocity 0.0001; snapToEnd true | Same |
| Opacity | Route-owned CurvedAnimation, easeOutCubic; native 200ms progress | easeInCubic on descending native progress; up to 140ms reverse |
| Anchor | Top right of the existing panel | Same |
| Translation, rotation, row staggering | None | None |

The scale springs use the established Motion Lab release and press parameters;
the development lab and existing shared press springs remain unchanged. The
curve object is created once per route and disposed before its native controller.
Flutter retains the active opacity curve if opening reverses before an endpoint,
avoiding a value discontinuity between forward and reverse curves.

The final deterministic Flutter trace observed scale **1.0011953683401134 at
224ms**, about **0.12%** overshoot, below the requested approximate 1.015 maximum.
The captured 600ms frame is exactly scale 1.0. At 80ms the refined opening opacity
is approximately 0.7956845, revealing the contents earlier than the original
linear fade. During normal closing the 128ms sample has scale about 0.9641612;
the first sampled absent-menu frame is 144ms, consistent with a nominal 140ms
native reverse. These are sampled Flutter test-clock values, not hardware timing
or frame-rate measurements. The spring has a physical settle time, not a fixed
200ms duration; 200ms describes opacity progress.

Only panel transform/opacity wrappers animate. The original panel is passed as
the AnimatedBuilder child, avoiding whole-Home rebuilds on scale ticks. No width,
height, row spacing, blur, glow, border, typography or shadow is animated or
retuned. The original 294dp panel, SafeArea and outer padding remain intact.

## Interruption, navigation, focus and input

Opening can be dismissed immediately through Close, outside tap, Android Back
or Escape. Closing retargets the current scale and velocity rather than restarting
from scale 1. From rest, the exit spring is critically damped. If dismissal
interrupts an opening spring, its existing momentum may continue briefly before
turning back naturally.

There is at most one utility menu per root Navigator through `route.completed`.
An underlying trigger cannot receive pointer input while the modal barrier/exit
absorber is held. Programmatic repeat show requests are ignored until disposal;
after completion a request opens a fresh menu. **Closing-to-opening is not an
in-place reversal.** This preserves native pop/history behavior rather than
deferring logical pops or reconstructing a popped route.

Menu action results are delivered using the native accepted pop immediately.
Profile switch, Parents, Settings and About run their existing callbacks without
waiting for the 140ms outgoing transition. A newly pushed destination appears
above the outgoing menu route and remains immediately usable. The route-owned
exit absorber protects Home and other underlays during ordinary dismissal;
mounted/current-route checks prevent cached Close/row callbacks from popping
the newly opened destination. All overlays and controllers are disposed through
the route lifecycle, including navigation away while opening.

The language control remains the original native LanguageSelectorMenu; selecting
a language preserves the parent menu and original language service/parent lock.
The native dialog focus scope and keyboard traversal are retained. Focused tests
exercise keyboard opening, focus traversal and Escape recovery, nested language
selection, repeated same-frame activations, action selection during opening,
outside taps during opening and at rest, exit touch absorption and disposal.

With system reduced motion enabled, the route opens at scale 1 with zero-duration
native transitions and no scaling/overshoot/translation. It dismisses promptly;
the reduced-motion captures are absent at the initial dismissal sample. Enabling
reduced motion during opening settles promptly on the next frame, avoiding
notifications to animation ancestors during build. Theme/locale rebuilds retain
one menu and the original accessible controls.

## Actual before/after visual comparison

The original library from the saved entry snapshot was rendered in an isolated
ignored Flutter project. The final library was rendered with the same deterministic
production-widget fixtures, original fonts/artwork, viewport and test clock.
`CAPTURE_SOURCE_PROVENANCE.json` records baseline provenance;
`AFTER_CAPTURE_SOURCE_PROVENANCE.json` records 147 final production-library files
and six fixture/configuration files, all unchanged across the final capture.
The app was not recreated in HTML and no generated mockups substitute for evidence.

The archive contains **296 original full-frame Flutter PNGs** (148 per phase),
**24 GIFs**, **60 PNG comparisons/storyboards**, geometry and scalar traces. Normal
opening/closing sequences cover light and dark; reduced-motion comparisons are
also included. The gallery links all eight palettes in light/dark across English,
Hindi and Kannada. Mobile captures use 390×844; desktop captures use 1440×900.

| Resting comparison | Pairs | Changed pixels | Total pixels compared |
| --- | --- | --- | --- |
| Complete resting frames | 68 | 0 | 28,183,920 |
| Menu crops including 12px glow margin | 54 | 0 | 6,422,328 |
| Complete floating Home navigation bounds | 54 | 0 | 1,600,560 |
| Desktop navigation rail | 6 | 0 | 432,000 |
| Profile full frames | 2 | 0 | 658,320 |

All **54 resting geometry pairs are identical**. Thus the resting-state identity
claim is supported by actual pixel comparison, including the Home navigation,
rather than inferred from unchanged source. Open-menu crops retain the original
barrier dimming. Crop pixel totals overlap their parent full frames and must not
be added to the full-frame count. Animated transition pixels intentionally differ.

GIFs use matching captured Flutter times, a 600ms final hold and cumulative times
rounded to the nearest 10ms required by the format. They contain no interpolated
frames or deliberate slowdown. GIF palettes are quantized; the original PNGs and
scalar traces are authoritative for exact pixels/timing. These captures do not
measure physical display quality or Android FPS.

`VISUAL_COMPARISON_RESULTS.json` contains every comparison and measured trace;
`index.html` links original before/after frames, opening/closing GIFs, storyboards,
all palette/locale captures, provenance and the physical-test checklist.

## Validation and preliminary attempts

| Check | Final observed result | Evidence |
| --- | --- | --- |
| Focused menu tests | 70 passed, 0 failed, 0 skipped; 31.40s wall | `test_results/focused_final.log` and result JSON |
| Original baseline capture tests | 54 passed, 0 failed, 0 skipped; 116.67s wall | `test_results/visual_before_final.log` and result JSON |
| Final refined-opacity capture tests | 54 passed, 0 failed, 0 skipped; 107.73s wall | `test_results/visual_after_final.log` and result JSON |
| Eight palettes × light/dark × EN/HI/KN | 48 focused fixtures plus final full-frame/geometry evidence | Focused log; visual comparison JSON |
| Flutter analyzer | No issues found; 201.1s analyzer / 205.14s wall | `test_results/analyzer_final.log` and result JSON |
| Full Flutter suite | 1,226 passed, 0 failed, 333 skipped; 9m25s runner / 577.54s wall | Final full-suite log/result JSON |
| Protected reader/navigation/Profile/haptic regressions | Passed within the full suite; 333 pre-existing skips remain reported separately | Included in final full suite; source and pixel audits separately recorded |
| Web release | Passed, exit 0; 156.7s compiler / 160.54s wall; three existing Wasm dry-run warnings | `test_results/web_release_final.log` and result JSON |
| Git diff whitespace | Passed; exit 0 | Final diff-check result |
| Entry-file/section protection audit | 1,108 entry files checked; 1,107 byte-identical, only approved Home section changed; final audit must pass before packaging | `protected_source_comparison.json` |
| Android hardware, physical haptics and frame performance | Pending: fresh ADB devices list is empty; no measured FPS or actuator claim | `ANDROID_TEST_CHECKLIST.md` |

The focused suite includes 48 palette/mode/locale fixtures plus interaction,
focus, interruption, reduced-motion and haptic-silence checks. Focused tests are
also included in the full suite when discovered by that command; their counts
must not be added together. Skips are reported separately from passes.

An initial capture harness compile failed because its new test file lacked an
AppColorTheme import; that harness-only import was corrected before the successful
baseline run. Preliminary interaction-test attempts and the initial linear-opacity
capture are retained locally as development evidence. A pre-refinement full-suite
run was deliberately interrupted before the final opacity change and is not counted
as a successful final validation. The final refined-opacity after capture replaces
the earlier after images/GIFs/comparisons; the preliminary linear-opacity visual
archive is excluded from the review ZIP. Final logs/results above identify the
authoritative runs; preliminary failures/interruptions are not relabeled as passes.

The standard Web release succeeds. The dry run reports three unchanged
`invalid_runtime_check_with_js_interop_types` warnings in `flutter_tts` 4.2.5,
`flutter_tts_web.dart` lines 104, 105 and 107; a Wasm release was not verified.
No dependency upgrade or warning suppression was performed. The full widget
suite also retains existing font, hit-test and unavailable native-audio plugin
diagnostics seen in the prior successful H2B run; all final tests pass.

## Protected work and remaining limits

The protected-source audit compares every entry file, not just tracked Git files,
so all prior uncommitted work is preserved. Only the existing Home file changes
among the 1,108 baseline files. It separately checks all Home/controller/nav/rail/
story source before utility-menu declarations, original panel material/content
tokens, original destination switch and row/language presentation (normalizing
only the explicit current-route pop guard). No unexpected or missing entry file
was found in the recorded audit. The final audit is refreshed after report completion.

The following remain unchanged: entire Profile and profile switcher; floating
Home navigation, desktop rail, gestures and animations; shared press springs and
Motion Lab; Page Curl; Layered Manuscript Vertical Flow; compact glowing page wheel
and direct wheel haptics; comic magnifier/popup and reader zoom/pan; reader narration,
progress and content; Story Detail; H1/H2A/H2B haptic behavior and App Touch Feedback
preference; Search, Settings and About/FAQ; palettes and translations; authentication,
parent security, cloud and backup. The two existing Home story light-haptic call
sites remain unchanged. The new route adds **zero haptic calls**. H3 remains unimplemented.

Native Back/Escape is covered on the widget-test host. Physical Android gestures,
accessibility behavior, system navigation integration and mid-range performance
remain device checks. No physical Android build/profiling pass is inferred from
Web compilation or deterministic raster tests. No dependency or Android channel
was added. The Android SDK/ADB is available, but no connected phone was found;
another Android build cannot complete those hardware checks and was not started
for this task. No reset, discarded work, commit, push or deployment was performed.

## Review artifact

Exact archive path:
`F:\KJ\Program\balnadu\.codex-review\share\Balnadu_Home_Menu_Spring_Review.zip`

Portable entry point: `index.html`. Reports and originals are under
`F:\KJ\Program\balnadu\.codex-review\home_menu_spring\review\` after packaging.
The package includes the required reports, specs, checklist, source diff, screenshots,
animations, test results and per-file SHA-256 manifest. The packager verifies
archive CRC, safe extraction, extracted file hashes and offline links/assets.

The adjacent `Balnadu_Home_Menu_Spring_Review_verification.json` is the authoritative
final archive byte count and SHA-256. The archive cannot embed its own final hash
without changing that hash; final size/hash are provided in that adjacent verification
record and delivery message after packaging.
