# UI and narration regression restoration

## History audit

The work began with `git status`, the last 20 commits, and targeted history/diff inspection before edits. Existing uncommitted Vidyucchora work was preserved.

- **Home, Profile and Settings:** `ef1acb0` (“Polish Balnadu UI themes and liquid glass design”) introduced the logo wrapper, narrow-screen Profile second row, Settings title capsule/icon tiles, larger section labels/radii, and separate Appearance group. Its parent **`1c9b3c2`** supplied the prior composition. Only relevant UI changes were ported back; no entire file or commit was reverted.
- **Narration:** `454db35` (“Redesigned Settings page”) added the female-only fallback notification. Male selection could choose the same unclassified/default voice without any notice. The preview and reader duplicated their configuration sequences.
- **Comic:** older versions, including `e9aa548^`, used a transparent header; `e9aa548` introduced an opaque AppBar, and later revisions used full-width blurred backgrounds. `ef1acb0` replaced that background with `GlassAppBarBackground`. No exact historical inset rounded capsule was found. The existing controls were retained inside the requested inset glass surface, with the canvas continuing behind it.

## UI restoration

- Home uses the historical direct `BalnaduWordmark(height: 47)` plus spacer and existing menu. No wordmark border or background tile.
- Profile restores the historical 66-pixel top area and control grouping: profile switch, title, parent area, settings. A bounded Row avoids the older Stack's possible overlaps. Actions have 48-pixel targets; the ornament and second row are removed. The body and bottom navigation are unchanged.
- Settings restores the historical plain centered title, reading/appearance grouping, plain row icons, typography, 20-pixel section corners and switch styling. The account section remains. Notification cells retain two columns but size to their text instead of overflowing a fixed height at 320 pixels; their callbacks and scheduling behavior are unchanged.
- Account uses a 36-pixel photo with compact icon fallback, smaller padding, and the existing sign-in/sign-out/password routes. **“Synced,” “Sync now,” retry/review sync buttons and sync-status messages were removed from Account Settings.** Email sign-in/password functionality remains available.
- The repository actually contains cloud synchronization (`8a89158`) and account/guest workspace isolation (`3fb398e`). Those services were preserved despite the brief's statement that sync does not exist. Only the requested Account presentation was removed.
- Comic top chrome uses 12-pixel side margins, 6-pixel top/bottom margins within SafeArea, 26-pixel corners, blur 8 and no added shadow. The toolbar and margins together retain the previous 64-pixel content allocation. The existing backdrop is behind the whole Scaffold, preventing a horizontal strip. Image geometry, overlays, zoom, page engines, progress and completion code are unchanged by this repair.

## Narration correction

`NarrationConfiguration.apply` now configures both Test voice and Story Reader. Each request resolves the current `getVoices` inventory, applies the active locale, calls `setVoice` with a returned name/locale, then applies the saved speech rate, pitch and volume. Callers stop speech before this sequence. No platform voice ID is saved across devices.

The installed **flutter_tts 4.2.5** Android `FlutterTtsPlugin.kt` was inspected. Its `getVoices` calls `readVoiceProperties`, exposing name, locale, quality, latency, network requirement and features; Android does **not** expose a gender field here. There was no connected Android device from which to collect a live inventory.

For either Male or Female, the resolver first considers compatible voices with matching gender metadata or the existing recognizable name hints. Within these candidates it prioritizes the exact locale, then the same base language, installed/local quality and stable lexical tie-breaking. If none can be identified, it chooses a deterministic compatible fallback and explicitly warns that the requested preference was unavailable/unconfirmed. Unknown Android identifiers are not assigned invented genders. A rejected `setVoice` also triggers the warning. A failed preferred voice followed by the reader's existing engine-default retry now warns as well. If neither a language nor compatible voice can be configured, narration is refused rather than reusing the previous language.

Speech rate remains **0.35–0.70** on native platforms (web maps to 0.70–1.40), pitch remains **0.90–1.20**. Gender does not modify pitch. Existing profile-scoped persistence remains intact. Locale changes reapply the same saved tuning. Tests compare actual mocked platform calls from Preview and Story Reader for EN, HI and KN.

## Files changed for this repair

Production:

- `lib/screens/home_screen.dart`
- `lib/screens/profile_tab.dart`
- `lib/screens/settings_screen.dart`
- `lib/screens/comic_reader_screen.dart` — top layout only in this repair
- `lib/screens/story_reader_screen.dart` — narration only
- `lib/services/narration_configuration.dart` — new shared configuration
- `lib/services/language_service.dart` — male fallback notices in EN/HI/KN
- `lib/widgets/auth/account_section.dart`

Tests/documentation:

- `test/narration_configuration_test.dart` — new
- `test/restored_chrome_test.dart` — new
- `test/settings_theme_refresh_test.dart`
- `test/cloud/account_sync_ui_test.dart`
- `test/cloud/cloud_sync_test.dart`
- `test/cloud/workspace_gate_test.dart`
- `docs/regression_restoration_report.md` — this report

Other pre-existing uncommitted files belong to the Vidyucchora integration and were preserved.

## Validation

- Changed Dart files formatted.
- Focused configuration/preferences/Settings/cloud tests: **93 passed**.
- New chrome and shared Preview/Reader integration tests: **9 passed**.
- Real-widget visual review: **8 captures passed**, covering Home, Profile, Settings and Comic in light/dark appearance at 360 logical pixels. Captures are under `.codex-renders/restoration/`; Home/Profile/Settings/Comic captures were visually inspected. Narrow 320-pixel tests additionally cover EN/HI/KN.
- `flutter analyze`: passed, no issues.
- Full `flutter test`: **649 passed, 74 skipped, 0 failed** (723 total). Existing page/curl tests remain unchanged and pass.
- `git diff --check`: passed.
- `flutter build apk --debug`: passed; updated APK at `build/app/outputs/flutter-apk/app-debug.apk`. Existing plugins emitted future Kotlin migration warnings, without blocking the build.

No Firebase project, package ID, AuthService, AuthGate, Google API, guest persistence or sign-out semantics changed. No content, artwork, quiz, badge, avatar progression, search, backup/import, reset, APK sharing, InstalledApk.kt, notification behavior, palette, page-curl shader or reading-style engine changed for this repair. Existing page/curl tests were not edited.

## Real-device QA still required

`flutter devices` found Windows, Chrome and Edge only. No Android listening test was performed. Verify all of the following on the affected Android TTS engine:

1. Male Test voice, including the explicit unavailable notice when applicable.
2. Female Test voice and audible distinction where separate voices exist.
3. Story Reader uses the same audible voice as Test voice.
4. English narration and preview.
5. Hindi narration and preview.
6. Kannada narration and preview where installed/supported.
7. Speech-rate changes are audible and survive restart/language changes.
8. Pitch changes are audible and survive restart/language changes.

No commit was created and nothing was pushed.
