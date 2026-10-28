# Balnadu attack-surface inventory

## Phase 1 parent-security remediation — 28 October 2026

The parent surface now has live authorization at dashboard/setters; PIN checks use persisted backoff. Import/reset enforce configured-PIN authority independently of the optional dashboard lock and revalidate child/workspace/account identity before apply. Profile/workspace transitions serialize with destructive writes. Unknown secure storage only offers retry, never implicit credential replacement.

See [the current SEC-001–004 status](threat-model.md#phase-1-parent-security-remediation--28-october-2026) and `.codex-review/parent_security/package/VALIDATION_SUMMARY.json` for final evidence and residual limits. Original documentation-only evidence below is retained as history, superseded for these four IDs. No installation, data clear, signing/Firebase-rule change or release was performed.


Verified **2026-10-28** from the current working tree, not an idealized mobile architecture. See [Architecture](../Architecture.md) for wiring and seven data-flow diagrams; [threat-model](threat-model.md) defines evidence levels, trust boundaries, severities and the shared SEC-001–013 registry. No application change, live API request, database read, penetration test or exploit execution was performed.

## Entry points and owners

### 1. Account entry, password and provider flows

- **Surface / owner:** Welcome/login/register/guest UI (`lib/auth/auth_gate.dart`, `lib/screens/auth/auth_screen.dart`), password reset/change dialogs and `AuthService` / `FirebaseAuthBackend` (`lib/services/auth_service.dart`).
- **Received data / trust:** User-supplied name/email/password/current-password/confirmation; Google provider identity, SDK auth state and errors are external inputs. Passwords are transient UI/SDK inputs, not ordinary app preferences.
- **Authentication / authorization:** Firebase Google/email-password auth; Guest is an explicit local mode. Password changes require an eligible password provider, current-password reauthentication and UID checks. A Firebase account is the cloud owner; it is not proof of the device-level parent PIN or a separate administrator role.
- **Validation:** `lib/services/auth_validation.dart` checks email/password/confirmation; submission/busy guards and localized error mapping exist. Client checks do not establish external provider quotas, authorized domains or enumeration settings.
- **Persistence / mitigation:** SDK-managed session; explicit guest/UID workspace selection and stale-operation guards. `AuthSessionCloudRepository._request` verifies an authorization failure before ending the current login and avoids affecting a newer UID. No custom token database or private backend credential was found.
- **Concern / evidence:** SEC-007/009 cover external identity/configuration verification. MFA, verification-email enforcement, account-deletion/retention UI and provider rate controls require product/provider review; their absence is not automatically a new vulnerability. Inspect `test/auth/` and `test/cloud/workspace_gate_test.dart` for actual assertions, not live-service guarantees.

### 2. Parent PIN, recovery and guardian controls

- **Surface / owner:** `ParentGateScreen`, `PinSetupScreen`, `PinUnlockScreen`, `ForgotPinScreen` in `lib/screens/parent_gate_screen.dart`; `FamilyDashboardScreen` and `ParentService`.
- **Received data / trust:** Four-digit local PIN, chosen recovery question/normalized answer, target/quiet-hour/lock selections and lifecycle events. The threat includes a child/local user with the app open, not assumed root/sandbox access.
- **Authentication / authorization:** Device-level PIN gate on dashboard entry; reset paths ask for a PIN when set. No server-enforced guardian/child RBAC exists. Child profile switching is intentionally a separate identity selector.
- **Validation:** PIN format and recovery input normalization; three-attempt/30-second process-memory recovery cooldown. PIN equality currently has no shared attempt limit. Service setters do not independently require a capability.
- **Persistence / mitigation:** PIN/recovery use `ParentSecretStore`; controls use device/profile preference scopes. Session flag clears on background/disposal. Legacy PIN migration retains its old key until secure write succeeds.
- **Concern / evidence:** SEC-001, SEC-002, SEC-004 and SEC-011. Clearing a boolean is insufficient if a mounted dashboard does not gate its body/actions. Daily reading target is a goal; weekly selector is explicitly unfinished tracking, not a verified hard usage restriction. `ParentService.setLanguageLocked` is enforced at relevant language controls but no production setter UI was found.

### 3. Local child identities, workspaces and progression

- **Surface / owner:** Profile creation/name/avatar selection, switcher/quick switch, readers/quizzes/glossary and `ProfileService`, `ProgressService`, `TrackedPreferences`, `PreferencesAccountStore` (`lib/services/`, `lib/models/local_profile.dart`).
- **Received data / trust:** Child-entered display names, selected built-in avatar IDs, quiz answers, local activity timestamps and selected profile IDs; account UID/guest transition comes from the auth owner.
- **Authentication / authorization:** Maximum five sibling child profiles, not child accounts or a permission hierarchy. Service-level avatar unlock checks exist. Guest/UID workspaces are separately checkpointed/switched by `CloudSyncService`; profile IDs alone are not an account authorization boundary.
- **Validation:** Local profile creation caps the count and trims/rejects empty names; `CloudAccountSnapshot.validate` separately checks cloud profile-ID length/uniqueness and portable child data. Progression validates known story/avatar/badge keys and typed data. Client-owned educational scores are not claimed tamper-proof against a device owner/custom client.
- **Persistence / mitigation:** SharedPreferences is immediate local state; profile-scoped keys and workspace checkpoints isolate the intended account state. Local photo paths may remain in a same-device owner checkpoint but are never portable-cloud secrets. No SQLite/raw SQL database was found.
- **Concern / evidence:** OS/browser/local-backup access and recovery policy (SEC-005/012). No proof of cross-UID progress leakage was established; current workspace/epoch tests are a positive control. Intentional child switching and service-level `deleteProfile` must not be described as an exposed administrator API or an implemented delete-profile UI.

### 4. Selected backup import and destructive restore

- **Surface / owner:** Settings `_importData` (`lib/screens/settings_screen.dart:463–580`), `BackupService.decodeAndValidate` / `restore` and `ProgressService.restoreBackupData`.
- **Received data / trust:** A user-selected external JSON file is untrusted, including filename, size report and contents. It is not a network upload/API and cannot supply arbitrary restoration paths through the allowed schema.
- **Authentication / authorization:** Local picker plus explicit overwrite consent; no parent PIN gate on this path. PIN-protected reset is a different path. SEC-003 addresses this policy parity, not a parser-to-code-execution claim.
- **Validation:** Reported length and read bytes capped at 5 MiB; nonempty/UTF-8/JSON/envelope/app/version checks; allowlisted keys/types/enums/dates and known story/page/score/badge constraints; supported language/theme only. `BackupService` rejects credential/control/photo-path fields before writes. The cap limits input, but no blanket denial-of-service proof for every parser/plugin is claimed.
- **Persistence / mitigation:** Replaces current active child's portable progression and selected preferences/theme/language; does not create every child or restore PIN/photos. Batched publication and best-effort rollback exist. Async owner/profile/account changes need deliberate regression coverage.
- **Concern / evidence:** SEC-003 and SEC-012; valid schema proves shape, not guardian authority, authenticity or complete family recovery. `test/backup_service_test.dart` covers round-trip/rejection/whitelist and temporary-file cleanup cases. Best-effort rollback is established from `lib/services/backup_service.dart:125–149`; dedicated restore-failure/rollback test coverage remains pending.

### 5. Backup export, result sharing and temporary files

- **Surface / owner:** Settings `_exportData`, `BackupService.writeTemporaryBackup`, `ShareService`, `ShareImageCacheService`, `lib/widgets/share_card.dart`.
- **Received data / trust:** Existing whitelisted child progression and rendered result-card content; system share/save handlers and selected recipients are outside the app trust boundary.
- **Authentication / authorization:** Explicit local user action; no remote upload credential in the app. Do not infer a parent-only export policy that is not implemented.
- **Validation:** Controlled generated backup/share names; export derives from current schema, not arbitrary preferences. Share-image cache clearing matches only app-generated achievement-file prefix, not user backups/APKs/story assets.
- **Persistence / mitigation:** Plain JSON backup and temporary share-image files; native sharing may copy data to recipient storage beyond app control. Credential/photo/control exclusions are real mitigations, not a guarantee all included child activity is nonsensitive.
- **Concern / evidence:** SEC-012 privacy/retention messaging; error logs may contain provider paths, so sanitize before support sharing. No actual private child files or share recipients were inspected.

### 6. Gallery images and local avatar rendering

- **Surface / owner:** `AvatarPhotoService.pickFromGallery` / `_persist` (`lib/services/avatar_photo_service.dart`), `ProgressService.setAvatarPhoto` and `lib/widgets/profile_avatar.dart`.
- **Received data / trust:** System-selected XFile/content-provider result; media bytes/paths and picker failures are external. No app camera/microphone capture endpoint was found.
- **Authentication / authorization:** OS picker permission/user selection; app child identity chooses its photo. Existing shared-device policy is not verified parental consent for every privacy use.
- **Validation:** Picker requests 512×512 maximum/quality 80; empty/unreadable/cancel/permission cases handled. XFile bytes are written under a generated app documents `avatars/` filename. Validity is checked before persisting the new path; rendering has a built-in fallback. A requested picker resize is not an independent file-format security validator.
- **Persistence / mitigation:** Device-local file and path; prior owned photo cleanup; no Firebase Storage upload and no portable photo bytes/paths. Device checkpoints may retain same-owner paths.
- **Concern / evidence:** SEC-010 logs metadata. Plugin decoder behavior, unusual provider MIME/size, local file cleanup and Web photo limitations require runtime review; no arbitrary path import/file disclosure exploit was established.

### 7. Firestore requests and account synchronization

- **Surface / owner:** `CloudSyncService`, `AuthSessionCloudRepository`, `FirestoreCloudProgressRepository`, `CloudAccountSnapshot`, `PreferencesAccountStore`; `lib/main.dart` registers the real coordinator.
- **Received data / trust:** External document metadata/children/revisions/server timestamps and auth/session transitions. Actual paths are `users/{uid}/metadata/main` and `users/{uid}/children/{profileId}`. These are SDK document operations, not app-owned REST endpoints.
- **Authentication / authorization:** Firebase user UID; repository guards before/after async operations; committed rules require `request.auth.uid == uid`. Guest sends no Firestore operations. Exact deployed rules/provider/App Check state is unknown.
- **Validation:** Schema/version/profile IDs/max-five children, portable backup allowlist, no binary data and 450 KiB serialized-child client bound; validated reads before restore; transaction revision compare-and-swap; bounded attempts/timeouts. Client controls do not constrain an alternative authorized client.
- **Persistence / mitigation:** Local SharedPreferences stays usable offline; dirty/checkpoint state, epochs, debounced uploads and retry/conflict choice protect owner/workspace continuity. No arbitrary merge or unconditional cross-UID overwrite is claimed. Account Settings currently omits sync-status/manual Sync now UI although automatic sync still exists.
- **Concern / evidence:** SEC-008/009. Server schema/path hardening and deployed-rule/emulator verification remain distinct. No Firebase Storage, Cloud Functions, FCM push, custom administrator server or broad collection query was found in this implementation.

### 8. Search, authored stories, quizzes and glossary

- **Surface / owner:** `SearchTabController` / `_filterStories` / `AllStoriesPage` in `lib/screens/search_tab.dart`; compiled content in `lib/data/`; reader/quiz models and screens; `GlossaryService`.
- **Received data / trust:** Local query/tag selection and quiz answers; story prose/comic text/asset metadata are authored application content, not a public content upload. All eight catalog IDs are local.
- **Authentication / authorization:** Guest/local reading works; parent language lock is checked by relevant controls. Quiz/avatar progression checks occur in services, not just visible disabled states.
- **Validation:** Search performs local string/tag matching, not SQL, remote query construction or executable HTML. Glossary uses escaped authored aliases and Unicode boundary matching; display uses Flutter text spans. Unknown story IDs fall back through the existing catalog resolver, not an arbitrary file/network fetch.
- **Persistence / mitigation:** Query/tag UI state is retained in memory across rebuilds; reader/quiz/glossary activity persists through the progression service. No public CMS/admin content editor was found.
- **Concern / evidence:** Preserve trusted asset paths/translations and service progression checks. `StoryImage` generically supports network URLs, but current catalog usage is bundled; support for a URL is not proof stories are fetched remotely or an SSRF backend exists. This surface has no established injection vulnerability in this audit.

### 9. Android installed-APK MethodChannel and intents

- **Surface / owner:** `android/app/src/main/kotlin/com/balnadu/app/MainActivity.kt`, `configureFlutterEngine`; `InstalledApk.prepare`; About `_shareBalnadu` at `lib/screens/about_page.dart:920–959`.
- **Received data / trust:** Only fixed `prepareShare` with no arguments is accepted. ApplicationInfo source/splits and app cache come from Android, not a channel-supplied path. A Flutter channel is an in-process bridge, not automatically an exported Android service/remote endpoint.
- **Authentication / authorization:** Calling app process/system plugin flow; no caller-provided filesystem privilege delegation. Exported MainActivity is the launcher, not a discovered deep-link/file-command handler.
- **Validation:** Unknown method/non-null args rejected; split installation refused; missing/empty source/cache/delete/copy failures fail rather than reuse old bytes. Fixed `share/Balnadu.apk`, concurrent-share guard, APK MIME type and nonexported recipient file-provider integration.
- **Persistence / mitigation:** Copies installed APK into temporary app cache; does not export user data or re-sign it. Background task queue avoids the main-thread copy. Recipient permission/install/update is an OS/user boundary.
- **Concern / evidence:** Universal output remains available; split-only distribution breaks this workflow. Source-based cache copying can require about two extra universal-APK-sized files (~596 MiB for the reviewed APK), a low-storage acceptance issue, not a measured RAM peak or arbitrary-file exploit. Native Gradle test task is absent; existing helper's four tests passed in a prior isolated JVM harness, not on a device (SEC-013).

### 10. Notifications, haptics and narration

- **Surface / owner:** `LocalNotificationService`, `BalnaduHapticService`, independent `ReaderPageWheel`, `NarrationConfiguration`, Settings preview and prose reader.
- **Received data / trust:** Settings/timezone/OS permission results, notification tap payload, platform voice inventory and lifecycle events. Local notifications do not imply an FCM backend. TTS voice capability comes from the OS/provider.
- **Authentication / authorization:** User opt-in/default-off notifications and app haptic preference; OS notification/exact-alarm permissions. Page-wheel haptics are independent. Parent schedule is local, not remote authorization.
- **Validation:** Profile/time validation, old-profile schedule cancellation, exact→inexact fallback, bounded voice resolution and compatible-locale checks; haptic cooldown/token/lifecycle/owner guards suppress stale/duplicate events.
- **Persistence / mitigation:** Selected preferences and device scheduling metadata have distinct scopes. Active prose TTS receives localized story text; a selected voice may require network. The bundled-asset audio service exists but has no current production playback caller and no bundled narration audio.
- **Concern / evidence:** OS delivery/voice availability/haptic feel and provider-side voice processing require runtime acceptance; do not promise fully offline narration or certify motor behavior from mocks. Quiet Hours timing is SEC-011. No microphone recording surface was found.

### 11. Fonts, provider photos and external URL handlers

- **Surface / owner:** `AppTheme` uses `google_fonts`; Account avatar uses `Image.network` for the provider photo; About opens hardcoded contributor HTTPS links/support email; Settings feedback uses a constructed mail URI (`about_page.dart`, `settings_screen.dart`, `widgets/auth/account_section.dart`).
- **Received data / trust:** Font responses and provider-supplied photo URL/content are external; mail/link handlers and browsers are recipients. App-authored links are not free-form user redirect input.
- **Authentication / authorization:** Font/image retrieval is outside the child's profile authorization; Firebase SDK supplies account identity. Mail/share is an explicit user action. No account password is deliberately put into mail/link parameters.
- **Validation:** Font package checks expected byte length/checksum and tries bundled/cache before HTTP; URI construction/encoding and handler/error fallbacks exist. No app runtime-font-fetch disable setting was found. External provider URL/decoder trust remains a dependency boundary.
- **Persistence / mitigation:** Font cache/provider network metadata; no custom file upload/server proxy. Current text fonts are not bundled by the app, so first-launch offline typography is not established.
- **Concern / evidence:** Privacy/network/offline behavior is a documented integration constraint, not a new private-key leak or demonstrated code-injection exploit. Review provider/handler policies and avoid adding private data to diagnostics/URLs.

### 12. Web origin, native plugins and deployment artifacts

- **Surface / owner:** `web/index.html`, `web/manifest.json`, Flutter bootstrap, checked-in `client/` compiled snapshot; generated plugin/platform host code and locked dependencies.
- **Received data / trust:** Browser-origin storage/session state, selected files, external SDK/font resources, hosted application bytes and service-worker/browser mechanisms. Host/operator and dependency compromise are separate supply-chain threats.
- **Authentication / authorization:** Firebase SDK auth and committed data-ownership policy; browser same-origin/security policy and hosting TLS/headers are external controls. Local PIN is not a browser-origin encryption/administrator boundary.
- **Validation / persistence:** Flutter text/Canvas rendering is not arbitrary HTML evaluation; no app-owned `innerHTML`, WebView HTML injection, custom cookie-authenticated REST route or SQL path was found. SharedPreferences/Firebase browser persistence is origin-scoped and accessible under that origin's compromise; no all-browser-XSS safety claim follows.
- **Existing mitigation:** Lockfile, trusted package repositories, local authoring/asset paths and narrow native bridge. `firebase.json` declares Flutter options/rules, not Firebase Hosting/Functions. No current Render/Catalyst deployment or CI configuration was found. Absence of CSP meta in an HTML file does not prove response headers are absent.
- **Concern / evidence:** Production host/TLS/CSP/CORS/headers/service-worker/update policy, actual package advisories, native-plugin behavior, iOS/desktop signing and all live cloud policy remain unverified. No package upgrade, network scan or deployed artifact test was performed. SEC-006/009/013 cover applicable signing, external verification and test gates.

## Applicability of required categories

| Category | Status | Actual evidence / boundary |
| --- | --- | --- |
| Public endpoints | External services implemented; no app-defined public REST server found | Firebase Auth/Firestore SDK, font/photo retrieval. Live deployment policy unknown. |
| Internal endpoints | Native in-process channel implemented | Only `balnadu/installed_apk`; not a remotely addressable service. |
| Authentication | Implemented | Firebase Google/email-password, explicit Guest, local parent PIN; separate mechanisms. |
| Authorization / RBAC | Owner UID + local gate implemented; no general child/admin RBAC | Committed rules; parent issues SEC-001/003; sibling profiles intentional. |
| Sessions / tokens | Implemented | SDK auth persistence, UID epochs/workspaces; device parent session has SEC-001/004. |
| User inputs | Implemented | Auth, profile names, quiz choices, PIN/recovery, settings; validation varies by owner. |
| Search inputs | Implemented, local only | `SearchTabController`, `_filterStories`; no SQL/API query surface. |
| File imports / uploads | Local file/media imports implemented; no discovered server file upload | Backup picker/gallery; no Firebase Storage integration. |
| Backup / restore | Implemented, limited scope | Active-child whitelist; SEC-003/005/012. |
| Local database | SharedPreferences/SDK caches/files implemented; SQL not implemented | Workspace/profile keys and secure store; no app SQLite repository found. |
| Cloud database | Implemented | Direct Firestore owner documents; deployed rules unknown. |
| File storage | Implemented locally | App documents avatars, controlled temporary backup/share/APK files. |
| Secure storage | Implemented | `DeviceParentSecretStore`; actual per-platform/runtime protection not certified. |
| Platform channels | Implemented | One app-owned channel; other plugin channels are dependency-owned. |
| Android permissions | Implemented | App notification/boot/exact-alarm; merged dependencies add network/vibration etc. Permission presence is not proof of use/consent outcome. |
| Intent handling | Implemented via launcher/plugins | Notifications, share/picker/TTS/mail; no custom arbitrary-action executor found. |
| Deep links | Custom app deep-link flow not implemented/found | Main manifest launcher only; provider callback activities are dependency integration, not a custom app routing API. |
| Webhooks | NOT APPLICABLE to inspected implementation | No webhook receiver or app server/Functions handler found. |
| Third-party integrations | Implemented | Firebase, Google identity/fonts, TTS/local notifications/pickers/share/URL/secure storage. |
| Admin surfaces | Custom remote admin surface NOT IMPLEMENTED | Local guardian dashboard is not a backend admin console; provider consoles outside scope. |
| Network / deployment exposure | SDK network use implemented; live hosting UNKNOWN | Static Web/client artifacts; no verified current host or response policy. |
| Browser boundaries | Applicable to Flutter Web | Origin storage/session/SDK/host trust; runtime acceptance and headers unknown. |
| Native plugins | Implemented | Locked pubspec dependencies and platform registrants; static inspection is not a plugin penetration audit. |
| Supply chain | Applicable | `pubspec.lock`, Gradle/plugin versions, package/image/font dependencies; no current advisory clearance claimed. |
| Debug / release | Implemented configurations | Production entry vs debug-only Motion Lab, release/AOT APK with debug certificate SEC-006. |

## Boundaries not certified

No app-defined SQL injection, arbitrary remote command execution, cross-UID database access, private Firebase key leak, malicious installed package or external exploitable XSS was established. No backend admin, webhook, hidden server or API endpoint was invented. Conversely, lack of a finding is not exhaustive proof of safety: deployed rules, provider controls, browser headers, permission grants, release installation/update, parent lifecycle flows and secure-store recovery need the specific verification described in the [checklist](security-checklist.md).
