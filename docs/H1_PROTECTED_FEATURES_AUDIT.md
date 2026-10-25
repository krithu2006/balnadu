# H1 protected features audit

Audited 25 October 2026 (Asia/Calcutta) against the workspace snapshot captured before H1 production edits. H1 is limited to one new service, one additive translation map, four narrowly extended existing Dart files and associated tests/review material. **No ordinary UI control requests production haptics in H1.**

## Baseline and method

Baseline commit `07d91fba4c4e6df3a9c3a07805d220d30d071f20`, branch `main`. Steps 3 and 4 were already uncommitted when H1 began. Comparing only to Git HEAD would misattribute that earlier work, so the H1 snapshot hashes **1,081 existing project files**: **1,067 tracked plus 14 pre-existing untracked**. Their initial working contents are authoritative for H1 attribution.

The final audit checks every snapshot path with SHA-256. **1,077 remain byte-identical; exactly four allowed existing files changed; no unexpected changes or missing files.** All **139 other baseline library files** and all **14 pre-existing untracked files** are byte-identical. Ignored review output/build products are not counted as protected source files.

| Existing file | H1 additions | Proof for the pre-existing implementation |
| --- | --- | --- |
| `lib/main.dart` | Import and permanent GetX registration after Settings initialization | Remove only that import/registration; reconstructed bytes hash to the H1 baseline |
| `lib/services/settings_service.dart` | Device key/RxBool, one init read, raw-preference setter | Remove only those additions; reconstructed bytes hash to baseline, including backup/restore, magnifier dock and every existing profile preference method |
| `lib/screens/settings_screen.dart` | Service import; one separate standard card with a native switch between Narration and Notifications; local `_AppTouchFeedbackRow` class | Remove only those additions; reconstructed bytes hash to baseline, including all Step 3 spring wrappers, option callbacks, narration and notification/data handlers |
| `lib/services/language_service.dart` | One import and three additive map spreads | Remove only those four lines; reconstructed bytes hash to baseline, including Step 4 FAQ registration and every original translation/service method |

Both CRLF and LF reconstructions are checked explicitly because source line endings are not a motion or behavioral edit. The successful reconstructed hash means no other text was changed in these existing files, not merely that a selected snippet looked similar.

New production files are only `lib/services/balnadu_haptic_service.dart` and `lib/data/haptic_settings_translations.dart`. The audit output is `protected_source_comparison.json` in the portable review ZIP; its workspace source is `.codex-review/h1_haptic_foundation/protected_source_comparison.json`. The reproducible audit script is retained in that ignored review directory.

## Explicit protected-feature results

| Feature | H1 source result | What this establishes |
| --- | --- | --- |
| Entire Profile, avatar/achievements and profile sections | Byte-identical | No Profile UI, gestures, artwork, progression or callbacks changed |
| Home screen, floating navigation cluster and desktop rail | Byte-identical | No navigation animations, drag/selection gestures, geometry or callbacks changed |
| Page Curl / Page Flip shaders and view widgets | Byte-identical | No reader physics or shader changes |
| Layered Manuscript Vertical Flow and manuscript views | Byte-identical | No scrolling/pagination/material changes |
| Compact glowing page wheel | Byte-identical, including intentional Android `unawaited(HapticFeedback.selectionClick())` | Existing pulse is not migrated, gated, retuned, replaced or controlled by the new preference |
| Comic magnifier, popup, artwork zoom/pan | Byte-identical; existing dock getter/save bytes reconstructed unchanged | No control, placement, artwork or gesture change |
| Story/Comic Reader navigation and narration | Byte-identical; Settings narration handlers reconstructed unchanged | No reader haptic hooks or narration changes |
| Story Detail Step 1 spring | Byte-identical | Existing action/spring behavior preserved |
| Home / All Stories Step 2 | Byte-identical | Existing cards, route callbacks and springs preserved |
| Search and shared picker implementations from Step 3 | Byte-identical | No H1 action calls added to Search/theme/language/reading options |
| Settings Step 3 spring sections | Entire prior file reconstructed to baseline after removing H1 additions | Existing spring scale/stiffness/damping, gestures and callback ownership preserved |
| About/Help/FAQ Step 4, FAQ translations and prior tests/docs/tools | Byte-identical | No FAQ content or About control change |
| `SpringPressFeedback` | Byte-identical | Press .97, stiffness 900 / damping ratio 1; release stiffness 500 / ratio .78 remain unchanged |
| Stories, existing translations, comic assets, palettes and fonts | Byte-identical baseline files; additive-only language registration proof | No content/art/theme edits |
| Auth, account/cloud implementation and schemas | Byte-identical | No login behavior, sync field, account cache or cloud schema change |
| Backup/export/restore schema and Progress reset | Byte-identical files plus reconstructed Settings methods | New device key stays outside old explicit whitelists |
| Android source, manifest/build configuration and dependencies | Byte-identical | No new native MethodChannel, permission, plugin or dependency |
| Notification scheduling and vibration channels | Byte-identical, including Settings notification handlers | Native reminder/time-picker/notification behavior remains independent |

## No H2 call-site integration

Every `BalnaduHapticService`/`BalnaduHapticEvent` reference in production was reviewed. Outside the new service, references only register it in `main.dart` or read `isSupported` for the new Settings row. No handler invokes `request` from story cards, Story Detail, Home, All Stories, Search, theme/language options, About/FAQ, quizzes, auth, data operations, native switches/sliders or the new haptic preference itself.

The explicit `HapticFeedback` inventory contains the new driver's two built-in calls and the two unchanged prior sites: protected reader-wheel selection and opt-in development Motion Lab selection. The latter still defaults to no opt-in at its existing callers. Existing framework/OS paths—tooltip holds, text selection, keyboard, native time picker, accessibility and notifications—are not global silence claims and are not gated by this service.

## Storage isolation source proof

The key `device_haptic_feedback_enabled_v1` is raw and unscoped, absent from `ProfileService.legacyScopedKeys`, account `_spaceValue` and `preferenceFields`, cloud `tracks`, backup export/validation/restore maps and explicit progress-reset removals. Raw `SharedPreferences.setBool` emits no `TrackedPreferences` change. Login/logout/account switching/rollback iterates only existing filtered keys, so it cannot swap or erase this device preference. No protected storage implementation was changed to achieve that isolation.

## Visual and runtime verification boundary

Hash equality proves source preservation; it does not prove identical runtime pixels, tactile feel or assistive-technology behavior. The new row intentionally grows Settings and displaces later content. Stable unaffected Settings regions and actual Home/Profile captures are measured separately in `SCREENSHOT_COMPARISONS.json` and explained in `H1_IMPLEMENTATION_REPORT.md`; full Settings equality is not asserted. Test counts, regression outcomes, analyzer and release Web results are recorded in `VALIDATION_SUMMARY.json` with logs.

No connected Android hardware is assumed. Physical touch/haptics, OEM system-setting compliance, TalkBack and device frame timing require hardware checks; a host widget test or Web build does not verify them. The H2 proposal remains unimplemented. No commit, push or deployment is performed.
