# H2B — Search, Settings and About/FAQ haptics

H2B extends the existing optional Android feedback to the approved ordinary actions and actual selection changes. It also replaces the long App Touch Feedback explanation with the three exact supplied descriptions. The existing H1 service and H2A story-action owners are preserved. No H3 success/warning integration, dependency, commit, push or deployment is included. Physical Android verification remains pending unless recorded separately below.

## Working-tree baseline and scope

The entry snapshot contains **1,101 files**, including completed, uncommitted Steps 3–4, H1 and H2A. It was captured at `2026-10-24T21:03:39.112206+00:00`; Git HEAD alone is not the baseline. Every baseline file is rehashed for the protection audit.

Eight existing production files change: `lib/screens/search_tab.dart`, `lib/screens/settings_screen.dart`, `lib/screens/about_page.dart`, `lib/widgets/theme_picker.dart`, `lib/widgets/language_toggle_button.dart`, `lib/widgets/reading_style_selector.dart`, `lib/data/haptic_settings_translations.dart`, and `lib/utils/request_accepted_haptic.dart`. No production file or package is added.

One historical test file, `test/h2a_haptic_integration_test.dart`, receives a narrowly required update: Search View All is now an explicitly approved H2B action, so its obsolete silence assertion is removed from the otherwise preserved Home utility/navigation/Profile exclusion test. All seven H2A production-target tests remain intact. Its newly generated regression trace is redirected into the H2B evidence directory to retain the original H2A evidence.

New focused tests and visual/audit/package tools are listed exhaustively in `CHANGED_FILES.txt`. The H2B-only patch compares to the entry working tree and does not attribute earlier uncommitted changes to this phase. Earlier reports and review ZIPs are retained.

The four requested skills were applied: apple-design, animate, emil-design-eng and animation-performance. Haptics confirm the accepted causal action; existing pointer-down springs remain visual only. No animation, material, card redesign or spring retuning was added.

## Before and after

| Before | After | Purpose |
| --- | --- | --- |
| Existing Search/Settings/About callbacks and springs | The same native callbacks plus one optional light or selection request at their action owner | Add deliberate tactile feedback without delaying the action |
| Shared theme/language/reading-style controls | Explicit `enableHaptics: false` default; only Settings opts in | Preserve readers and other shared consumers |
| Long App Touch Feedback hint plus supported-action paragraph | One exact localized compact hint; supported-action paragraph removed | Let the existing card shrink naturally |
| Default-Off, device-local preference and central H1 policy | Byte-identical preference/service implementation | Preserve eligibility, persistence, spacing and failure handling |

## Exact action mapping and ownership

| Screen / control | Event | Owner and acceptance condition |
| --- | --- | --- |
| Search main story result | `light` | Existing parent InkWell callback; then the same Story Reader route/story/resume state |
| Search nested Read Comic | `light` | Its own child InkWell callback; native gesture arbitration prevents parent activation |
| Search View All | `light` | Existing native button callback before the same All Stories route |
| Search clear | `light` | Page-local callback checks a nonempty query/controller value, calls the unchanged clear method, then requests once; stale empty clear stays silent |
| Search virtue/character/festival chips | `selection` | Page-local toggle owner compares membership before and after the unchanged independent multi-select operation |
| Settings color-theme entry | `light` | Existing native entry callback before its original sheet |
| Settings reading-style entry | `light` | Existing native entry callback before its original sheet |
| Settings language trigger | `light` | Native popup `onOpened`, explicitly opted in by Settings; disabled/locked trigger never opens |
| Theme Done | `light` | Explicit Settings opt-in, then the original sheet dismissal |
| Settings About entry | `light` | Existing callback before the same About route |
| Palette, Light/Dark/System, text size, line spacing, reading style and narration gender | `selection` | Compare the live current preference to the accepted enum before invoking its unchanged original setter; already-selected values still follow original setter behavior but request nothing |
| Settings language choice | `selection` | Settings-only callback rechecks the live parent lock and supported locale, compares current locale, then invokes the unchanged language setter; rejected/locked/same choices request nothing |
| Three About contributor links | `light` | One local accepted action used by the existing native InkWell and semantics action; original URLs retained |
| FAQ entry | `light` | Existing entry callback before opening the unchanged sheet |
| Contact Support / Report an Issue | `light` | Existing callbacks before the original email helpers; addresses and localized subjects unchanged |
| Share Balnadu | `light` | Existing activation, only when the original share busy guard permits a new operation; original APK preparation/share helper is byte-identical |
| Open-source licenses | `light` | Existing callback before the original license page |
| Twelve FAQ headers | `selection` | Existing native header callback toggles its boolean expansion state, then requests once; answer animation/sheet behavior unchanged |

The theme gallery's **local Light/Dark preview remains excluded**. It changes only preview rendering and keeps its original interaction; the separate global Light/Dark/System preference is integrated. No single selection emits both event types. Opening a picker and choosing a different value are separate accepted actions.

`HAPTIC_CONTROLS_MATRIX.csv` distinguishes individually exercised controls from shared-template/policy coverage, existing wheel feedback, and protected/excluded controls. Tests mock external link/mail/share dispatch and assert the original payload; no real message or external share is sent.

## Compact App Touch Feedback card

| Locale | Exact description |
| --- | --- |
| English | Gentle vibration for buttons and selections on Android. |
| Hindi | Android पर बटन और विकल्प चुनने के लिए हल्का कंपन। |
| Kannada | Android ನಲ್ಲಿ ಬಟನ್‌ಗಳು ಮತ್ತು ಆಯ್ಕೆಗಳಿಗೆ ಸೌಮ್ಯ ಕಂಪನ. |

The title and its existing translations are unchanged. The three retired supported-action paragraph values are removed, as is their rendering. The existing unsupported-platform status remains a truthful status beside the one compact description. The switch stays disabled on unsupported platforms and retains its saved value.

Icon, switch, touch target, colors, radius, padding and Liquid Glass construction are preserved. The row has no fixed replacement height; text wrapping determines its natural size. No unrelated Settings row is redesigned. `COMPACT_SETTINGS_DESCRIPTION.md` records actual per-locale/width/text-scale/card measurements and aligned comparisons of the complete original Narration and Notifications cards.

Final geometry: at320 dp/normal text the English card shrinks **266→135 dp**, Hindi **226→95 dp**, and Kannada **274→111 dp**. At320 dp/160% text, Kannada shrinks **664→219 dp**. All24 primary fixtures preserve the **60×48 dp** native switch box, **24×24 dp** icon, original padding and radius. The earlier English preview crop was136 pixels high; final raw card geometry records135 dp. The complete 24-row height table is in the compact-description report. The separate layout test passes **192 combinations** of eight palettes, two appearances, three locales, two widths and two text scales.

## Service, gesture and callback safety

The existing `requestAcceptedLightHaptic()` implementation is preserved verbatim. A small `requestAcceptedSelectionHaptic()` is appended to the same helper, using the same optional GetX lookup, synchronous failure containment and fresh opaque `Object()` token. It adds no policy, driver, recognizer, state, queue, timer, listener or platform channel. Original action errors are outside the helper's catch block.

The sole service remains byte-identical: default Off; native Android/non-Web eligibility; 120ms global spacing; bounded deduplication with 128 tokens and two-second lifetime; foreground/lifecycle checks; one pending driver operation; safe sync/async failure handling; no queued retry or delayed replay. Confirmation/warning mappings remain silent. Off, unsupported platforms, cooldowns, busy drivers and errors may suppress dispatch while the UI callback still runs.

Requests originate only from existing accepted callbacks. Pointer-down, held highlighting, spring frames, build execution, scrolling and cancelled gestures emit none. The language popup retains its original deferred locale-commit flow after dismissal; the opt-in wrapper validates at that original commit owner. It does not add a haptic retry or frame listener.

The App Touch Feedback switch, all other native switches/sliders, reminder/permission controls, text input, export/import/cache/reset handlers, authentication, parent-gated operations, quizzes and notification channels remain uninstrumented. Selection state is checked at its existing owner, without replacing persistence. Reduced motion remains independent from the device haptic opt-in.

Recording traces distinguish semantic **request attempts** from **fake-driver dispatches**. A dispatched recording does not establish that a phone vibrated. Native gesture, callback, route, persistence and cancellation results are recorded separately in the focused evidence.

## Protection audit

**1,092 of 1,101 entry files are byte-identical**, exactly the eight approved production files plus the historical test adaptation changed, and no file is missing or unexpectedly changed. Of 146 entry library files, 138 remain byte-identical. No new library file is introduced.

Complete Profile, Home/nav/rail, existing Home and Story Detail H2A actions, reader engines, Page Curl, Vertical Flow, compact wheel/direct wheel haptic, magnifier/popup/zoom/pan, narration/progress, H1 service/preference/registration, parent security, authentication, cloud, backup schemas, story/FAQ translations, artwork and theme palettes are unchanged.

Within intentionally edited files, protected section comparisons preserve H2A All Stories, sensitive Settings data/notification/native-switch/slider handlers, reader language sheet, the original H2A light helper and About external URL/mail/APK-sharing helpers. Shared selectors default to no new haptics outside Settings; the reader-options branch remains unchanged.

`SpringPressFeedback` stays byte-identical: press scale .97, mass 1, stiffness 900, damping ratio 1; release stiffness 500, ratio .78. Steps 1–4 visuals and native activation behavior remain. Source hashes do not substitute for measured visual comparisons or hardware evidence.

## Actual rendered evidence

Final baseline and after runs each pass **44 fixtures**. The portable gallery contains **268 decoded PNGs**:38complete compact-card pairs (24 primary plus14 supplementary palette pairs),48complete adjacent-card comparisons and16 preserved-view comparisons, with comparable difference images.

- Preserved resting views: **0 changed /4,667,520 pixels** across 16 pairs, including the complete Home navigation crops.
- Home navigation separately: **0 changed /59,280 pixels** across two full bounds crops.
- All24 Narration card comparisons: **zero changed pixels**.
- The48 adjacent Narration/Notifications comparisons together contain **453,980 changed /4,100,600 pixels**. The nonzero differences occur in12 normal text Notifications crops; **no channel differs by more than1 on the 0–255scale**. These cards retain their source and geometry while moving vertically after the preceding card shrinks. The small change is consistent with the new placement over the unchanged background, an inference from geometry/source rather than a claim of exact pixel equality.
- Shortened cards intentionally have different heights, so direct same-size pixel subtraction is undefined; their complete before/after surfaces are shown without rescaling or clipping.

Primary Settings capture viewports are2400 dp tall to show every complete original large-text card; supplementary palette viewports are1800 dp. Widths remain320/390 dp. Other preserved screen fixtures use their recorded normal viewport geometry. These are complete-card host captures, not a claim that a phone screen is2400 dp tall. The discarded1200 dp alignment experiment failed lazy neighboring-card queries in some baseline large-text fixtures; its logs are retained.

Before images render an isolated project whose **146 library hashes match the entry snapshot**; after images render the working tree. Production source was never reverted for screenshots. Captures use actual Flutter widgets, local fonts/artwork, fixture preferences and an injected no-op driver. They are host renders, not phone/browser recordings, haptic evidence or FPS measurements.

The initial capture fixture omitted Search's normal Material/Scaffold host; that tooling error is retained in a preliminary log and corrected in the final captures. Final card geometry and adjacent-card pixels are measured rather than assumed identical.

## Technical validation

| Check | Final actual result |
| --- | --- |
| Focused H2B tests | **54 passed,0 failed,0 skipped** (32 Search/About +22 Settings);52s runner /66.96s including startup |
| After test-only lint cleanup | **32 Search/About passed,0 failed,0 skipped**;25s runner /53.67s including startup; Settings code unchanged |
| Full repository tests | **1,156 passed,0 failed,333 skipped**;9m58s runner /615.04s including startup |
| Full Flutter analyzer | **No issues found**, exit 0;134.1s analyzer /149.62s including startup |
| Release Web build | **Passed**, exit 0;102.4s compiler /104.99s including startup; three existing Wasm dry-run warnings |
| Diff check | **Passed**, exit 0 |
| Final baseline / after screenshot suites | **44passed each**, zero final failures |
| Compact layout matrix | **192 fixtures passed** inside one focused test |
| Complete source audit | **1,101checked;1,092identical;9approved changes;0missing/unexpected** |
| Android hardware availability | Windows, Chrome and Edge only; **physical Android verification pending** |

The full count includes the focused tests; focused and full counts must not be added together. Skipped tests are not treated as passed. Existing H1 persistence/backup/cloud and H2A action tests, all spring regressions and protected reader/navigation/Profile tests run in the full suite.

Preliminary Search/About runs recorded 25 passed / 2 failed, then 26 passed / 1 failed. Fixture corrections aligned the mocked share method with the actual plugin and reset the SDK platform override inside the test body. A festival-only intermediate filter fixture exposed an unchanged one-pixel empty-result layout overflow with fallback fonts; the independent-toggle sequence was adjusted to retain matching results. Empty-result rendering is not claimed as newly fixed or newly exhaustively covered. No production layout or share-helper change was made.

Settings preliminary failures concerned route observation on the first frame and a retained lazy-list scroll offset across shrinking matrix fixtures. Tests observe the route push before widget mounting and reset fixture scrolling; no product fix was required. Preliminary and final logs remain in `test_results/`.

The first analyzer found one braces-style notice in a new Search/About test. It was fixed without changing assertions or production code; the final analyzer is clear and the affected 32 tests were rerun successfully. The final full run includes all 54 new H2B tests,47 H2A regression cases and51 H1 service/preference cases. Some existing host tests log unavailable native audio plugins while exercising their fallback behavior; no final test fails.

The release Web build reports the same three `invalid_runtime_check_with_js_interop_types` dry-run warnings in unchanged `flutter_tts` 4.2.5 (`flutter_tts_web.dart`104,105,107). The standard release succeeds; a Wasm release is not verified. No dependency update or warning suppression was performed. Physical phone vibration, actuator quality, OS settings and FPS cannot be inferred from these tests or renders.

The combined trace contains **160 semantic attempts versus121 fake-driver dispatches across 53 recorded scenarios**. The54thfocused test checks exact translation values/retired-key removal without creating an event scenario. Raw per-suite traces and the 47-case H2A regression trace are also included. Retained preliminary logs document the fixture issues; transient matrix-only iterations reused a log path, so a complete transcript of every fixture iteration is not retained.

## Review and remaining work

Portable review folder: `.codex-review/h2b_haptic/review/`; open `index.html`. Required source diff/tests, controls matrix, recorded traces, compact-card report, protected audit, Android checklist and final validation logs are included. ZIP: `.codex-review/share/Balnadu_H2B_Haptic_Review.zip`. Adjacent verification JSON records exact archive bytes/SHA-256 plus CRC, extraction, required-file, relative-link and per-file-hash results. No APK, Firebase credentials, signing material, secrets, user-data exports, build or dependency directory is included.

Reproduce with the existing Flutter SDK and `--no-version-check`, `--no-pub`: run the two new focused test files, `flutter analyze`, full `flutter test`, and `flutter build web --release --output=.codex-review/h2b_haptic/web_release`; then `git diff --check`. The baseline capture must use the saved entry source; changing a capture phase label against current code cannot recreate a before image.

Physical Android feel, system touch-feedback Off behavior, OEM silence, TalkBack and device frame timing remain pending without hardware. Follow `ANDROID_TEST_CHECKLIST.md`; no forced vibration workaround is proposed.

**H3 candidates only:** separately reviewed feedback after verified asynchronous results, with cancellation, stale-screen ownership and truthful completion semantics. Import/reset/auth/quiz/success/warning behavior is not instrumented by H2B. Stop after H2B; no H3 implementation, commit, push or deployment.
