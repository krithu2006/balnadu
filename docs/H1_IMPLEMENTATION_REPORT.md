# H1 — Central haptic foundation and device-local preference

H1 implements `BalnaduHapticService`, an Android-only built-in driver and unsupported-platform no-op behavior, a default-Off device preference and one native Settings switch. **No ordinary button, card, option, FAQ or other action requests new production vibration. H2 is not implemented.** Existing reader-wheel haptics remain independent and unchanged.

## Baseline and exact scope

Git baseline is `07d91fba4c4e6df3a9c3a07805d220d30d071f20`, branch `main`. Steps 1–2 were committed; completed Steps 3–4 were already uncommitted at H1 entry. The snapshot includes 1,067 tracked files and 14 pre-existing untracked files. H1 compares against that working tree, not Git HEAD alone. No previous report/source/evidence is reclassified as H1 work.

The four required skills were read/applied: apple-design, animate, emil-design-eng and animation-performance. The new switch uses standard native interaction without a spring wrapper, decorative motion or demonstration vibration. Existing spring parameters and callbacks remain unchanged.

| Production file | H1 change |
| --- | --- |
| New `lib/services/balnadu_haptic_service.dart` | Injectable policy/driver/clock, Android/no-op dispatch, event scopes, bounded deduplication/rate limiting and lifetime/error containment |
| `lib/services/settings_service.dart` | One raw device key, reactive value read once during initialization and local setter; profile settings and backup methods unchanged |
| `lib/main.dart` | Permanent GetX registration immediately after SettingsService initialization, injecting its reactive preference |
| `lib/screens/settings_screen.dart` | One local native switch card between the existing Narration and Notifications cards; explanatory/save-failure text; no existing action handler altered |
| New `lib/data/haptic_settings_translations.dart` | Five new localized label/help/status/error keys in English, Hindi and Kannada |
| `lib/services/language_service.dart` | One import and three additive translation spreads only; all old strings and service behavior preserved |

The ZIP includes exact source for the service/new translations and an integration diff reconstructed against the H1-entry source for all four changed files. `CHANGED_FILES.txt` lists final files and distinguishes pre-existing work.

## Service architecture and event policy

`HapticDriver.play(HapticSignal)` separates physical platform requests from event policy. `FlutterAndroidHapticDriver` independently checks native Android/non-Web; `NoopHapticDriver` handles unsupported hosts. Production uses `Stopwatch.elapsed`; unit tests inject deterministic time and recording, failing or never-completing drivers. `isSupported` is platform eligibility, never a hardware-capability result.

| Event | Default physical request | Meaning |
| --- | --- | --- |
| `selection` | `HapticFeedback.selectionClick()` | Future accepted discrete value/state change |
| `light` | `HapticFeedback.lightImpact()` | Future accepted ordinary activation |
| `confirmation` | None | Reserved semantic result, silent unless separately configured/approved |
| `warning` | None | Reserved semantic warning, silent unless separately configured/approved |

Configuration permits only those two gentle physical signals, including for optional status mappings. The installed Flutter 3.47.7 / Dart 3.13.5 SDK was inspected directly. It really does also expose notification haptic methods, contrary to the brief's example assumption, but **H1 does not call any notification, medium, heavy or generic-vibrate API**. No package, native Android MethodChannel, permission or waveform was added. Android's standard view-based selection/light requests do not force OS preference overrides; actual OEM feel/settings behavior needs hardware testing.

Requests return `void` immediately. Eligibility rejects Off, background/disposed service, unsupported hosts, rejected/disabled/cancelled actions, old==new selections and invalid scopes. The caller still owns native gesture acceptance and the original UI action. Suppression affects only optional vibration.

- Global minimum spacing: **120ms** for all dispatched mapped requests.
- Optional status-to-status spacing: **500ms**, in addition to the global minimum.
- Duplicate history: **128 tokens maximum**, **2-second** expiry, shared across event types.
- Valid mapped requests consume a token before busy/cooldown checks, so dropped requests cannot be replayed after the limit ends. Invalid/unmapped requests consume nothing.
- Recent history survives Off→On and background→resume; those transitions invalidate existing operation scopes. Only service closure clears history.
- No queue, timer retry, route observer, build/animation/scroll hook or UI callback throttling exists.

Only one platform Future/listener can be pending. Sync throws, `MissingPluginException`, `PlatformException` and async errors are contained. If a driver never completes, subsequent optional requests drop for that instance; UI callbacks remain responsive and no additional Future backlog is retained. This deliberately favors silence over timeout retries/late buzzes. A pulse already handed to the OS cannot be cancelled. Future asynchronous integrations must create/invalidate request scopes at their owning operation/widget/route boundary; H1 installs no such production hooks.

See `HAPTIC_SERVICE_ARCHITECTURE.md` and `HAPTIC_EVENT_POLICY.md` in the archive for exact policy and failure semantics.

## Settings and persistence

| Before | After | Why |
| --- | --- | --- |
| Narration followed directly by Notifications | One standard, unheaded App Touch Feedback card between them | Add the requested setting without changing original card materials or unrelated controls |
| No optional app-haptic preference | Native switch, default **Off**, title, scope explanation and truthful H1 status | Explicit device opt-in; no demo pulse |
| Unsupported hosts have no service feedback | Disabled switch with saved state retained and unavailable explanation | Preserve stored preference without promising unsupported vibration |

The English label is **App Touch Feedback**. Explanatory copy specifies future gentle taps/selections and states that system, keyboard, notifications and reader page-wheel feedback remain separate. Android-eligible UI says button vibrations are not connected yet. Unsupported Web/desktop UI says the platform is unavailable and the saved choice is kept. There is no Android actuator-detection claim.

The raw key is `device_haptic_feedback_enabled_v1`. It is unscoped, shared across local children and guest/account workspaces, loaded only during SettingsService initialization, and written through raw `SharedPreferences` rather than tracked profile writes. Missing/nonboolean storage defaults Off. Off applies synchronously to subsequent service calls. On remains silent. A failed storage write returns false and displays a localized SnackBar while keeping the immediate session choice; restart persistence cannot be promised after a failed write.

Existing backup/cloud allowlists, schemas, account-space switching, progress reset/restore and notification channels are unchanged. Tests exercise real local backup/export/restore/reset code and real auth/cloud coordination with offline backends; they prove the new value stays outside those serialized documents and survives child/account switching. No account credentials, PIN, backup user data or physical vibration is used by the tests.

The row uses the original Settings glass, typography, radii, spacing and native switch colors. It has merged label/help/toggle semantics and remains outside `SpringPressFeedback`. It supports all three locales, eight palettes and both appearances; narrow/large-text captures and tests check 320px and 160% text. The added card intentionally shifts later content, so full-screen equality around the insertion is not asserted.

## Visual evidence

The archive contains actual before/after production Settings, Home and Profile widget renders with original artwork/fonts and identical English Signature light/dark 390×844 fixtures. New-row images include Android-eligible Off/On, unsupported Web-policy saved Off/On, and English/Hindi/Kannada at 320px/160% text. Platform eligibility is injected in host tests; these are not physical Android or actual browser screenshots. Native On toggles are exercised without any haptic driver request.

Measured results:

- **Eight stable-region comparisons: 0 changed / 443,360 pixels.** Complete Narration/Notifications cards and Home/Profile navigation crops retain their exact geometry/pixels.
- **Six full resting screenshots: 0 changed / 1,974,960 pixels.** These cover Settings top, Home and Profile in both appearances.
- Home navigation crops: zero changed pixels. Profile full screenshots: zero changed pixels.
- The added card intentionally changes the adjacent Settings viewport: dark/light Narration frames differ by 174,040 / 173,200 pixels; dark/light Notifications frames differ by 5,567 / 6,443 pixels. Their separately aligned original-card crops remain identical.
- **58 PNGs** decode successfully. Exact pixels/geometry are recorded in `SCREENSHOT_COMPARISONS.json`; decoding QA is in `EVIDENCE_QA_SUMMARY.json`.

An initial in-card prototype altered the old Narration glass gradient because its shader depends on card height. Visual comparison caught it. The final separate standard card preserves the old Narration geometry/material, with the final repeated captures recorded above. No claim is made that an unchanged source hash alone proves unchanged pixels.

## Protection audit

All **1,081** H1-entry files were checked: **1,077** remain byte-identical, and exactly the four allowed existing Dart files changed. All **139 other baseline library files** and **14 prior untracked files** are unchanged. Removing only H1 additions reconstructs every changed file to its exact entry hash, including every Settings Step 3 spring/callback and SettingsService backup/magnifier implementation.

Protected Profile, Home floating navigation/desktop rail, Page Curl, Vertical Flow, compact wheel/direct wheel haptic, comic magnifier/popup/zoom, reader navigation/narration, all Steps 1–4 spring behavior, story/artwork/old translations, auth/cloud/backup schemas and Android notification channels remain unchanged. The new service has zero ordinary production request call sites. `PROTECTED_FEATURES_AUDIT.md` and the machine-readable audit provide the source evidence.

## Validation

Checks used the existing Flutter 3.47.7 / Dart 3.13.5 SDK without dependency installation. The 37 service cases and 14 storage/Settings cases are included in the full-suite count; do not add focused and full counts together.

| Check | Actual result |
| --- | --- |
| Final focused H1 rerun after lint cleanup | **51 passed, 0 failed, 0 skipped**, exit 0, 11 seconds |
| `flutter --no-version-check test --no-pub` | **1,055 passed, 0 failed, 333 skipped**, exit 0, 8m36s; skips include existing conditional review captures |
| `flutter --no-version-check analyze --no-pub` | **No issues found**, exit 0, 101.3 seconds |
| Before visual capture | **4 passed**, zero failures |
| Final after visual capture | **16 passed**, zero failures |
| `flutter --no-version-check build web --release --no-pub --output=.codex-review/h1_haptic_foundation/web_release` | Passed, exit 0, 99.6 seconds |
| `git diff --check` | Passed, exit 0 |
| Device detection | Windows, Chrome and Edge; no Android hardware attached |

Settings checks cover default/corrupt storage, immediate Off/On without tracked cloud mutations, reinitialization, child switches, backup/cloud exclusion, actual local restore/reset, offline-backend login/logout/multiple UIDs, silent native toggling/rebuilds, Web/desktop/iOS disabled states, semantics/keyboard, scroll cancellation, 48 palette/mode/locale fixtures and narrow large text under reduced motion.

Preliminary Settings test code had fixture problems (account cache setup, accessing focus from the switch root, use of a private framework state type, and disposing a semantics handle after Flutter's invariant check). These were corrected without changing production code. An initial analyzer run reported seven style/deprecation notices; constructor/collection syntax, redundant imports and deprecated test matchers were cleaned up. The final analyzer is clear and all 51 affected H1 tests were rerun successfully after that cleanup. Final logs and clearly labelled preliminary details are included in the archive; no test failure is hidden. The full run had no unrelated failure requiring an isolated recheck.

The release Web build's automatic Wasm dry run reports three `invalid_runtime_check_with_js_interop_types` compatibility warnings in unchanged `flutter_tts` 4.2.5 (`flutter_tts_web.dart`, lines 104, 105 and 107). The standard release build succeeds; a Wasm release is not verified. No dependency update or warning suppression was performed.

## H2 readiness and remaining limits

Ready: explicit device opt-in, Android/no-op driver boundary, conservative event vocabulary, deterministic policy, bounded deduplication/rate control, lifecycle/disposal/error containment and scoped Settings UI. H2 remains a proposal only. `H2_INTEGRATION_PROPOSAL.md` lists ordinary Story Detail/Home/All Stories/Search/eligible Settings/About actions separately from actual filter/value/FAQ state changes and later semantic success/warning events. Native switches/sliders, protected navigation/readers/Profile, auth, quizzes and destructive data flows are excluded from that proposed ordinary scope.

Before H2 rollout, physical Android testing must assess actuator feel/noise, system touch-feedback Off/On, OEM/API variation, repeated taps/scroll cancellation, navigation/background behavior and TalkBack. No Android hardware is assumed available; final device detection is reported with validation. Host tests/Web compilation do not prove physical vibration, hardware presence or frame performance. The existing page wheel remains outside the new preference.

No commit, push, deployment or H2 integration is performed. Stop after H1.
