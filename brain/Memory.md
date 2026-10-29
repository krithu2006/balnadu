# Balnadu project memory and continuity

## Phase 1 parent-security remediation — 28 October 2026

The separately authorized Phase 1 task revalidated and corrected SEC-001–004 without commit/push/deployment. Entry state was clean main at a5e1f57. Focused tests: 42 passed; unchanged-HEAD SEC-004 fault reproduction: 1 passed separately. Final full-suite/build results and source patch are in the review package; hardware verification remains pending.

See [the current SEC-001–004 status](security/threat-model.md#phase-1-parent-security-remediation--28-october-2026) and `.codex-review/parent_security/package/VALIDATION_SUMMARY.json` for final evidence and residual limits. Original documentation-only evidence below is retained as history, superseded for these four IDs. No installation, data clear, signing/Firebase-rule change or release was performed.


Last source verification: **28 October 2026** (Asia/Calcutta). Baseline: branch `main`, HEAD **`8bd154bfdc562b03e81d764cbe694fc02f39bd5f`**, plus **35 pre-existing modified/untracked paths**. This is an application knowledge handoff, not a personal memory store. No credentials, actual child records, secure-storage contents or private account data belong here.

## Project overview

Balnadu is a Flutter Jain educational application with eight bundled illustrated stories/comics, English/Hindi/Kannada localization, independent reading modes, quizzes where authored, glossary learning and family progress. It has guest access, local child profiles, a device-level parent PIN/recovery flow, Settings/About/help and optional Firebase parent accounts with automatic Firestore sync. These statements are **verified from current source**, not inferred from installed packages. See [Prd.md](Prd.md) and [Architecture.md](Architecture.md).

Important corrections to old documentation:

- `README.md` still describes two stories and says there are no accounts/cloud. Current `lib/data/sample_stories.dart`, `lib/main.dart`, `AuthService` and `CloudSyncService` contradict that description.
- `docs/cloud_sync.md` describes obsolete guest migration/Account sync-status UI. Current guest and Firebase-UID workspaces are separate; first login does not automatically upload guest children. Settings deliberately omits Sync now/status controls, while automatic sync and root conflict presentation remain.
- “Daily limit”/weekly screen-time copy does not establish enforced usage cutoff. Source implements goals/settings plus Quiet Hours; use the actual control semantics.
- Prerecorded narration infrastructure exists, but the active prose reader calls `flutter_tts`; no production `AudioPlayerService.playAsset` caller was found. Empty/declaration-only audio folders are not populated audio packs.
- `ProfileService.deleteProfile` is implemented at service level and exercised by cloud tests; no production delete-profile control was found. Do not invent a user-facing deletion workflow.

## Existing architecture decisions

| Decision | Evidence and reason to preserve |
| --- | --- |
| Profile initialization precedes child services | `lib/main.dart:36–49`, `ProfileService._loadOrMigrate`: legacy preference copying completes before readers/settings load Profile 1. Changing order can change which child's keys are read. |
| Local-first reactive state | `ProgressService`, `SettingsService`, theme/language/parent services use GetX and scoped SharedPreferences. Readers/quizzes do not call Firestore directly. Local reading remains independent of cloud success. |
| Successful-write notifications | `TrackedPreferences._write/batch` publishes changed completed writes and coalesces import/reset. A batch is not a disk transaction or remote success acknowledgement. |
| Separate guest/UID workspaces | `PreferencesAccountStore.switchSpace` journals and caches working keys; `CloudSyncService` serializes transitions. `AuthGate` waits for context readiness and unmounts outgoing routes before switching keys. |
| Server revision comparisons | `FirestoreCloudProgressRepository.fetch/save` uses transactions, expected revisions and UID/session checks. Dirty concurrent changes require a decision; no automatic score addition or unrestricted last-write-wins merge. |
| One portable data allowlist | `CloudAccountSnapshot.validate` reuses `BackupService.decodeAndValidate`; PIN/recovery/tokens/photos/arbitrary keys are excluded from cloud and manual exports. Local workspace caches have a broader device-only scope. |
| Parent account differs from device PIN | Firebase authenticates the account/owned cloud subtree. ParentGate checks the local device PIN. Neither is child-to-child authentication; no administrator role was found. |
| Reader mechanics are dedicated systems | Page Curl, Vertical Flow, page-wheel commit semantics, comic magnifier/zoom and artwork zones are coordinated in reader controllers/widgets/shaders. Broad shared-widget changes can affect these systems. |
| Device haptic preference is intentionally separate | `SettingsService.appTouchFeedbackPreferenceKey`, `BalnaduHapticService`: default-off device option is not child-scoped, tracked into cloud, exported or restored. Existing page-wheel feedback is independent. |
| Real compositing and specialized motion | `GlassSurface`, `SpringPressFeedback`, `HomeUtilityMenuRoute`, Profile dialog routes and Settings glass controls implement distinct materials/transitions. Installed design skills are guidance rather than runtime dependencies. |

## Key modules

| Module | Implementation |
| --- | --- |
| Startup/auth routing | `lib/main.dart`, `lib/auth/auth_gate.dart`, `lib/screens/auth/auth_screen.dart` |
| Accounts/session recovery | `lib/services/auth_service.dart`, `auth_validation.dart`, `auth_session_cloud_repository.dart`; `lib/widgets/auth/` |
| Cloud/workspaces | `lib/services/cloud_sync_service.dart`, `cloud_progress_repository.dart`, `cloud_local_store.dart`; `lib/models/cloud_account_snapshot.dart`; `firestore.rules` |
| Child identity/progress | `lib/services/profile_service.dart`, `progress_service.dart`; `lib/models/local_profile.dart`, `story_progress.dart`, `quiz_variant_progress.dart` |
| Parent controls/security | `lib/services/parent_service.dart`, `lib/screens/parent_gate_screen.dart`, `family_dashboard_screen.dart` |
| Backup/gallery | `lib/services/backup_service.dart`, `avatar_photo_service.dart`; Settings `_exportData/_importData` |
| Content/search/quizzes | `lib/data/`, `lib/models/`; `lib/screens/search_tab.dart`, `quiz_screen.dart`, `interactive_quiz_screen.dart` |
| Readers | `lib/screens/story_reader_screen.dart`, `comic_reader_screen.dart`; page/flow/wheel/magnifier widgets; `shaders/` |
| Theme/language/settings | `lib/theme/app_theme.dart`; `lib/services/theme_service.dart`, `language_service.dart`, `settings_service.dart` |
| Speech/notifications/sharing | `narration_configuration.dart`, `audio_player_service.dart`, `local_notification_service.dart`, `share_service.dart`; Android `MainActivity.kt`/`InstalledApk.kt` |
| UI infrastructure | `lib/widgets/glass.dart`, `spring_press_feedback.dart`, `home_utility_menu_route.dart`, `profile_glass_dialog.dart`, `settings_liquid_glass_controls.dart` |
| Development-only animation lab | `lib/main_motion_lab.dart`, `lib/dev/motion_lab/`; entry point rejects release/profile execution. |

## Verified milestones and evidence limits

Current source/tests establish the reader modes, multilingual content, profile/progression/avatar/badge functionality, accounts/cloud isolation, manual validated backup, parent controls, notifications and recent UI infrastructure. Auth/cloud tests use offline backends; their presence does not prove production service configuration.

Git history records, among other real milestones, `1934e9d` layered manuscript Vertical Flow, `3a1dab6` page-wheel/reader polish, `e8ad4cd` Chanakya continuity, `07d91fb` Story Detail/Home/All Stories spring feedback, `0ab2b36` liquid-glass/spring/haptic work and current HEAD `8bd154b` Profile changes. These are repository commit subjects/evidence, not deployment dates or proof of every acceptance criterion. Existing dirty Profile and later refinement files were preserved at entry.

Prior final-visual work is documented under `.codex-review/final_app_visual_consistency/`: Settings scroll-under cleanup, balanced narrow titles, Profile glass material, content-height Search cards and caption-only comic adjustments. The corresponding reports contain paired Flutter captures and explicitly separate genuine animation frames from still-image sequences. This documentation session did not recapture UI or approve physical appearance.

The subsequent `.codex-review/android_release_readiness/` audit recorded a byte-identical **312,484,627-byte / 298.009-MiB universal APK**, an ARM64-targeted **size-investigation** artifact and no production optimizations. Large illustration assets and multi-ABI libraries explain package size; this is not evidence of a security exploit or a promise of store-download/installed-memory size. Its separate ARM64 output is not a certified distribution build.

## Constraints for future work

- Preserve existing dirty work. Never replace the working tree with HEAD to obtain an apparently clean baseline.
- Preserve reader gestures, settled page-wheel commits, magnifier artwork framing, zoom/pan ownership, localized content/quiz correctness and progress/reset/migration semantics unless explicitly changing that subsystem.
- Preserve Home floating navigation/desktop rail and source-anchored reversible menu morph; opening/closing use one continuous geometric path.
- Reuse the established spring/material/haptic components and event ownership. Do not globally vibrate every press, migrate wheel feedback unintentionally, or treat requested feedback as backend confirmation.
- Distinguish profile, account-workspace and device preference scopes. Backups/cloud and device caches have different allowlists. Do not insert parent credentials/custom photos into portable snapshots.
- PIN visibility checks are not complete service authorization. Read the actual gaps below before claiming parent security, and preserve validation/rollback/UID guards when planning fixes.
- Never print credentials, token fragments, signing passwords, private keys or real child contents. Firebase client identifiers are public configuration, not automatically private server secrets.
- Keep signing/update identity, version-code progression and saved-data recovery decisions deliberate. Uninstall/data clear is not a routine UI debugging step.

## Current security findings and known issues

The authoritative, consistently classified finding records are in [security/threat-model.md](security/threat-model.md), [security/secrets.md](security/secrets.md), [security/attack-surface.md](security/attack-surface.md) and [security/security-checklist.md](security/security-checklist.md). This compact index does not replace those records or claim exploitability beyond their evidence.

| ID | Current evidence-backed concern |
| --- | --- |
| SEC-001 | Dashboard authorization flag is cleared on background lifecycle but the existing dashboard route does not reactively re-gate. |
| SEC-002 | Four-digit parent PIN verification lacks an attempt-limit control; bounded recovery attempts do not supply that PIN control. |
| SEC-003 | Destructive Settings backup import has validation and confirmation but no parent gate. |
| SEC-004 | Secure-storage read error can become unconfigured PIN/setup state; actual platform failure/reproduction remains unverified. |
| SEC-005 | No explicit Android OS backup/extraction policy for the combined secure-storage/profile/photo recovery requirements. |
| SEC-006 | Release signing currently uses the debug configuration; actual review APK certificate was rechecked by the audit owner. |
| SEC-007 | Local OAuth certificate registration and actual release signer differ; external-console registration/runtime login remains unknown. |
| SEC-008 | Committed Firestore ownership rule allows the owner subtree recursively without server path/schema validation. This does not establish cross-UID access. |
| SEC-009 | Deployed rules/provider abuse protection/external Firebase state remain unverified. |
| SEC-010 | Avatar error handling can log photo path/name details without a production-only log boundary. |
| SEC-011 | Foreground Quiet Hours boundary state is cached until refreshed; exact cutoff at the time boundary is not established. |
| SEC-012 | Plaintext portable backups need an explicit privacy/recipient/storage policy; no automatic encryption change was made. |
| SEC-013 | Rules/lifecycle regression coverage and native Gradle test integration need improvement; offline/isolated helper tests do not replace them. |

The ledger currently has one confirmed vulnerability, five security weaknesses, two missing controls, three potential risks requiring verification and two recommendations; highest assigned severity is **MEDIUM**. Do not silently promote unknown console state, debug signing or public Firebase configuration into a critical remote exploit. No automatic remediation is part of this task.

Other current limitations: incomplete hard screen-time enforcement, service-only profile deletion, no app account-deletion/MFA/email-verification workflow, active-cloud status intentionally hidden from Settings, retained internal cloud recovery checkpoint without a normal restore UI, cold offline font uncertainty, device-dependent TTS voice availability, and prior accessibility/performance follow-ups. Distinguish implemented limitations from future product requirements; [Phases.md](Phases.md) records recommended work.

## Outstanding verification and release gates

1. Approve production signing/distribution/update identity and version policy without losing existing installs; validate credential/profile/photo retention and restore across intended Android OS backup paths.
2. Owner verifies Google/Firebase certificate/provider/authorized-origin state, deployed Firestore rules and abuse controls. No live user records or production test requests were accessed during this task.
3. Add/run isolated rules tests and appropriate regression tests for parent gate/background resume, PIN retries, secure-store failure and protected import when remediation is separately authorized.
4. Complete physical Android phone/tablet acceptance: Back/resume, Quiet Hours, permissions, exact/inexact notifications, speech, hardware haptics, low-storage sharing, received APKs and data-safe restore/update.
5. Complete TalkBack/keyboard/focus/large-text/high-contrast and real-device startup/frame/memory tests. Passing widget tests and static 16-KiB native alignment do not certify those behaviors.
6. Verify hosting artifact/origin/TLS/response policies and Web SDK/storage behavior. Runner folders/configurations for iOS/macOS/Windows are not device certification; Linux Firebase options are explicitly unsupported.
7. Assess actual dependency advisories/provider policies before release. A lockfile and static secret-pattern scan are not a complete supply-chain or historical-secret guarantee.

## Testing baseline

**PRIOR VALIDATION, 27 October 2026**, read from `.codex-review/android_release_readiness/VALIDATION_SUMMARY.json`, `REGRESSION_TEST_REPORT.md` and associated logs:

| Check | Recorded result and limit |
| --- | --- |
| `flutter analyze --no-pub` | Passed, no issues. |
| `flutter test --no-pub` | **1,498 passed, 333 skipped, 0 failed**. Skips are documented opt-in visual cases, not passes or fresh screenshot comparisons. |
| `flutter build web --release --no-pub` | Passed standard web release; existing TTS Wasm dry-run warnings do not establish a successful Wasm build. |
| `flutter build apk --release --no-pub` | Passed universal release build; debug-signed review artifact is not production signing approval. |
| ARM64 `--analyze-size` build | Passed separate size investigation; do not substitute it for a certified complete standalone device build. |
| Installed APK native helper | Four tests passed via isolated host Kotlin/JUnit harness. `:app:testReleaseUnitTest` was missing, so the attempted Gradle command executed no tests. |
| `git diff --check` | Prior pass; line-ending warnings were retained separately. |
| Android hardware/live cloud | No attached device; hardware, OAuth/rules deployment and multi-device acceptance pending. |

**Current documentation task:** source/configuration/test/report inspection only; no analyzer, build, test, install, deploy or production request was rerun. Revalidate relevant checks against new changes; do not present these historical counts as fresh evidence after code changes. Focused tests are included in full-suite counts and must not be added to them.

## Safe development environment facts

The repository is a local Flutter/Dart workspace with PowerShell tooling and an existing Android toolchain. Package `jain_stories_app` and Android `com.balnadu.app` are different identifiers; the stale README conflates them. `pubspec.yaml` remains **1.0.0+1**, and `lib/app_info.dart` supplies a separate display constant. Android uses compileSdk36, Java17, AGP9.0.1 and existing Gradle cache configuration; do not upgrade or delete caches merely to reproduce prior commands. Read local setup rather than persisting secrets or machine-specific credential paths here.

The task-entry inventory covered **1,159 existing files**, including `lib/`152, `test/`121, assets291 and checked-in `client/`267. Inventory is not a claim that generated browser JavaScript is authored application logic, every binary was semantically inspected, or every prior report is current. The deduplicated direct-inspection set contains **178 source/configuration/test files: 105 under `lib/`, 51 under `test/`, and 22 native/Web/build/configuration files**. These received full or targeted substantive reads; this is not a claim of line-by-line coverage of every repository file. Installed skills, secondary documentation, dependency-library checks and hash-only/generated inventory are separate. The safe current-text credential-pattern scan covered 477 files; that scan count is not additional semantic source coverage.

## Documentation verification and preservation result

All ten requested Markdown documents were reopened. Static checks resolved **584 repository source/path references**, including expanded grouped paths and bounded explicit line references, **80 local Markdown links/anchors**, and **108 explicit source symbols** without an unresolved reference. Intentionally absent expected credential paths and the explicitly disclaimed installed-package path were treated as documented absences, not existing modules. All 13 canonical SEC records have the required finding fields; classification counts match across the security files. All 50 engineering rules carry EXISTING, DOCUMENTED or RECOMMENDED labels. The 32 main palette rows were checked against current source. These checks do not certify every prose assertion or runtime outcome.

A safe scan of the ten documents found zero private-key/token/credential-URL patterns and zero copied actual Firebase client configuration values; no secure-store contents or private child records were read. Pattern absence is not an exhaustive machine/history secret guarantee. Official Android backup/signing and Firebase API-key documentation was consulted for narrowly scoped platform interpretation; it is not evidence of live Balnadu provider settings.

The final read-only integrity comparison matched the task-entry aggregate content hashes for **all 1,159 inventoried existing files**, covering every tracked/nonignored source/configuration/asset/test/tool file plus the explicitly included local Android configuration. Hashes and sizes also matched for **five existing release artifacts**: both universal APK copies, the separate ARM64 investigation APK, `build/web/main.dart.js` and `build/web/index.html`. HEAD and all **35 pre-existing Git status entries** were unchanged. Exactly these ten new `brain/` Markdown files were added, with exactly four in `brain/security/`. Ignored caches or other unrelated machine files were not exhaustively hashed. No code/configuration/assets/dependency changes, builds/tests, security fixes, commit, push or deployment occurred in this documentation task.

## Session handoff and freshness checks

1. Read these six files: [Prd.md](Prd.md), [Architecture.md](Architecture.md), [Rules.md](Rules.md), [Phases.md](Phases.md), [Design.md](Design.md), and this memory.
2. Read the four linked security documents; keep finding IDs/classifications consistent and do not implement suggestions without scoped authorization.
3. Inspect current source for the affected workflow and any repository instructions/installed skills. Source wins when old prose disagrees.
4. Inspect `git status`, relevant diffs and recent history. Establish a task-entry baseline in memory or authorized artifacts without discarding user work.
5. Compare current revision and dirty paths with this document. Revalidate dependency/build/platform/provider claims that can change; preserve explicit unknowns.
6. Make narrowly scoped changes, preserve storage/content/protected components and test actual failure/gesture/lifecycle boundaries. Never modify tests only to hide regressions.
7. Read existing successful logs before repeating expensive full builds. Check active processes if resuming an interrupted build. Report skipped/failed/pending checks separately.
8. Update only authorized documentation with the new evidence, date and revision. Do not imply a local build, commit or deployment happened merely because it is listed as a recommended next step.

Revalidation triggers include edits to auth/cloud/rules, storage/PIN/backup, native channels/signing/manifest, theme/motion/haptic defaults, content/page ordering/quiz logic, dependencies, deployment or protected reader mechanics. The ten `brain/` documents are the current handoff; earlier reports remain useful evidence with their own dates and scopes, not evergreen truth.

## Phase 1 final validation results

Analyzer: 0 issues. Full suite: **1528 passed, 333 existing visual skips, 0 failures**. Focused security suite: **42 passed**, included in the full total; separate unchanged-HEAD SEC-004 reproduction: **1 passed**. Web and Android APK release builds passed; git diff --check passed. Physical Android remains **pending** (no attached device). Exact logs/source hashes are in `.codex-review/parent_security/package/VALIDATION_SUMMARY.json`. No commit, push, deployment, installation, user-data clear or signing/Firebase-rule change occurred.

## Android performance and stability pass — 28 October 2026

Optional asset-audio probing now follows the first frame; prose prewarming re-resolves evicted neighbours and prioritizes the destination. No UI, motion, artwork, security, dependency or signing changes. Controlled minimal-shell host timing with a simulated 150 ms plugin response: median 181.874 ms awaited versus 23.151 ms deferred; not full-app or physical Android startup. Same cache regression fails on original reader source and passes final source; pending hits add zero requests.

Fresh validation: analyzer clean; 1530 passed, 333 existing visual-export skips, zero failures; Web and universal Android release builds passed. Offline host: 12 reader combinations, service restart and profile isolation passed. Inventory: 225 referenced image paths, 14 existing missing Chilataputra illustrations (unchanged). Review fonts injected locally; production cold offline fonts remain unverified. No Android device attached; physical startup/frame timing/RSS/TTS/OS restart/share checks pending. Review: `.codex-review/share/Balnadu_Android_Performance_Stability_Review.zip`. No commit, push, deploy or install.

## Premium authentication redesign — 29 October 2026

Baseline HEAD `15bc94d`, clean task-entry working tree. Implemented the Living Storybook gateway using the original logo and full-aspect approved Bahubali panorama, scoped glass forms, Google-first alternatives and centered translucent reset. EN/HI/KN copy, existing services/validation/data ownership and protected main-app features are preserved. One 280 ms first-entry introduction, 240 ms navigation/reset motion, approved button spring, reduced-motion/static and high-contrast material branches.

The current owner-supplied Firebase file now matches the actual signer SHA-1. A further confirmed release-only issue was reproduced: app raw/keep.xml overrode the Google plugin file and stripped default_web_client_id despite correct generated XML. The app keep list now preserves this dynamic resource alongside existing notification/launcher entries; final aapt2 checks confirm the matching Web client in the APK. No Firebase configuration replacement or Console change occurred. Live provider/SHA-256 registration and physical Google login remain owner checks.

Final validation: analyzer clean; **1585 passed, 333 existing visual skips, zero failures**; Web and universal Android release builds passed. Added 50 responsive/motion/loading cases and one failing-before/passing-after OAuth shrinker regression. An existing account layout test's repeated HTTP font failure was removed with licensed local test-only font fixtures; app font configuration is unchanged. Actual Flutter before/after and intermediate-frame GIF evidence uses synthetic auth data and locally injected review fonts. Keyboard captures simulate native insets. No Android device is attached; OS keyboard/autofill, TalkBack, frame performance, Google Sign-In and existing-account/cloud runtime acceptance remain pending. The browser policy blocked the local gallery URL; archive/local reference checks cover its offline files without claiming a browser runtime pass.

Review ZIP: `.codex-review/share/Balnadu_Premium_Authentication_Redesign_Review.zip`. Universal APK: `build/app/outputs/flutter-apk/app-release.apk`, 312533903 bytes / 298.056 MiB, version 1.0.0+1, package com.balnadu.app, ARMv7/ARM64/x86_64; SHA-256 `2CEDE1E98D10BEC9338EC65E2B7C3F08C080559445FC85D2EA8AA91D74001C58`. Signature v2 verifies with the unchanged Android Debug certificate. No commit, push, deploy, install, uninstall, data clear, signing change or live user mutation occurred. Detailed final evidence and residual owner checks are in the review package.


## Account flow polish and optional setup — 29 October 2026

Started from clean pushed HEAD 74ec6b4. Owner reports Google Sign-In now working; the native/Web SDK path, Firebase JSON/options, Gradle, OAuth resource keep-list and signing are preserved. Auth grounds are warmer, Login/Create have a fixed centered brand/Back header, alternate account buttons are full width and Settings email copy is clearer in all three languages. Settings-owned AuthScreen now dismisses on successful guest/account entry; gate-owned entry retains AuthGate semantics.

Optional setup is requested only by explicit successful login/create, after workspace/initial syncing and progress conflict resolution. It offers language (honoring parent lock), tap-only notification permission, Family Dashboard information/unchanged parent gate and actual About routing. Back from subroutes returns to setup; dismissing setup does not sign out. No reminder setting/schedule, profile creation rule, migration or production account data changed.

Full regression: 1607 passed, 333 pre-existing visual skips, zero new skips/failures. Focused account/setup/workspace run: 26 passed. Actual Flutter capture evidence includes baseline/corrected guest behavior, fixed header, localized/narrow/light-dark and new setup. Review: .codex-review/share/Balnadu_Account_Flow_Setup_Review.zip and Balnadu_Account_Flow_Before_After.png.

Release Web and universal Android APK builds passed. APK: build/app/outputs/flutter-apk/app-release.apk; 312681359 bytes / 298.196 MiB; SHA-256 FA8ECC2BB5B67155EFD08F539644CBAC319A1D7E066BF88BB88FEAE5242AA9C0; version 1.0.0+1; package com.balnadu.app; ARMv7/ARM64/x86_64. apksigner v2 verification and packaged Firebase/Web client comparisons pass with the unchanged Android Debug signer. Gradle signingReport agrees. No attached Android device, so physical Google Sign-In, OS permission/keyboard/autofill, TalkBack and performance were not retested. No commit, push, deploy, install, uninstall, data clear or live user mutation. Final analyze/archive outcomes are recorded in the review package.

## Auth/setup polish follow-up — 29 October 2026

Entry had 21 modified/untracked paths from the prior account-flow task. They were preserved; this follow-up has an incremental source patch against a saved working-tree baseline in `.codex-review/auth_setup_polish`. User reports Google Sign-In working on their phone; the working auth service, Android/Firebase configuration and signing identity remain unchanged. No connected Android device was available for this follow-up.

Review artifact: `.codex-review/share/Balnadu_Auth_Setup_Polish_Review.zip`. It includes actual Flutter captures with synthetic state, comparison, validation logs and APK metadata. Screenshots supplied with real credentials were not copied into artifacts. Device Google login, notification OS prompts/delivery and visual acceptance need final physical verification. See packaged VALIDATION_SUMMARY.json for final measured test/build counts.

Final follow-up validation: 1,625 tests passed, 333 existing visual skips; flutter analyze found no issues; web and universal Android release builds passed. APK signature and packaged Firebase/OAuth values match the unchanged local configuration. Final APK size/checksum/signing details are in the new review package.
