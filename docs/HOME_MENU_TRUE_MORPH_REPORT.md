# Balnadu Home utility menu — true bidirectional morph

Completed software implementation and validation on 25 October 2026. Physical
Android validation remains pending because `adb devices -l` lists no device.

## Result and scope

The real Home menu button grows into the approved menu and the same surface
shrinks back into that exact button. Opening and closing share one reversible
spring progress and the same position, width, height, radius and glass equations.
There is no full-size panel scale animation or separate fade-only dismissal.

The actual Motion Lab Demo 05 was studied: `ExpandingReadingPill` in
`lib/dev/motion_lab/lab_widgets.dart`. Its one-progress expansion, delayed reveal,
fixed target-sized contents and opening spring are reused as the design reference.
The Motion Lab and shared `SpringPressFeedback` physics are unchanged.

Comparison starts from the saved task-entry working tree, including all previous
uncommitted H2B and earlier work. No reset, discard, commit, push or deployment.
Only two production files changed; no package, story, preference or saved-data
format changed. The final audit checks all 1,114 entry project files: 1,111 remain
byte-identical and three approved files changed (two production plus one test).

## Implementation

`HomeUtilityMenuAnchor` measures the real layout bounds in the root Navigator's
coordinates, outside the original button's transient press transform. The
original trigger retains its layout and spring state but is transparent while
the overlay owns the morph, preventing a duplicate trigger or second glass pane.

`HomeUtilityMenuRoute` retains one native modal route and one unbounded spring
controller. Each reversal uses its current value and velocity. One custom
menu-local RenderBox lays out the target contents at their original width, then
changes the real glass RenderBox's position and both dimensions. Contents are
clipped rather than scaled or reflowed. Semantic clipping follows the painted
clip, and controls become accessible only once content is sufficiently revealed.

Normal Close, outside tap, Android Back and Escape keep the surface visible until
it reaches the compact endpoint. Two frame callbacks retain a real compact paint
before the original trigger is revealed and the overlay is removed. The original
trigger location remains available as a guarded retap target during reversal.
An exact empty shadow list at progress zero avoids a Flutter backdrop-compositing
change from zero-alpha interpolated shadow entries; the final handoff is
pixel-identical to the quiet original trigger.

Menu selection commits one result, finishes the reverse morph and only then
executes the original awaited destination callback once. Repeated UI callbacks
are idempotent. Original labels, content, language selection, accessibility
actions and native focus/dismissal behavior remain. No haptic event was added.

Structural navigation is handled separately: synchronous `Navigator.popUntil`
retries a route immediately, so deferring every retry would freeze the UI. A
guard detects that synchronous stack unwind, cancels the pending menu destination
and releases the native route immediately. This protects the existing notification
return-to-Home behavior. It is an explicit exception for external bulk navigation;
ordinary UI dismissal always shows the complete reverse morph.

## Exact animation values

| Property | Compact, p=0 | Expanded, p=1 |
| --- | --- | --- |
| Rectangle | Actual measured trigger | Original measured menu |
| 390×844 fixture bounds, x/y/w/h | 320 / 14 / 48 / 48 dp | 80 / 72 / 294 / 350 dp |
| Declared corner radius | 25 dp | 28 dp |
| Blur sigma | 16 | 20 |
| Fill | Original creamCard alpha .12 light / .18 dark | Original .88 light / .86 dark |
| Rim/shadow | Original .7 dp rim, exact empty shadow list | Original overlay rim and shadows |
| Menu content opacity | 0 | 1 |

For both directions, `t=clamp(p,0,1)`, rectangle is
`Rect.lerp(triggerRect,expandedRect,t)`, radius is `25+3*t`, content opacity is
`clamp((t-.35)/.65,0,1)` and compact icon opacity is `clamp(1-3*t,0,1)`.
Flutter normalizes the compact 25 dp radius to fit its 48×48 bounds (24 dp
effective radius). Material parameters follow the same progress in reverse.

| Spring parameter | Opening | Closing |
| --- | --- | --- |
| Target | 1 | 0 |
| Mass | 1 | 1 |
| Stiffness | 320 | 500 |
| Damping ratio | .9 | .9 |
| Damping coefficient | approximately 32.199 | approximately 40.249 |
| Distance / velocity tolerance | .001 / .01 | .001 / .01 |
| Interruptions | Current progress and velocity | Current progress and velocity |

The raw underdamped spring can slightly cross an endpoint; geometry/material
progress is clamped to prevent a panel larger than the approved endpoint or
smaller than its trigger. Reduced motion changes directly to the endpoint and
performs bounded route cleanup without an animated geometry transition.

## Measured opening and closing

These are actual Flutter RenderBox and GlassSurface measurements, not CSS or
values reconstructed from a GIF. Both light and dark have 41 samples per
direction at 16 ms clock intervals (164 total). The largest deviation from the
same rectangle equation is **5.69×10⁻¹⁴ dp**; radius and blur deviation is at most
**3.56×10⁻¹⁵**. Both directions pass the same geometry-path test.

| Direction | ms | Raw p | x dp | y dp | width dp | height dp | radius dp | Owner |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| opening | 0 | 0.000000 | 320.000 | 14.000 | 48.000 | 48.000 | 25.000 | overlay |
| opening | 32 | 0.116529 | 292.033 | 20.759 | 76.666 | 83.192 | 25.350 | overlay |
| opening | 64 | 0.334012 | 239.837 | 33.373 | 130.167 | 148.871 | 26.002 | overlay |
| opening | 96 | 0.544221 | 189.387 | 45.565 | 181.878 | 212.355 | 26.633 | overlay |
| opening | 160 | 0.826881 | 121.549 | 61.959 | 251.413 | 297.718 | 27.481 | overlay |
| opening | 320 | 0.997422 | 80.619 | 71.850 | 293.366 | 349.221 | 27.992 | overlay |
| opening | 416 | 1.001487 | 80.000 | 72.000 | 294.000 | 350.000 | 28.000 | overlay |
| opening | 640 | 1.000000 | 80.000 | 72.000 | 294.000 | 350.000 | 28.000 | overlay |
| closing | 0 | 1.000000 | 80.000 | 72.000 | 294.000 | 350.000 | 28.000 | overlay |
| closing | 32 | 0.832616 | 120.172 | 62.292 | 252.824 | 299.450 | 27.498 | overlay |
| closing | 64 | 0.556546 | 186.429 | 46.280 | 184.910 | 216.077 | 26.670 | overlay |
| closing | 96 | 0.326725 | 241.586 | 32.950 | 128.374 | 146.671 | 25.980 | overlay |
| closing | 160 | 0.082949 | 300.092 | 18.811 | 68.405 | 73.050 | 25.249 | overlay |
| closing | 320 | -0.001522 | 320.000 | 14.000 | 48.000 | 48.000 | 25.000 | overlay |
| closing | 416 | 0.000000 | 320.000 | 14.000 | 48.000 | 48.000 | 25.000 | overlay |
| closing | 640 | 0.000000 | 320.000 | 14.000 | 48.000 | 48.000 | 25.000 | original button |

Closing reaches a real compact paint before removal (raw spring settles at zero
at 416 ms in this fixture; original button is present by the 640 ms sample).
The differing opening/closing times reflect the faster closing spring; their
geometry path is identical. Full traces and CSV are in `geometry/`.

## Visual comparison — actual pixel results

Before PNGs are original production Flutter captures, reused only after SHA-256
verification of all 147 library files, four fixture/font/setup files and 294
tracked assets/shaders against their earlier capture provenance. Final after
captures bind 152 production/fixture files and verify they stayed unchanged
during rendering. The before design was not recreated or mocked.

| Comparison | Changed pixels | Maximum channel difference |
| --- | --- | --- |
| 14 full closed/dismissed/Profile pairs | 0 | 0 |
| Floating Home navigation, six measured crops | 0 / 177,840 | 0 |
| Desktop rail, six measured crops | 0 / 432,000 | 0 |
| Compact overlay→original button, both directions × light/dark | 0 / 9,216 | 0 |
| Light expanded menu, exact 294×350 crop | 518 / 102,900 | 2 / 255 |
| Dark expanded menu, exact 294×350 crop | 25 / 102,900 | 1 / 255 |
| Desktop light expanded menu | 689 / 102,900 | 2 / 255 |
| Desktop dark expanded menu | 367 / 102,900 | 1 / 255 |

The reduced-motion expanded crops match the corresponding normal-motion counts.
All six expanded menu rectangles are exactly identical to their originals.
The small expanded-menu differences are confined near the top edge; the likely
cause is removal of the old trigger from the backdrop sampled by glass (an
inference from the location and unchanged authored material). The menu pixels
are therefore **not claimed to be identical**. Contents, layout and authored
glass endpoints are preserved.

Across all 20 full-frame comparisons, 13,150 of 12,384,240 pixels differ. The six
open full frames intentionally hide the old trigger, as required to avoid two
visible sources, so their full-frame maxima also include that removed icon.
These full-frame figures must not be confused with navigation or menu crop data.
See `VISUAL_COMPARISON_RESULTS.json` and comparison PNGs for every measurement.

The archive contains four real Flutter-rendered opening/closing GIFs in light
and dark, original selected PNGs and stage sheets. GIFs use 192 colors, 10 ms
timestamp resolution and a 700 ms final hold; there is no synthetic tweening or
time dilation. Each direction uses 41 sampled source frames, with identical
settled frames coalesced by the GIF encoder. The original raw sequences remain
locally in `.codex-review/home_menu_true_morph/screenshots/after/`; they are
excluded from the compact ZIP. Trace rows identify the included GIF and source
frame index, distinguishing that from the encoded frame index.

## Validation

| Check | Final result | Evidence |
| --- | --- | --- |
| Focused morph interactions | 79 passed, 0 failed, 0 skipped | `test_results/focused_final.log` |
| Actual semantic-tree case | 1 passed independently; also included above/full suite | `test_results/semantic_case_final.log` |
| Full `flutter test --no-pub --reporter expanded` | 1235 passed, 333 skipped, 0 failed | `test_results/full_test_final.log` |
| Related Home/localization/haptic regressions | 79 passed, 10 existing opt-in capture cases skipped; final helper rerun | `test_results/related_regressions_final.log` |
| Actual Flutter evidence fixtures | 6 passed, 0 failed | `test_results/visual_final.log` |
| `flutter analyze --no-pub` | No issues found | `test_results/analyzer_final.log` |
| `flutter build web --release --no-pub` | Passed | `test_results/web_release_final.log` |
| `git diff --check` | Passed | `test_results/diff_check_final.log` |
| Protection audit | Passed; no unexpected/missing files | `PROTECTED_FEATURES_AUDIT.md` |
| Android device check | No connected device; hardware pending | `test_results/android_devices_final.log` |

Focused coverage includes measured glass geometry and radius both ways; repeated
reversals with velocity; one surface and hidden original trigger; normal native
dismissals and retap; exactly-once navigation; focus; actual semantic clipping;
initial/live reduced motion; disposal; bulk stack unwind; settled width and
height resizing; haptic silence; and all 48 palette/mode/locale fixtures. The
full suite also validates existing scrolling, story navigation, readers and
prior spring/haptic integrations. It was run once on the completed functional
implementation before analyzer-only cleanup of constructor assignment syntax,
one brace and an exact one-method ChangeNotifier adapter. No animation, geometry,
navigation or callback logic changed in that cleanup. The checker in
`ANALYZER_CLEANUP_EQUIVALENCE.json` permits only those exact token rewrites and
requires every other full-suite source file to remain byte-identical. Final
focused/related tests, analyzer, captures and Web build validate the final helper.
Both full-suite and final source hash manifests accompany the archive; the
expensive full suite was not repeated for those enumerated cleanup rewrites.
The four actual Flutter GIFs from the final helper are byte-identical to their
pre-cleanup captures; see `ANALYZER_CLEANUP_RENDER_COMPARISON.json`. The frozen
full-suite helper and exact equivalence checker are included under
`validation_inputs/` and `validation_tools/`.

The skipped cases are existing opt-in evidence fixtures; the six required new
captures were explicitly run. Preliminary failures were fixture assumptions:
reduced-motion cleanup timing, cached debug semantics annotations, and a
semantics handle disposed after the framework's end-of-test check. Those
fixtures were corrected; final assertions and cleanup all pass. No failing
result is presented as a successful final run.

Host tests emit existing optional Google Fonts/native audio fixture diagnostics.
The successful standard Web release retains existing `flutter_tts` Wasm
dry-run warnings; a Wasm release is not claimed. The complete logs accompany
the archive. Flutter 3.47.7 / Dart 3.13.5 were used. Source hashes for all 271
library/test/tool Dart and pubspec files bind the final validation state after
that cleanup, with the separate full-suite source snapshot retained.

## Protection and limitations

Entire Profile, floating Home navigation (including all animation/gesture source),
desktop rail, Page Curl, Vertical Flow, compact page wheel and its direct haptics,
comic magnifier, reader engines, shared spring physics, existing haptic service,
Search/Settings/About H2B work, themes, stories and saved-data services retain
their task-entry bytes. Shared Home navigation/controller source is exact;
the audit normalizes only the dedicated anchor integration and explicitly checks
the new idempotent dismissal delegate. Original menu row and destination code
remains exact. See per-file hashes and section checks in the protection report.

Physical Android feel, TalkBack, predictive-back gesture and UI/raster performance
remain unverified. No phone is available; no Android build retry or old APK is
used as hardware proof. Layout changes are confined to the menu, but actual
geometry and blur interpolation still need device profiling before an FPS claim.

A viewport width change during an already moving transition retains the captured
source rectangle to preserve that path; a relocated button can therefore require
a position adjustment at handoff. Settled resizing remeasures the actual anchor
before closing and is tested. External bulk stack unwinds use the immediate
cleanup exception described above. These limits do not affect the demonstrated
fixed-viewport bidirectional morph or its normal dismissal paths.

## Changed files and review locations

| File | Change |
| --- | --- |
| `lib/screens/home_screen.dart` | Dedicated trigger anchor, presentation invocation and guarded dismissal delegate |
| `lib/widgets/home_utility_menu_route.dart` | One reversible spring, real geometry/material morph and lifecycle/accessibility handling |
| `test/home_utility_menu_spring_test.dart` | Adapted superseded scale tests; 79 focused cases |
| `docs/HOME_MENU_TRUE_MORPH_REPORT.md` | This report |
| `tool/home_menu_true_morph_review_test.dart` | Real production Flutter media/geometry capture |
| `tool/audit_home_menu_true_morph.py` | Entry-tree and protected-feature audit |
| `tool/build_home_menu_true_morph_review_package.py` | Compact offline archive and integrity verification |

Exact ZIP: `F:\KJ\Program\balnadu\.codex-review\share\Balnadu_Home_Menu_True_Morph_Review.zip`.
Extract and open `index.html`; all review links/assets work offline. The ZIP
contains source copies and a task-entry diff, this report, animation specification,
Android checklist, media, geometry, validation logs, per-file hashes and protection
audit. Its verifier enforces less than 30 MiB, CRC, safe extraction, complete SHA-256
manifest, offline assets, all four identical compact handoffs, unchanged navigation
crops and successful shared geometry paths. Final archive size/hash are recorded
beside it in `Balnadu_Home_Menu_True_Morph_Review_verification.json`.

Local gallery: `F:\KJ\Program\balnadu\.codex-review\home_menu_true_morph\review\index.html`.
Local report: `F:\KJ\Program\balnadu\docs\HOME_MENU_TRUE_MORPH_REPORT.md`.
No commit, push or deployment was performed.
