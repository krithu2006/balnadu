# H2A — limited production haptic integration

H2A connects optional, gentle light feedback to the seven approved story-action families. The existing H1 service is the sole policy and driver system. Software integration and host validation are completed as recorded below; **physical Android verification is pending** because no Android device was connected. H2B is not implemented. No commit, push or deployment was performed.

## Baseline and exact changes

The baseline is the working tree captured before H2A production edits, at `2026-10-24T20:30:56.507084+00:00` (25 October locally). It contains **1,094 files: 1,067 tracked and 27 already untracked**. Completed Steps 3–4 and H1 were already uncommitted. Git HEAD `07d91fba4c4e6df3a9c3a07805d220d30d071f20` is recorded for context, not used alone to attribute these changes.

Exactly four existing production files changed, and one production helper was added:

| File | H2A change |
| --- | --- |
| `lib/screens/story_detail_screen.dart` | Import the optional helper; add one request inside each original Read Story / Read Comic native action callback |
| `lib/screens/home_screen.dart` | Import the helper; add one request in `_HomeTab._openStory` and one in the existing continuation callback |
| `lib/screens/search_tab.dart` | Import the helper; add one request in `AllStoriesPage`'s page-local story-tile callback |
| `lib/data/haptic_settings_translations.dart` | Update only the hint and rollout description in English, Hindi and Kannada: six existing values |
| New `lib/utils/request_accepted_haptic.dart` | Optional GetX lookup, one existing-service `light` request with a fresh `Object()` token, and synchronous failure containment |

The helper is a thin call-site convenience, with no driver, policy, gesture recognizer, state, timer, queue, dependency or animation system. It does not throttle actions. It safely returns if the service is absent and contains lookup/request errors so optional feedback cannot prevent the original callback work.

New test/review files are `test/h2a_haptic_integration_test.dart`, `tool/h2a_haptic_review_test.dart`, `tool/package_h2a_haptic_evidence.py`, `tool/audit_h2a_protection.py`, `tool/build_h2a_haptic_review_package.py` and this report. `CHANGED_FILES.txt` contains the final complete project-file inventory. Generated baseline copies, traces, screenshots, logs and review output live in the already-ignored `.codex-review/h2a_haptic_integration/` directory. No prior report, ZIP, test or source was removed or restaged.

The four requested skills were read and applied: apple-design, animate, emil-design-eng and animation-performance. Feedback is tied to the accepted causal action; navigation does not wait for it. Existing pointer-down spring feedback, reduced-motion behavior, static child rendering and motion parameters remain untouched.

## Exact control mapping

All rows request `BalnaduHapticEvent.light`. The native InkWell accepts the action before the callback executes. There are **five call sites covering seven families**, with one owner per accepted activation.

| Screen / component | Event owner | Before | After | Navigation / verification |
| --- | --- | --- | --- | --- |
| Story Detail — Read Story `_LiquidActionButton` | `_LiquidReadingActions`' existing Read Story `onTap` | Original spring and prose-reader route | One optional light request, then the same route | Individually tested On / Off / held-cancel; prose resumes at fixture index 2 |
| Story Detail — Read Comic `_LiquidActionButton` | `_LiquidReadingActions`' existing Read Comic `onTap` | Original spring and comic-reader route | One optional light request, then the same route | Individually tested On / Off / held-cancel; comic resumes at fixture index 3 |
| Home — featured `HomeSpotlightCard` | `_HomeTab._openStory` | Original spring and selected Story Detail route | One optional light request before that route | Individually tested with Bahubali; selected story verified |
| Home — Explore `HomeLandscapeStoryCard` | `_HomeTab._openStory` | Original spring and selected Story Detail route | Same one-owner request | Individually tested with Parshvanath; other instances share the same unchanged callback template |
| Home — prose `HomeContinuationCard` | Home's existing continuation `onTap` | Existing prose/comic branch and saved-progress reader route | One request before the same branch | Individually tested; prose resumes at index 2 |
| Home — comic `HomeContinuationCard` | The same existing continuation `onTap` | Existing prose/comic branch and saved-progress reader route | One request before the same branch | Individually tested; comic resumes at index 3 |
| All Stories — `StoryListCard` | `AllStoriesPage`'s page-local `onTap` | Original spring and selected Story Detail route | One optional light request, then the same route | Individually tested with Shravanabelagola; other tiles share the page-local template |

The shared `_BannerSurface`, `HomeSpotlightCard`, `HomeLandscapeStoryCard`, `HomeContinuationCard` and `StoryListCard` implementations remain byte-identical. No haptic request was added to those shared widgets. Tests activate shared cards outside the approved owners and observe two original callbacks with zero haptic requests.

Home's top utility menu, utility-menu entries, floating navigation, desktop rail and Profile remain excluded. Search, including View All, its main cards, nested Read Comic, filters and clear-search, remains excluded. The co-located All Stories page is the sole change inside `search_tab.dart` besides its required import. All Stories has no filter controls; the unchanged Search controller retains filtering behavior.

## Timing, cancellation and tokens

1. Pointer-down produces only the existing spring compression.
2. The original native recognizer accepts the activation.
3. Its action owner calls `requestAcceptedLightHaptic()` once.
4. The unchanged H1 service immediately accepts or suppresses optional driver dispatch.
5. The original `Get.to` work runs immediately, without awaiting the driver or spring.

All seven targets are tested with a never-completing driver. Each accepted activation still pushes its original route on the first pumped frame. Selected story IDs and existing resume indices are checked independently. These are callback/route ordering assertions, not measured phone latency.

No request is emitted on build, spring frames, pointer-down, scrolling, transitions or long holding alone. A 916 ms held press followed by cancellation produces zero attempts, zero driver dispatches and zero routes for each target. Real Home and All Stories vertical drags and a Home continuation horizontal swipe advance their scroll positions while producing no request or navigation. Native activation remains the authority: if the existing native control accepts a tap on release after a hold, that accepted tap retains its original action and may request feedback. No separate long-press behavior was introduced.

Each invocation constructs a fresh opaque `Object()` token. The token is never cached on a widget or reused across genuine activations. There are no nested parent/child hooks. Each of the seven real activation tests observes exactly one request; existing action surfaces and shared consumers have no second hook.

The H1 service source and policy are byte-identical:

- **120 ms** global minimum spacing; **500 ms** optional-status spacing.
- At most **128** remembered tokens; **2-second** expiry.
- Accepted mapped tokens are consumed before busy/rate gates, preventing delayed replay.
- Android-only/non-Web eligibility, foreground check, default-Off preference and one pending driver operation.
- No queue, retry or late replay. Driver sync/async failures remain contained.
- Confirmation/warning mappings remain silent; no medium, heavy or forced vibration.

Recorded tests distinguish **semantic request attempts** from **fake-driver dispatches**. Off/platform/rate/background/in-flight suppression may allow the original action while producing no dispatch. Across the final 47 scenarios the recording contains **68 attempts and 15 fake-driver dispatches**; a dispatch is not proof of physical vibration.

The policy-boundary case dispatches at injected 0 and 120 ms; a genuine activation at 119 ms is suppressed, and replaying an earlier token at 240 ms remains suppressed. Eight invocations of the real Home native action owner create eight fresh tokens and one dispatch while preserving GetX's existing duplicate-route behavior (one actual route). Separately, a native card/helper harness receives ten touch gestures and retains ten callbacks in pending-driver, Off and throwing-service cases. This harness validates callback counts; it is not presented as ten physical taps navigating repeatedly through production routes.

Current H2A production actions have no disabled/loading state. Disabled silence is therefore verified indirectly with a native InkWell using the same spring/helper pattern and `onTap: null`; no invented disabled state was added to the app. The controls matrix labels this distinction.

## Settings and localization

App Touch Feedback remains **default Off**, stored under the unchanged raw device-local key `device_haptic_feedback_enabled_v1`. The Settings widget, setter, main registration, cloud/backup allowlists and profile-switch behavior are byte-identical. Turning the switch On or Off remains silent.

On eligible native Android, an accepted H2A action attempts one light event. Off allows the callback and suppresses driver dispatch immediately. Web and desktop suppress dispatch even with a saved On choice. Platform-policy host tests are not an actual browser/device vibration test. Standard Flutter Android feedback is reused; no forced workaround for an OEM or system setting is added. The system-setting matrix requires hardware testing.

Only the existing hint and rollout text were updated in each language:

| Locale | Hint | Limited rollout description |
| --- | --- | --- |
| English | Gentle vibration for selected story actions on supported Android devices. System, keyboard, notification and reader page-wheel feedback stays separate. | Only Story Detail’s Read Story and Read Comic, Home story cards and All Stories entries. |
| Hindi | समर्थित Android डिवाइस पर कहानी से जुड़ी कुछ कार्रवाइयों के लिए हल्का कंपन। सिस्टम, कीबोर्ड, सूचनाओं और रीडर के पेज-व्हील की प्रतिक्रिया अलग रहती है। | केवल कहानी के विवरण में कहानी पढ़ें और कॉमिक पढ़ें, होम के कहानी कार्ड और सभी कहानियाँ की प्रविष्टियों पर। |
| Kannada | ಬೆಂಬಲಿತ Android ಸಾಧನಗಳಲ್ಲಿ ಕಥೆಗೆ ಸಂಬಂಧಿಸಿದ ಕೆಲವು ಕ್ರಿಯೆಗಳಿಗೆ ಸೌಮ್ಯ ಕಂಪನ. ಸಿಸ್ಟಂ, ಕೀಬೋರ್ಡ್, ಅಧಿಸೂಚನೆ ಮತ್ತು ಓದುಗನ ಪುಟ ಚಕ್ರದ ಪ್ರತಿಕ್ರಿಯೆ ಪ್ರತ್ಯೇಕವಾಗಿರುತ್ತದೆ. | ಕಥೆಯ ವಿವರದಲ್ಲಿನ ಕಥೆ ಓದಿ ಮತ್ತು ಕಾಮಿಕ್ ಓದಿ, ಮುಖಪುಟದ ಕಥೆ ಕಾರ್ಡ್‌ಗಳು ಮತ್ತು ಎಲ್ಲಾ ಕಥೆಗಳ ಪಟ್ಟಿಯ ನಮೂದುಗಳಿಗೆ ಮಾತ್ರ. |

Titles, unsupported-platform text and save-failure strings are unchanged. The help copy does not claim that every button vibrates. Its extra explanatory text can intentionally change the Settings row's height; no Settings styling change was made.

## Protected features

**1,090 of 1,094 entry files remain byte-identical.** Exactly the four listed existing library files changed; restoring only the approved callback/import/string edits reconstructs each entire previous file to its exact raw entry hash. All **141 other baseline library files** and **26 other earlier untracked files** remain byte-identical. The earlier untracked translation map is the sole intentional copy update.

The complete Profile implementation, Home navigation widget and entire HomeController/HomeScreen navigation/rail tree, utility/menu implementation, Page Curl, Vertical Flow, compact wheel including its existing direct `selectionClick`, magnifier/popup/zoom/pan, narration and progress persistence are unchanged. Search's two complete sections hash identically. Story Detail's spring/material action subtree is unchanged; only the two approved outer callbacks gained a request. Other translations, stories, artwork, themes, Firebase/account data, dependencies and Android configuration are unchanged.

`SpringPressFeedback` remains byte-identical: scale **0.97**, mass **1**, press stiffness **900** with damping ratio **1.0**, release stiffness **500** with ratio **0.78**. There is no larger-card retuning, new spring, extra layout animation or motion system. Reduced motion still suppresses scale; an accepted eligible haptic remains controlled independently by the existing opt-in.

`PROTECTED_FEATURES_AUDIT.md`, `protected_source_comparison.json`, `approved_source_replacements.json` and `H2A_ENTRY_HASHES.json` provide the complete source evidence. Hash preservation is not used as a substitute for measured screenshot comparison.

## Actual Flutter visual evidence

The final before and after screenshot suites each pass **11 fixtures**. There are **23 matched full-screen pairs** and **58 decoded portable PNGs** including four complete-navigation before/after/diff crop sets.

- **16 resting non-Settings pairs: 0 changed / 5,266,560 pixels.** These cover Home top, Explore, both continuation positions, Profile, All Stories and Story Detail in light/dark fixtures.
- **Four pressed-state pairs: 0 changed / 1,316,640 pixels.** Home featured and Story Detail Read Story retain their original compression visuals in both appearances.
- Combined unchanged resting/pressed pairs: **0 changed / 6,583,200 pixels**.
- **Four complete Home navigation crop pairs: 0 changed / 118,560 pixels**, with identical bounds `(x=0, y=768, width=390, height=76)`. The separate full-screen comparisons also cover pixels beyond those widget bounds.
- Intentional full Settings viewport differences from the localized explanatory copy and wrapping are **160,451 English**, **219,829 Hindi** and **218,977 Kannada** pixels, each out of 329,160. These Settings views are not represented as pixel-identical.

`SCREENSHOT_COMPARISONS.json` records exact per-image counts and geometry. `EVIDENCE_QA_SUMMARY.json` confirms all 58 packaged PNGs decode. The final English, Hindi and Kannada Settings frames and dark pressed Story Detail were visually inspected for clipping at 390×844. Broader device/text-size behavior is covered by the existing full regression suite; these particular captures do not establish every possible layout.

The captures use the actual production widgets, original artwork/fonts and mock local fixture data at 390×844. Before images are rerendered from an isolated project whose 145 baseline library files match the pre-H2A manifest; after images use the current working tree. This avoids changing or reverting production files to capture baseline evidence. `CAPTURE_SOURCE_PROVENANCE.json` records the source verification.

The original before capture passed 11 tests. A later pressed-state retry overlapped the production edit boundary and its output was discarded as ambiguous. The clean isolated baseline and final after runs replace those images. Preliminary fixture/setup logs remain explicitly labelled. A HomeController registration fixture error and isolated shader/package setup issues were corrected in review tooling, without production changes.

Pressed images show real spring-rendered states and are visual evidence only. Recording-driver traces establish software requests; no PNG or GIF proves vibration. No phone recording, GPU/frame-rate measurement or actuator-quality claim is made.

## Technical validation

| Check | Final actual result |
| --- | --- |
| Focused H2A production tests | **47 passed, 0 failed, 0 skipped**, exit 0; 23 seconds |
| Full `flutter test --no-pub --reporter expanded` | **1,102 passed, 0 failed, 333 skipped**, exit 0; runner 8m46s (545.71 seconds including startup) |
| Full `flutter analyze --no-pub` | **No issues found**, exit 0; analyzer 388.6 seconds (396.49 seconds including startup) |
| `flutter build web --release --no-pub` | **Passed**, exit 0; compiler 109.7 seconds (113.67 seconds including startup); three unchanged Wasm dry-run warnings |
| `git diff --check` | **Passed**, exit 0 |
| Clean entry-source baseline captures | **11 passed**, zero final failures |
| Current-source after captures | **11 passed**, zero failures |
| Complete working-tree source audit | **Passed**: 1,094 checked; 1,090 byte-identical; four approved changes; no missing/unexpected change |
| Scroll/navigation | Actual vertical Home/All Stories and horizontal continuation movement cancels haptics/routes; all seven accepted routes individually pass |
| Reduced motion | Accepted haptic independent of suppressed scale; existing spring regression suite passes |
| Android hardware | **Pending**: device detection found only Windows, Chrome and Edge |

The final focused suite covers all seven production action families individually with On, Off and held/cancelled presses; correct routes/stories/resume positions; both scroll axes; unsupported platforms; missing service; synchronous/asynchronous driver and optional-service errors; fresh tokens; busy-driver and 120 ms/dedup suppression; background/resume without replay; shared-consumer isolation; excluded utility/navigation/Profile/Search View All; and reduced motion.

Existing H1 tests exercise default/corrupt storage, silent preference toggling, persistence, profile/account switching, real backup/restore/reset exclusion and offline-backend cloud exclusion. The full suite also runs Steps 1–4 spring, reader, Profile/navigation and Search regressions. Focused counts are included in the full-suite count and must not be added again.

Preliminary H2A test run: **35 passed, 9 failed**, all caused by a fixture that seeded progress before looking for an unchanged featured-story key. Home correctly chooses a different featured story after progress exists. Restricting seeded progress to reader-target fixtures fixed the tests without a production change. A subsequent 44-case run passed before the three rapid native-gesture harness cases were added. All preliminary and final logs are retained. Final failures, warnings and limits are reported in the validation table rather than erased by reruns.

The standard release Web build succeeds. Its automatic Wasm dry run reports three `invalid_runtime_check_with_js_interop_types` compatibility warnings in the unchanged `flutter_tts` 4.2.5 dependency (`flutter_tts_web.dart` lines 104, 105 and 107), as in H1. No dependency change or warning suppression was performed, and a Wasm release is not verified. Some host tests log unavailable native audio plugins while exercising their existing fallback behavior; no final test fails. Skipped conditional review/other tests are not counted as passed checks.

The final full suite contains all 47 new H2A tests and all 51 existing H1 service/preference cases. H1 preference persistence/cloud/backup tests and Steps 1–4 spring regressions pass without changes to those files. Final commands ran with the existing Flutter 3.47.7 / Dart 3.13.5 SDK, `--no-version-check` and `--no-pub`; no dependency installation was performed.

## Reproduction and portable review

Use the existing verified SDK:

```powershell
$flutter = 'C:/Users/Lenovo/Documents/Codex/2026-10-21/files-mentioned-by-the-user-aashraya/work/flutter-sdk/bin/flutter.bat'
& $flutter --no-version-check test --no-pub test/h2a_haptic_integration_test.dart --reporter expanded
& $flutter --no-version-check analyze --no-pub
& $flutter --no-version-check test --no-pub --reporter expanded
& $flutter --no-version-check build web --release --no-pub --output=.codex-review/h2a_haptic_integration/web_release
git diff --check
python tool/audit_h2a_protection.py
python tool/build_h2a_haptic_review_package.py
```

The baseline screenshot capture must use the saved entry source, as documented in the provenance; running the harness against current code cannot recreate a before capture by changing the phase label alone.

Review folder: `.codex-review/h2a_haptic_integration/review/`. Open `index.html` for the offline image pairs and links. Exact mappings are in `HAPTIC_CONTROLS_MATRIX.csv`; recorded results are in `HAPTIC_EVENT_TRACE.json`; the Android checklist is `ANDROID_TEST_CHECKLIST.md`.

Shareable ZIP: `.codex-review/share/Balnadu_H2A_Haptic_Integration_Review.zip`. It includes all required reports, reviewable H2A-only source diff, focused tests, actual screenshots, validation logs and relative offline links. CRC, extraction, required entries, relative HTML assets and every packaged file hash are verified after packaging. Exact final size/SHA-256 are recorded in the adjacent `Balnadu_H2A_Haptic_Integration_Review_verification.json` and final response; an archive cannot contain its own final hash. No APK, keys, secrets, user-data exports, dependency or build directory is included.

## Remaining risks and H2B candidates

Physical Android actuator strength, timing, repeated-tap comfort, OS touch-feedback Off behavior, OEM/API variation, TalkBack and phone performance remain unverified. Follow the practical checklist on an installed build; report unsupported/silent effects honestly without forcing vibration. The existing page wheel remains independent of this new preference and should behave exactly as before.

Possible **separately approved H2B candidates only** are Search discovery/result/Read Comic/View All actions, genuine Search filter changes, selected Settings entries and discrete value changes, and About/FAQ actions. Their exact event semantics and nested ownership need review after Android feel testing. Native switches/sliders, Profile/navigation, protected readers and destructive/account/quiz flows remain outside this proposed ordinary scope. No H2B implementation was performed.
