# Android Vertical Flow and comic exterior shadow

## Confirmed correction

The unwanted settled comic shading came from two permanent `BoxShadow`s on the shared outer artwork decoration in `lib/screens/comic_reader_screen.dart`: an accent halo (42dp blur, 2dp spread) and a black shadow (18% opacity, 28dp blur, 1dp spread, 12dp downward offset). Both Page Curl and Vertical Flow inherit that decoration.

Only those two shadows were removed. The original black 4dp frame, 14dp radius, 11dp artwork clip, aspect ratio, artwork, captions and dialogue are unchanged. The manuscript compositor already removes its transient elevation and edge reflection when movement settles; that implementation is preserved.

Twelve matched production-reader comparisons cover 320dp, 390dp and 430dp, light/dark, and both reading styles. In every case the region immediately below the frame matches an isolated render-tree control that removes only the suspect decoration's shadows, with **zero RGB difference**. Frame bounds are identical. Artwork pixels outside the floating magnifier control are identical. At 430dp the overlapping glass control differs by at most 2/255 as its backdrop changes; no source artwork was edited.

Open [the visual review](../../.codex-review/reader_visual_bugs/index.html) for original full screenshots, frame-edge comparisons and four genuine matched motion videos. The videos contain real production Flutter frames driven by pointer events, without interpolation or image retouching.

Eight additional pixel checks cover the settled background after forward motion, Next/Previous navigation, pinch-zoom reset and wheel selection in light/dark mode. All eight match the clean settled background exactly. The complete audit therefore contains 20 pixel comparisons.

## Android investigation

No physical phone was visible to `adb devices -l`. The installed APK and accessibility state on the affected phone therefore remain unverified. The Android-specific root cause is **not confirmed**.

The starting local APK was the freshly built wheel-refinement release: SHA-256 `5d07931ee1f5a027f3f51cbabf9926ed5773d644231849d643d2704d0f65a437`, modified `2026-10-19T16:07:55Z`. Its ARMv7, ARM64 and x86-64 AOT libraries all contain `vertical_flow_viewport`, `vertical_flow_scale_`, `living_story_scroll_edge`, and `reader_page_wheel_counter`. Thus this local APK includes the approved compositor and current wheel. These markers do not identify what is installed on the user's phone or prove Android painting.

| Hypothesis | Evidence and remaining limit |
| --- | --- |
| Stale installed APK | Current local APK contains the compositor on all three ABIs. An archived pre-compositor APK exists from earlier work. No connected phone permits installed-file/hash comparison, so staleness on the affected phone is unconfirmed. |
| Different Android branch | Both readers select the same `VerticalFlowView` and `ManuscriptPageView` through the persisted reader style. No platform-specific rendering branch exists in either compositor. |
| Incorrect overlap or paint order | Real forward/backward drags at 25%, 50% and 75% produce overlapping painted bounds. Additional pixel tests verify that the incoming sheet actually covers the outgoing one in both directions, including reversal. |
| Clipping or GPU backend | Host pixels and production captures preserve overlap inside the viewport. Android/Impeller acceptance still requires a reliable Android runtime. No GPU cause is inferred. |
| Reduced motion/accessibility | Either `MediaQuery.disableAnimations` or `accessibleNavigation` deliberately selects calm, ordinary page geometry. Tests reproduce this behavior. The affected phone's settings remain unknown; these preferences are not overridden. |
| Magnifier/zoom gate | Existing gates stop turns while zoom or the magnifier owns interaction. Existing takeover, resume, zoom-reset and magnifier regressions remain part of validation. Idle normal reading uses the layered path. |
| Missing scroll progress | Production pointer captures reach the requested fractions; scales and painted geometry track those same positions without another animation controller. |
| Parent clip or hidden edge | Incoming paint overlaps the outgoing page, with an active leading-edge reflection in both directions. At rest the frame returns to identity and the reflection is absent. |
| Debug/release discrepancy | Fresh APK/Web builds and compiled feature markers are checked separately. Host captures alone do not prove release Android rendering. |
| Navigation bypass | Inner prose scrolling intentionally consumes gestures before its edge. Wheel jumps intentionally use direct page positioning. Paper swipes and Next/Previous exercise the full manuscript transition; these paths are captured separately. |

No demonstrated compositor defect justified changing the approved scale, highlight, duration, paint order or snapping. `vertical_flow_view.dart` and `manuscript_page_view.dart` remain byte-for-byte identical to this request's starting sources.

## Android runtime status

**ANDROID RUNTIME VERIFICATION PENDING.**

Windows reported WHPX acceleration available, so Android API 37 emulators were attempted. The initial read-only 2GB session booted, installed the starting APK and displayed Balnadu, but Pixel Launcher, Digital Wellbeing and Android System UI produced ANR/crash dialogs. A 4GB retry of that AVD was blocked by low C: disk space. An owned review AVD was then created under `.codex-review/reader_visual_bugs/review.avd` on F:, using read-only mode, 4GB RAM, four virtual cores and a 390dp viewport.

The first F:-based session booted and installed the starting APK. Guest mode, Home, Settings and the story detail screen were reached without those crash dialogs, and Vertical Flow was selected through the real settings UI. The emulator/adb connection ended before a reader transition could be captured.

A writable retry of the owned review AVD installed the **final release APK successfully with `adb install -r`**. Accessibility was disabled (`accessibility_enabled=0`) and animator duration was at its default (`null`). Guest mode, Vertical Flow, Light Mode and the comic reader were reached; the initial Night Owl badge dialog appeared over the reader. The emulator then disconnected before a swipe recording. A final 3GB/two-core resume preserved the installed app and guest state but repeatedly displayed **System UI isn't responding**, preventing reliable reader recording. The cause of these emulator exits/hangs is unconfirmed; it is not evidence of a Balnadu compositor or GPU defect.

The installed emulator `base.apk` was read back with Android's `sha256sum` and exactly matches the final release SHA-256 below (`android/final-installed-sha256.txt`). This rules out a stale APK on this review emulator; it does not establish which APK is installed on the affected phone.

These launch/navigation screenshots and package diagnostics under `.codex-review/reader_visual_bugs/android/` are diagnostic evidence, **not accepted Android motion or frame-shadow evidence**. No reliable Android reader recording was obtained. No physical phone was connected.

No app was uninstalled, user data reset, or signing key changed. The original AVD was not modified. The review emulator was stopped after the unsuccessful recording attempts. The separately created review AVD, its test guest state and captured diagnostics are retained on F:.

## Scope and protected work

The sole production correction for this request is in `lib/screens/comic_reader_screen.dart`. Previous uncommitted wheel/footer work was preserved. Starting-file SHA-256 evidence is in `.codex-review/reader_visual_bugs/starting-sources.json`.

New support files for this request:

- `test/vertical_flow_paint_test.dart`: overlapping paint/pixel tests in an Android theme configuration, both directions, reversal, reduced motion and accessible navigation.
- `tool/reader_visual_bug_review_test.dart`: production captures, geometry traces and isolated shadow control.
- `tool/reader_visual_bug_review.py`: pixel audit, genuine motion comparisons and review gallery.
- `docs/reports/android_vertical_flow_comic_shadow.md`: this report.

The page wheel's size, appearance and logic, Page Curl and shaders, manuscript engines, magnifier, zoom, narration, progress, bookmarks, settings, languages, themes and story assets were not edited for this correction.

## Validation and outputs

| Check | Result |
| --- | --- |
| `flutter pub get` | Passed; dependency files unchanged |
| `flutter analyze --no-pub` | Passed: no issues, 93.5 seconds |
| `flutter test --no-pub --concurrency 1` | Passed: 904 tests, 333 opt-in visual cases skipped, 0 failures; 9m 28s; temporary storage on F: |
| Focused host paint/compositor/flow tests | 10 passed |
| Production captures | 16 before + 16 after passed |
| Pixel and motion audit | 20 pixel comparisons and 4 matched motion sequences passed |
| Optional Chrome pixel tests | Blocked before test execution: Flutter test server returned 404 for local CanvasKit JS/WASM. Browser diagnostics and the SDK handler source were inspected; no application or SDK source was changed to bypass this failure. |
| `flutter build apk --release --no-pub` | Passed: 297.5 MB, 421.6 seconds |
| `flutter build web --release --no-pub` | Passed: standard JavaScript release, 215.6 seconds |
| `git diff --check` | Passed; repeated at final handoff |

APK output: `build/app/outputs/flutter-apk/app-release.apk`. Final hashes, compiled feature markers, signing verification, logs, original screenshots and frame traces are under `.codex-review/reader_visual_bugs/`.

Fresh APK SHA-256: `30c8aeba44c3ee91033ca31e661cbd7b3b20e1d9a2c6d9c3d5d45dbc820a85ed`. Its signature verifies and matches the starting APK's certificate. The package remains `com.balnadu.app`, version `1.0.0+1`; use the hash to distinguish builds. The freshly built ARMv7, ARM64 and x86-64 libraries retain all four compositor/wheel markers. `fresh-apk.json` and `unchanged-signer.txt` record this evidence.

Existing dependency warnings remain: Kotlin Gradle Plugin migration in the APK build and `flutter_tts` JS interop checks in the optional WebAssembly dry run. The normal JavaScript Web release succeeded; no WebAssembly acceptance is claimed.

Release APK verification and host captures cannot establish the Android-specific visual acceptance criterion on the affected phone. No physical-device GPU, audio or haptic performance claim is made.

No commit, push or deployment was performed.
