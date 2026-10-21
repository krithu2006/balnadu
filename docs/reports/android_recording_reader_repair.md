# Reader repairs from the Android recording

Reference: `WhatsApp Video 2026-10-19 at 11.49.19 PM.mp4`, 118.23 seconds, 576×1296. Starting commit: `3a1dab6`. The working tree was clean when this request began.

## Findings and corrections

### Story Reader gesture handoff

The readers already mount the same `VerticalFlowView` and layered compositor. Their Next/Previous buttons already request the same 500ms page animation. The difference was the nested prose scroll path: a long Story Reader page consumed the gesture, accumulated overscroll, and requested a programmatic turn **after release**. The comic has no nested prose scroller, so its sheet already follows the finger continuously. Short prose and swipes outside the prose scroller also already worked.

The baseline production capture reproduces this distinction. During a held backward drag at the top of a long prose section, the manuscript position remains exactly `3.0` at the 25%, 50% and 75% pointer samples, with no accent edge. Only release starts the old transition. After the correction those same samples reach `2.75`, `2.50` and `2.25`, with overlapping painted sheets and the existing accent edge. The measured overlap heights are approximately 136dp, 291dp and 454dp. This evidence includes actual rendered production pages and geometry, beyond controller-only assertions.

`VerticalFlowProseController` now consumes the text's available scroll extent and forwards the remaining finger movement to the surrounding viewport in the same gesture. Reversal stays with that sheet; release uses the existing snap physics. Ordinary paragraph scrolling and narration-driven text scrolling do not initiate a turn. Reduced motion keeps its calm geometry. Outside Vertical Flow the controller follows the ordinary prose path, with unchanged Page Curl physics.

The recording also contains wheel scrubbing. A wheel jump intentionally positions directly and therefore cannot establish that a swipe compositor is missing. Long wheel jumps remain direct. No stale-APK explanation was assumed, and the approved scale, reflection, duration and compositor paint order were not changed.

### Comic illustration readiness

The image's loading/fade builder and the caption overlay column were siblings. Captions and magnifier targets appeared immediately, while an uncached image decoded and faded in for 260ms. The recording at 18.2 seconds shows opaque lettering over a pale, partially revealed illustration. The nearby-page warming code also kept a permanent set of visited indexes, so a later cache eviction could leave a revisited page unwarmed.

The decoded image frame now gates the **whole artwork-and-lettering stack**. Before readiness, only the existing theme-aware loading surface is painted; no detached caption or magnifier target is mounted. The decoded image and its correct lettering appear together. Image identity is keyed to the destination path, so a late obsolete decode cannot reveal an old page's overlays. The independent artwork fade was removed. Genuine errors show a distinct localized fallback in English, Kannada and Hindi, without a spinner or loose captions pretending the image is still loading.

The warming window remains the destination and its immediate neighbors, with destination priority. Flutter's cache deduplicates requests; removing the permanent visited set allows an evicted page to be warmed again. No book-wide preload, asset change, decode-size increase, dependency change or artwork geometry change was introduced.

### Chapter announcement audit

Comic chapter banners announce a **committed forward crossing out of a chapter**, including a wheel commit. Merely visiting a final page does not announce it. Backward navigation and wheel previews do not award completion. The toast itself awards no badge and changes no achievement rule.

The old suppression set lasted only until the reader closed. Reopening at saved progress could therefore replay earlier chapter celebrations after scrubbing backward and crossing forward again. It is now initialized with chapter boundaries already behind the existing furthest resume point. Tests preserve a first-time celebration, suppress same-session and reopened-reader revisits, and permit a genuinely new chapter announcement. Existing badges and progress remain intact. A completed comic intentionally clears its resume position and starts a fresh reading session; that existing re-read behavior is retained. No new storage key or backup schema was added.

The two approximate banner timestamps in the brief do not, by themselves, prove that the same chapter was announced twice. The demonstrated reopen/revisit defect was corrected without redefining completion.

### Wheel state audit

The wheel's preview is transient; its committed reader position remains authoritative. The recording shows explicit “Preview” labels while the older committed artwork stays visible, which is expected during scrubbing. The wheel widget, dimensions, colors, glow, snapping, haptics and counter design are byte-identical to the starting source.

An interruption regression did demonstrate a viewport bug: an external direct jump cancels an active drag, synchronously emitting an old `ScrollEndNotification`. That event could overwrite the newer destination and update GetX state during the build. The viewport now suppresses those obsolete notifications only while externally positioning. A production-reader test jumps during a prose handoff, continues the old pointer, and verifies that the destination and saved progress remain authoritative. Long jumps still avoid intermediate page commits.

## Genuine visual evidence

Open [the local review package](../../.codex-review/android_recording_repair/index.html). All new images come from production Flutter widgets, real fonts/artwork and pointer input in the host renderer. The videos encode original frames at 20fps, without generated/interpolated motion or illustration retouching.

- `story_before_after.mp4`: matched forward/backward gestures, reversal, fast swipe, arrow navigation and direct wheel jump; before on the left, after on the right.
- `story_backward_contact.png`: baseline held still versus the corrected layered handoff at the sampled fractions.
- `prose_forward.mp4`, `prose_internal.png`, and `illustrated_0/25/50/75/100.png`: long-prose edge handoff, natural internal scrolling and illustrated page transitions.
- `comic_control.mp4`: 96 matched frames with identical positions, sheet bounds, scales, accent state and page commits before/after.
- `artwork_readiness.mp4`: five distant wheel jumps with real JPEG bytes deliberately held, obsolete decoding, destination readiness, and Next/Previous while loading. All 26 audited frames have no orphaned caption targets.
- `magnifier_en/kn/hi_inside.png`, zoom captures and curl captures: the popup remains inside the illustrated frame, release dismisses it, pinch zoom resets, docking stays stable, and curl still turns normally.

`visual-audit.json` and the before/after JSON traces retain measured evidence. The review package includes the original recording frame used to diagnose the independent image fade. The rendered loading-state demonstration deliberately delays asset bytes; it is not a claim about a particular phone's decode duration.

Magnifier placement, opacity, geometry, source mapping and gestures were left unchanged. The optional transparency change was unnecessary. The permanent exterior comic shadow removal is preserved.

## Exact scope

Production files:

| File | Change |
| --- | --- |
| `lib/widgets/vertical_flow_view.dart` | Prose drag handoff and suppression of obsolete external-positioning notifications; approved sheet animation unchanged |
| `lib/screens/story_reader_screen.dart` | Connect narration's prose scroller to that handoff; text layout unchanged |
| `lib/screens/comic_reader_screen.dart` | Atomic image/lettering readiness, explicit failure state, bounded destination warming, and resume-aware announcement suppression |
| `lib/services/language_service.dart` | Three localized artwork-failure UI strings; no story text changes |

New tests: `test/story_prose_handoff_test.dart`, `test/comic_artwork_loading_test.dart`, `test/comic_completion_revisit_test.dart`, and the shared `test/reader_artwork_test_utils.dart` decode helper. Existing Chanakya compatibility, Chilataputra fallback, living-scroll and reader-wheel integration fixtures now wait for the real artwork under assertion or expect the explicit error fallback. No assertions were skipped to accommodate the change.

New evidence tools: `tool/android_reader_recording_review_test.dart` and `tool/android_reader_recording_review.py`. SHA-256 comparisons in `protected-sources.json` confirm that the manuscript sliver compositor, wheel widget, magnifier, Page Curl engine/shaders, settings service and progress service are unchanged. Narration logic, story assets, palettes, dependencies and saved-data schemas were not edited.

## Validation

| Check | Result |
| --- | --- |
| `flutter pub get` | Passed; dependency versions and lockfile unchanged |
| `flutter analyze --no-pub` | Passed, no issues; 100.9 seconds |
| New handoff and loading tests | 14 passed |
| Updated compatibility/completion fixtures | 18 passed |
| Living-scroll regressions | 8 passed |
| Wheel-reader regressions | 12 passed |
| Production visual sequences | 7 passed |
| Geometry/readiness audit | Passed: three held-drag fractions, 96 unchanged comic frames and 26 loading frames |
| Full test suite | Passed: 920 tests, 333 opt-in cases skipped, 0 failures; 8m 42s, one worker |
| APK release build | Passed, 297.5MB; 361.0 seconds |
| Web JavaScript release build | Passed; 169.4 seconds |
| `git diff --check` and Dart formatting | Passed; repeat at handoff |

The first full run passed 912 tests and skipped 333 but exposed eight fixture/test-lifecycle failures: two old loading/fallback assumptions, four magnifier tests accessing targets before decoding, one wheel integration doing the same, and a new controller test leaving its toast timer pending. These were corrected, their focused suites passed, and the final full run passed all 920 tests. The initial log is retained as `tests-first-attempt.log`; `tests.log` is the successful final run.

Build warnings: existing Kotlin Gradle Plugin migration warnings and optional WebAssembly dry-run incompatibilities in `flutter_tts`. The normal JavaScript Web release succeeded. No tooling or dependency upgrade was made.

The in-app browser tool was unavailable (`failed to write kernel assets`). A noninteractive headless Chrome smoke capture fetched the release JS and assets but captured the startup loading surface, so it does not establish interactive Web reader acceptance. Automatic approval review rejected the separate Chrome debugging launch with `blocked by policy`; it was not retried through another mechanism. Host-rendered visual evidence remains the functional visual acceptance evidence available here.

## APK and Android status

Output: `build/app/outputs/flutter-apk/app-release.apk`.

SHA-256: `13420bf9fcd7c44037feb7be06dfe2a4d6dfbfc862b091af31a4756d4f3966d8`.

Modified: `2026-10-19T19:35:45.8834812Z` (20 October in India). Size: 311,993,007 bytes. Signature verification succeeded with the existing certificate. All three AOT architectures contain the new prose controller and artwork-readiness/failure markers alongside the existing wheel/manuscript markers. `fresh-apk.json`, `apk-signature.txt` and `compiled-features.json` record these checks.

**ANDROID RUNTIME VERIFICATION PENDING.** `adb devices -l` shows no connected physical phone. The supplied recording proves the original Android symptoms; these new host captures do not prove the repaired behavior on that phone. No app was uninstalled, user data cleared, signing key changed, commit created, push performed or deployment made.
