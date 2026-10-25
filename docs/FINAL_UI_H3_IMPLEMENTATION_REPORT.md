# Balnadu — final Home UI polish and H3

The three requested improvements are implemented in the preserved working tree.
This report compares against task entry, including the already completed true
morph, H1/H2A/H2B and Step 1–4 spring work. It does not attribute those earlier
uncommitted changes to this task. HEAD remains
`07d91fba4c4e6df3a9c3a07805d220d30d071f20`; no commit, push or deployment.

| Area | Before | After | Production files |
| --- | --- | --- | --- |
| Home menu glass | Intermediate tint weakened while geometry contracted | Earlier material development keeps one visible glass object; endpoints and the reversible path remain exact | `lib/widgets/home_utility_menu_route.dart` |
| Home pinned logo | Scrolling story text/artwork remained visible behind the fixed logo | A bounded, theme-aware paint layer smoothly becomes opaque behind the unchanged logo | `lib/screens/home_screen.dart`; new `lib/widgets/home_scroll_under_header.dart` |
| H3 verified outcomes | Confirmation/warning mapping intentionally silent | Four documented event types use the existing central service after verified acceptance/failure, with one-shot ownership | `lib/main.dart`, `lib/services/balnadu_haptic_service.dart`, `lib/screens/quiz_screen.dart`, `lib/screens/interactive_quiz_screen.dart`, `lib/screens/settings_screen.dart`; new `lib/utils/verified_haptic_operation.dart` |

## Fix 1: material refinement

Only the fill interpolation uses `Cubic(.23,1,.32,1)` on the existing spring
progress. Rectangle, radius, blur, rim, shadow, content opacity, dismissal,
velocity continuity, focus and reduced-motion logic remain unchanged. Opening
mass 1/stiffness 320/damping ratio .9 and closing mass 1/stiffness 500/ratio .9 are
the original values. Shared spring-button physics are untouched.

Actual light fill alpha at progress .25/.50/.75 rises from .310/.500/.690 to
.710/.854/.878; dark rises from .350/.520/.690 to .708/.837/.858. Original
compact and expanded endpoints retain their exact appearance.

At 390×844, trigger bounds are [320,14,48,48] and menu bounds [80,72,294,350]. Both
directions use the original Rect.lerp and radius 25→28. Captured before/after
geometry is identical, with maximum equation error ≤5.69e-14 dp. All four compact
handoff crops have 0/9,216 changed pixels. Resting Home, menu and navigation
captures have zero differences. Quarter-progress screenshots use natural spring
timestamps; GIF frames are real Flutter renders, not image interpolation.

See `FIX1_MORPH_GLASS_REPORT.md`, four light/dark opening/closing GIFs,
`FIX1_VISUAL_RESULTS.json` and `geometry/`.

## Fix 2: Home-only pinned header

The original scrollable, logo artwork/size/position, menu button, cards, padding,
callbacks, controller and physics are preserved. A short RepaintBoundary with
IgnorePointer/CustomPainter observes outer vertical scroll notifications and
reads the existing position at paint time for first-frame restored offsets.
Smoothstep over 0–24 dp increases the theme-background band; it is opaque through
64 dp and fades to transparent at 88 dp. At offset 0 it paints nothing. There is no
added blur, ticker or whole-Home rebuild per scroll frame.

Same-offset comparisons use 0,16,500,600,0 dp. In light and dark, top and return-top
full screens are identical: 0/329,160 changed pixels. At every matched offset,
floating-navigation crops are identical: 0/29,640. Logo bounds remain
[22,14.5,112.82323856613102,47], header[22,14,346,48], button[320,14,48,48].
The logo/clear-header crop [0,0,300,64] is identical across offset 500 versus 600
despite different underlying cards: 0/19,200 changed pixels in both appearances.

The full-width band is not claimed identical across scrolling. The original
glass button retains small backdrop variations: light 882/24,960 changed pixels
(max channel difference 11), dark 761/24,960 (max 4), confined to the button.
Before the fix the same band changed 21,509 (light)/21,457 (dark) pixels. These
residual button pixels do not affect the logo.

The 26 visual fixtures cover all eight palettes/light/dark, English/Hindi/Kannada,
large text, compact/tablet/desktop and reduced motion. Menu anchoring while
scrolled is measured. The final four core fixtures are freshly rendered after
H3; the earlier 26-case matrix is bound by hashes proving no Home visual inputs
changed. The matrix is not represented as an unnecessary second capture run.
See `FIX2_HOME_HEADER_REPORT.md`, `FIX2_VISUAL_RESULTS.json`, source provenance
and the same-offset comparisons.

## Fix 3: narrow H3 event integration

The allowlist was written before Stage C implementation:

| Event | Verified boundary | Feedback |
| --- | --- | --- |
| Final quiz result accepted, in both existing quiz owners | Original `ProgressService.recordQuizResult` returned normally | Confirmation |
| Explicit Settings restore completed | Existing restore Future completed, progress modal dismissed, success-message branch reached | Confirmation |
| Existing backup validation rejected | Original size/empty/decode/schema/FormatException message branch | Warning |
| Existing import/restore failed | Original exception and user-visible failure branch | Warning |

Quiz confirmation means accepted final result; it does not claim durable saving
or cloud acknowledgement. The existing synchronous API starts unawaited writes;
that behavior is unchanged. Export/share initiation is not success. No generic
Snackbar hook, routine-answer feedback, retries or new business rule was added.

Named `HapticEventMapping.confirmedActions` maps confirmation to the existing
selection signal and warning to the existing light signal. H1's default mapping
and H2 selection/light behavior remain unchanged. All requests retain Android-only
physical dispatch, Web/desktop no-op, device-local default-OFF preference,
foreground guards, 120 ms global/500 ms status spacing, 2 s central token history and
one pending driver Future. Driver exceptions are safe and requests never queue.

`VerifiedHapticOperation` captures the existing service/scope and stable token
before deferred work, consumes one terminal outcome, checks the captured route's
current/mounted owner and invalidates on completion/disposal. Duplicates remain
consumed beyond token expiry. Settings permits fresh phase capture only at
explicit file acceptance and Restore acceptance, to accommodate OS-picker
lifecycle changes; background/resume or arbitrary Future completion never renews
eligibility. Cancels and late results stay silent.

See `H3_EVENT_ALLOWLIST.md`, `FIX3_H3_HAPTIC_REPORT.md` and the recorded policy
and real-owner traces. Those distinguish semantic requests, injected driver
dispatch and mocked platform methods. No trace claims physical vibration.

## Validation

| Final check | Result |
| --- | --- |
| `flutter analyze --no-pub` | Clean: no issues |
| `flutter test --no-pub --reporter expanded` | **1,358 passed; 333 skipped; 0 failed**, 626.61 seconds |
| Focused H2A/H2B, wheel/readers, magnifier, navigation and Profile regressions | **226 passed; 0 failed/skipped** |
| `flutter build web --release --no-pub` | Passed; regular JavaScript release output in `build/web` |
| `git diff --check` | Passed; Git LF/CRLF advisories only |
| Final production core captures | **4 passed**, all 194 PNGs byte-identical to the pre-cleanup captures |
| Palette/viewport/locale visual matrix | **26 passed**, bound to final Home inputs by source hashes |
| Protected source audit | Passed: 1,111/1,118 entry files byte-identical; seven planned changes; no missing/unexpected files |
| Frozen validation source | All **278 Dart/pubspec files** unchanged through final validation |
| Physical Android testing/profiling | Pending: no connected device |

The 333 skips are unchanged opt-in capture/export fixtures: Chanakya 213,
Vidyucchora 84, visual polish 26 and Home golden exports 10. Their explicit
output/review settings are unset in the normal functional suite. All seven skip
declarations in those four files retain their task-entry bytes; no new test was
skipped or assertion disabled. The task's own 30 actual Flutter visual fixtures
were run explicitly.

The Web build reports existing `flutter_tts` 4.2.5 WebAssembly dry-run warnings.
Its regular JavaScript release build succeeds; WebAssembly support is not claimed.
Host test logs include existing font-fetch-disabled/optional platform messages;
the executed assertions pass. These diagnostics were retained rather than changing
protected dependencies or unrelated test infrastructure.

Stage A passed 81 focused cases. Stage B passed 179 focused cases, including 61
new header cases and the 79 existing menu cases plus chrome/navigation checks.
Stage C passed 85 policy/H1 cases (34 new policy, 37 existing service, 14 H1 settings),
then 26 actual owner cases. The corrected OFF trace was regenerated with 34/34
policy cases passing. Final logs and source hashes are included.

Earlier test-harness failures are disclosed: Stage A used exact floating Rect
equality and was corrected to 1e-7 dp coordinate tolerance; an interim header
fixture called a draft painter field instead of its final callback. The first
owner run used pumpAndSettle while existing confetti intentionally repeats and
looked up lazy controls before scrolling them into view; bounded pumps and the
established scrollUntilVisible pattern corrected the fixtures. Geometry,
pixel, driver-count and business-result assertions were retained. Successful
stage results were recorded before proceeding. The initial global analyzer also
reported one unused test import and two missing braces in the capture tool's
JSON-write guards. These test/tool-only issues were corrected; exact original
hash reconstruction documents the cleanup. Analysis and all four core capture
fixtures were rerun, reproducing all 194 original PNG bytes. Final logs exclude failed
attempts; the complete attempt logs remain locally under the task evidence root.

## Protection, files and limits

All 1,118 task-entry files are rehashed: 1,111 byte-identical, seven authorized
existing files modified, no missing or unexpected files. New task files are two
production widgets/helpers, four test files, three capture/audit/package tools
and two Markdown reports. `CHANGED_FILES.txt` enumerates every path and
`source/FINAL_UI_H3.patch` is relative to the actual task-entry working tree.

Entire Profile, Home floating-navigation/desktop-rail source, shared springs,
Motion Lab, readers, Page Curl, Vertical Flow, direct page-wheel haptics, comic
magnifier, narration/progress, Search/About, device-local preference/translations,
themes/languages/stories, authentication/security, backup transaction/schema,
cloud and notifications retain the entry bytes or explicitly audited original
sections. The two Home visual changes are measured separately from source
equality. H3 result owners change only tactile presentation.

No Android device is connected. Physical haptic feel, native TalkBack/predictive
Back and mid-range frame-time profiling remain pending in
`ANDROID_TEST_CHECKLIST.md`. No FPS or hardware result is invented. No costly
Android build was repeated, dependencies upgraded, caches deleted or permanent
environment settings changed.

Review folder: `.codex-review/final_ui_h3/review/`; open `index.html` offline.
ZIP: `.codex-review/share/Balnadu_Final_UI_H3_Review.zip`, limited to 30 MiB.
Final packaging verifies CRC, safe extraction, every manifest hash and all HTML
assets. Raw capture sequences and the full attempt audit trail remain locally
under `.codex-review/final_ui_h3/` and are omitted from the compact ZIP.
