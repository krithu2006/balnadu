# H1 App Touch Feedback preference

Implemented scope: H1 infrastructure and one Settings control, 25 October 2026 (Asia/Calcutta). The preference defaults **Off**. Turning it On prepares future optional application feedback; H1 connects no ordinary button, story card, filter, theme, language, About or FAQ action to vibration. Turning it On does not play a demonstration. This H1 specification supersedes the earlier proposal's undecided preference wording/default without rewriting that historical report.

## Ownership and persistence

| Property | H1 behavior |
| --- | --- |
| Storage owner | Existing `SettingsService` |
| Reactive value | `appTouchFeedbackEnabled`, initially `false.obs` |
| Setter | `setAppTouchFeedbackEnabled` |
| Raw device key | `device_haptic_feedback_enabled_v1` |
| Missing key | Off; no old preference is inferred or migrated |
| Scope | One installation/browser origin; shared across local child profiles and guest/account spaces |
| Persistence | Raw `SharedPreferences` boolean; survives normal service/app reinitialization |
| Cloud/backup | Excluded from every existing whitelist; schemas remain unchanged |
| Native integration | New service reads the reactive value; switch changes never call the haptic driver |
| Unsupported hosts | Preserve stored value and show an unavailable explanation with a disabled switch |

The raw key deliberately has no `profile_…_` prefix. `SettingsService.init` reads it separately from `_loadActiveProfile`. The existing profile worker and `reloadFromStorage` continue to load only the old profile preferences, so a child change or account refresh cannot reset the device setting. Device storage is not a guarantee across uninstall, cleared app/browser data, a different origin or OS backup/restore; there is no cross-device synchronization for this preference.

Persistence bypasses `TrackedPreferences.setBool` and uses its underlying `SharedPreferences` instance. The change therefore does not publish a tracked profile mutation, mark cloud progress dirty or schedule a cloud upload. Non-boolean/corrupt stored values default to Off. If storage throws or returns failure, the setter returns false and the mounted Settings row displays a localized save-failure SnackBar; the immediate session choice remains in force, with no automatic retry or feedback pulse. A failed write cannot promise persistence across restart. The existing comic-magnifier dock is another raw device-local preference, but its implementation and value remain untouched.

## Why login/logout preserves it

`PreferencesAccountStore._spaceValue` in `lib/services/cloud_local_store.dart` includes only `profile_` keys, `ProfileService.legacyScopedKeys`, and an explicit set of local profile/cloud metadata. The new `device_` key satisfies none of those conditions. Account `switchSpace`, transition recovery and rollback only iterate that filtered set plus validated cached values. The device haptic key is neither cached into an account workspace nor removed/replaced when entering guest, signing in or signing out.

The new key is also absent from `PreferencesAccountStore.preferenceFields` and `tracks`. Cloud `capture`, `restore`, `emptySnapshot`, dirty tracking and `CloudAccountSnapshot` validation are unchanged. This is a whitelist exclusion, not a filter applied after uploading user data.

## Why import and reset preserve it

`SettingsService.exportBackupData` remains exactly the original version-1 preference map. `restoreBackupData` writes only those original scoped keys. `BackupService` validation, export, import rollback and schema version remain unchanged. `ProgressService.resetProgress` clears explicit progress keys, not all `SharedPreferences`; it never touches the device haptic key. Malformed or hostile backup additions are handled by the existing schema validation rather than by introducing a new backup field.

## Settings control

| Before | After | Why |
| --- | --- | --- |
| Narration card ends with existing advanced controls, followed by Notifications | One standard App Touch Feedback card between the unchanged Narration and Notifications cards | Groups device interaction preferences without moving or redesigning existing controls |
| No foreground optional-haptics preference | Native `Switch`, Off initially, with title and explanatory text | Gives the device user explicit control and standard switch semantics |
| Existing switches retain native interaction | New switch also remains outside `SpringPressFeedback` | No additional spring, gesture recognizer or demo vibration |
| Web/desktop have no optional touch-haptic rollout | Disabled native switch plus truthful unavailable text; saved value remains visible | Platform eligibility does not erase device storage |

English title: **App Touch Feedback**. The copy is: “Allow future gentle tap and selection vibration on supported Android devices. System, keyboard, notification and reader page-wheel feedback stays separate.” Supported hosts also say “Button vibrations are not connected yet.” Unsupported hosts say “App touch feedback is unavailable on this platform. Your saved choice is kept.” H1 availability is platform support, not verified actuator hardware: Android eligibility does not promise the phone will vibrate.

Hindi and Kannada are additive translation maps registered through the existing `LanguageService` architecture. Existing reader/story translations, themes, font selection, reading sizes, glass/card styling and prior spring controls are preserved. Locale changes rebuild labels without resetting the stored boolean.

The new row intentionally increases Settings height. Full-screen equality below the insertion is not expected; stable pre-existing regions and protected screens should be compared separately. Actual screenshot comparisons, narrow-screen/large-text checks and automated test outcomes are recorded in `H1_IMPLEMENTATION_REPORT.md` and `VALIDATION_SUMMARY.json` in the review archive. Do not infer physical vibration, TalkBack quality or pixel equality from source hashes alone.

## Immediate Off and scope boundaries

The reactive value changes immediately when the setter accepts a change. Subsequent service requests inspect it synchronously and return without driver calls when Off. A pulse already handed to Android cannot be withdrawn by this switch; there is no queued retry or delayed replay. Turning On is silent.

The setting controls **only future optional calls through `BalnaduHapticService`**. It does not gate the existing compact page-wheel selection click, keyboard/IME, native text selection or tooltips, native time-picker feedback, Android accessibility feedback, or notification-channel vibration. H1 does not add native preference getters, hardware capability detection, permissions, notification channel changes or native Android code.

Physical Android feel, OEM system-settings behavior and assistive-technology use still require device verification. Unit/widget tests use fake drivers and platform interception; no screenshot or Web build can establish tactile quality.
