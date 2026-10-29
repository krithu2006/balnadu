# Balnadu technical architecture

## Phase 1 parent-security remediation — 28 October 2026

ParentService now owns explicit credential availability, live parent authority, durable PIN attempt state and target/session epochs. main.dart binds account changes to revocation. LocalMutationLock serializes BackupService restore and ProgressService reset with profile/workspace transitions; validation/rollback and the existing portable schema remain intact.

See [the current SEC-001–004 status](security/threat-model.md#phase-1-parent-security-remediation--28-october-2026) and `.codex-review/parent_security/package/VALIDATION_SUMMARY.json` for final evidence and residual limits. Original documentation-only evidence below is retained as history, superseded for these four IDs. No installation, data clear, signing/Firebase-rule change or release was performed.


Last verified: **28 October 2026**. Source baseline: `8bd154bfdc562b03e81d764cbe694fc02f39bd5f` plus the **35 pre-existing modified/untracked paths** at task entry. The working tree, rather than clean HEAD alone, is the implementation described here. This documentation task did not build, test, contact production services, or modify application behavior.

Evidence labels used below: **SOURCE** means verified from current implementation; **TEST** means a current test was inspected, not rerun; **BUILD CONFIGURATION** means repository configuration; **PRIOR VALIDATION** means an existing dated result; **INFERENCE** and **REQUIRES VERIFICATION** identify limits. See [Memory.md](Memory.md) for continuity and the [security threat model](security/threat-model.md) for the shared `SEC-*` findings.

## System shape and stack

Balnadu is one Flutter application with compiled, localized educational content, device-local child workspaces, optional parent accounts, and direct Firebase access. There is no separate Balnadu application server in this repository. Firebase Authentication and Cloud Firestore are real production code paths; the README's statement that accounts/cloud do not exist is stale. No Firebase Storage client, Cloud Functions implementation, custom REST API, Catalyst backend, webhook handler, or administrator console was found in the inspected project. This does not establish what may exist outside this repository.

```mermaid
flowchart TD
  UI[Flutter screens and reusable widgets] --> GX[GetX services and screen controllers]
  UI --> CQ[Compiled story comic quiz and glossary data]
  CQ --> ART[Bundled artwork and shaders]
  GX --> SP[TrackedPreferences / SharedPreferences]
  GX --> PIN[ParentService]
  PIN --> SS[FlutterSecureStorage]
  GX --> AS[AuthService / FirebaseAuthBackend]
  AS --> FA[Firebase Authentication / Google sign-in]
  SP --> CS[CloudSyncService]
  AS --> CS
  CS --> LS[PreferencesAccountStore]
  CS --> AR[AuthSessionCloudRepository]
  AR --> FR[FirestoreCloudProgressRepository]
  FR --> FS[Firestore users / UID subtree]
  UI --> PL[Platform plugins and Android channel]
  PL --> OS[Speech notifications gallery files share sheet haptics]
  UI --> GF[Google Fonts runtime loader]
```

**SOURCE:** `lib/main.dart:30–75`, `lib/services/auth_service.dart`, `lib/services/cloud_sync_service.dart`, `lib/services/cloud_progress_repository.dart`, `lib/data/sample_stories.dart`. The diagram shows ownership relationships, not separate processes for every box.

| Concern | Actual implementation and version evidence |
| --- | --- |
| Flutter/Dart | `pubspec.yaml` requires Dart `^3.12.2`; the **27 October** validation log records Flutter **3.47.7** / Dart **3.13.5**. The SDK was not queried again in this task. |
| State and navigation | GetX **4.7.3** in `pubspec.lock`; `GetMaterialApp`, `Get.put`/`Get.putAsync`, reactive `Rx` values/`Obx`, `ever` workers, `Get.to`/`Get.off`/`Get.back`; ordinary Flutter Navigator routes also coexist. |
| Other state mechanisms | Local `StatefulWidget`/`setState`, animation controllers, and `InteractiveQuizSession extends ChangeNotifier`; this is not an exclusively GetX codebase. |
| Persistence | `shared_preferences` **2.5.5**, wrapped by `TrackedPreferences` for observable successful changes; `flutter_secure_storage` **11.2.0** for parent PIN/recovery secrets; avatar files via `path_provider` **2.1.6**. |
| Accounts/cloud | `firebase_core` **4.15.0**, `firebase_auth` **6.7.0**, `google_sign_in` **7.2.0**, `cloud_firestore` **6.10.0**. SDKs own transport/token internals. |
| Speech/audio | `flutter_tts` **4.2.5** is the active prose read-aloud path. `audioplayers` **6.8.1** and `AudioPlayerService.playAsset` exist, but no current production `playAsset` caller was found. |
| Device integrations | `share_plus` **13.3.0**, `image_picker` **1.2.3**, `file_picker` **13.1.0**, `url_launcher` **6.3.2**, `flutter_local_notifications` **22.3.1**, `timezone` **0.11.1**, `flutter_timezone` **5.1.0**. |
| Fonts/UI | `google_fonts` **6.3.3**, Material/Cupertino, custom glass/motion widgets, and three declared fragment shaders. App-specific visual behavior is implemented in Flutter; installed design skills are guidance, not runtime libraries. |

Versions in this table are lockfile resolutions, not claims that all dependencies are current or independently vulnerability-scanned.

## Source organization

| Location | Responsibility |
| --- | --- |
| `lib/main.dart`, `lib/auth/` | Service initialization, root app, account/workspace gate. |
| `lib/screens/`, `lib/screens/auth/` | Home/Search/Profile, Settings/About, parent workflows, readers, quizzes and authentication forms. Several controllers live beside their screen rather than in a separate controller directory. |
| `lib/services/` | Long-lived progress/profile/settings/parent/theme/language services; auth/cloud boundaries; backup, speech, notifications, sharing and local file handling. There is no general repository layer; the explicit repository boundary is used for cloud/auth testing. |
| `lib/models/` | Content structures, local child identity, saved quiz/progress entities, avatar/badge/glossary metadata, validated cloud snapshot. |
| `lib/data/` | Story/comic/quiz content and localized maps, avatar/badge definitions, search taxonomy and FAQ/auth/haptic translations. |
| `lib/widgets/`, `lib/theme/` | Shared material, reader engines/chrome, navigation, controls, dialogs, theme palettes and typography. |
| `lib/dev/motion_lab/`, `lib/main_motion_lab.dart` | Explicit development animation playground. `main_motion_lab.dart:6–11` rejects non-debug execution; normal `main.dart` does not import this entry point. |
| `assets/`, `shaders/` | Offline content/artwork, branding/avatars and fragment programs. Asset directories are individually registered in `pubspec.yaml:101–133`, because registration is not recursive. Declared audio directory is not evidence of a populated audio library. |
| `test/` | Unit/widget tests, offline SDK/repository fakes, content fixtures, and opt-in visual capture cases. No `integration_test/` directory exists at task entry. |
| `tool/`, `tools/` | Local capture, artwork/branding and review utilities; these are not application backend services. |
| `android/`, `ios/`, `macos/`, `windows/`, `linux/`, `web/` | Native/build/runner configurations. Their presence does not certify that every platform feature works. |
| `client/` | Checked-in compiled static Flutter web output, distinct from editable `web/` sources and the latest `build/web` result. Deployment freshness must be checked. |
| `docs/`, `.codex-review/`, `review_exports/` | Prior reports, design/content research and local review evidence. Prior prose can be stale and is secondary to code. |
| `.agents/skills/` | Installed `apple-design`, `animate`, `emil-design-eng`, `animation-performance` guidance. See [Design.md](Design.md). |
| `firebase.json`, `firestore.rules` | Generated client-platform registration and the committed Firestore rule-file reference. No Firestore index file is present; current repository calls read specific documents rather than collection queries. |

## Startup and dependency ownership

`main()` ensures Flutter initialization and requests portrait orientations, then initializes `ProfileService` **before** child-owned services. Profile initialization copies legacy single-child preference keys into Profile 1 before exposing the registry. Language, theme, settings, haptics, progress, notification and parent services then become available. Audio is registered synchronously; its optional bounded 300 ms probe runs after the first frame. Glossary and persistent Search controller are registered next. Parent initialization and account-session binding retain their existing order.

Auth is registered before the sync coordinator, with `FirebaseAuthBackend`; the coordinator is immediately initialized with the real Firestore repository wrapped by auth-session recovery, plus the local account store. `auth.init()` is intentionally started unawaited. `runApp` can show the branded gate while Firebase resolves. Optional asset-audio probing and notification launch synchronization run after the first frame. **SOURCE:** `lib/main.dart:30–75`, `lib/services/profile_service.dart:138–223`, `lib/services/audio_player_service.dart:29–56`.

```mermaid
flowchart TD
  A[main: Flutter binding and portrait request] --> B[ProfileService load or legacy migration]
  B --> C[Language Theme Settings Haptic Progress Notifications Parent]
  C --> D[Register Audio Glossary Search controller]
  D --> E[Register AuthService and CloudSyncService]
  E --> F[Start auth initialization without blocking runApp]
  F --> G[AuthGate: wait for auth resolution and local workspace]
  G -->|account or saved guest choice| H[Home navigator plus quiet-hours and conflict presentation]
  G -->|signed out| I[Separate authentication Navigator]
  H --> J[Post-frame audio probe and notification launch synchronization]
```

`AuthGate` wraps the application Navigator through `GetMaterialApp.builder`. It does not merely cover a still-live protected route with a login widget: changing out of an authorized context unmounts that Navigator. It separately creates an auth Navigator for dialogs/tooltips. Workspace readiness prevents showing the old account's UI while working preference keys are switched. `beforeSpaceSwitch` waits for the frame boundary so reader `dispose` callbacks can finish saving into the outgoing workspace. **SOURCE:** `lib/auth/auth_gate.dart:17–65`, `lib/main.dart:63–69,100–119`, `lib/services/cloud_sync_service.dart:100–153`; **TEST:** `test/cloud/workspace_gate_test.dart`.

## UI, navigation and state

`HomeController` owns the selected Home/Search/Profile tab. Home and Profile have page-storage keys; the separate Search controller persists query/tag/focus intent across tab reconstruction. `ResponsiveLayout` selects a desktop NavigationRail at its desktop breakpoint, otherwise `GlassNavCluster`; no independent web router/server route registry is involved. Double-tapping Search requests focus, and double-tapping Profile can quick-switch a child. Screens are commonly pushed with `Get.to`; the Home utility-menu route completes its reverse morph before its result dispatches Settings, About, parent entry or child switching. **SOURCE:** `lib/screens/home_screen.dart:32–215,550–653`, `lib/widgets/responsive_layout.dart`, `lib/widgets/home_utility_menu_route.dart`.

Major flows are:

- Home/Search/All Stories → Story Detail → Story Reader or Comic Reader → available quiz → result/progression presentation.
- Profile → My Avatar, reading/word/badge dialogs, child switcher and ParentGate/Family Dashboard.
- Home utility menu/Profile Settings action → Settings → account entry/password actions, preferences, local export/import and About/help.
- ParentGate → FamilyDashboardScreen after the local parent check; this is separate from signing into a Firebase parent account.

Reactive services persist the current child through `ProfileService.scopedKey`; workers reload when active child identity changes. Theme mode resolves system brightness in `AppThemeService`, then supplies the same palette to `ThemeData` and `AppColors`. Language uses `en_US`, `hi_IN`, `kn_IN` and translation maps; content constructors resolve localized copies while canonical IDs remain stable. Parent language-lock checks live in the selection UI; `LanguageService.setLanguage` itself is not a service authorization gate. **SOURCE:** `lib/services/{profile_service,settings_service,theme_service,language_service}.dart`, `lib/widgets/language_toggle_button.dart`.

## Content, readers and quizzes

`allStories()` assembles **eight** localized stories from Dart content modules. `Story` includes canonical ID, localized copy, pages/chapters, artwork paths, reading estimate, comic-page count and canonical search tags. `ComicPage`/`ComicPanel` include artwork and text positions/safe zones; `comicPagesForStory` maps the story ID to localized comic data. Content is not fetched from Firestore. `StoryImage` can render a network URL, but the inspected current story catalog uses bundled assets; this capability is not evidence of a remote content feed.

```mermaid
flowchart LR
  A[Home Search or All Stories] --> B[Story Detail with stable story ID]
  B --> C[Resolve localized compiled Story / ComicPage data]
  C --> D[Reader controller snapshots reader style and saved position]
  D --> E[PageFlipView or VerticalFlowView]
  E --> F[Settled intentional page change]
  F --> G[Save resume and reading activity]
  E --> H[Prose read-aloud via flutter_tts]
  E --> I[Comic zoom pan text magnifier]
  G --> J[Finish or exit: update time completion / available quiz]
```

Both readers select Page Curl versus Vertical Flow from their initial reader preference. The compact page wheel previews separately and commits an intentional settled selection to reader navigation; intermediate drag frames are not independent persisted progress. Comic zoom/magnifier state coordinates gesture ownership with turn engines. Artwork and text overlays use the existing normalized page/panel geometry. These mechanics and the dedicated haptics remain distinct from the general spring-button/haptic system. **SOURCE:** `lib/screens/{story_reader_screen,comic_reader_screen}.dart`, `lib/widgets/{page_flip_view,vertical_flow_view,reader_page_wheel,comic_text_magnifier}.dart`, `shaders/{page_curl,comic_page_curl,comic_liquid_lens}.frag`.

The legacy `Quiz` contract and `InteractiveQuiz` extension coexist. `InteractiveQuizSession` uses stable item IDs, immutable submitted answers, idempotent submit/advance and `ChangeNotifier`; it does not persist until the owning screen saves the finished attempt. Bahubali/Shravanabelagola/Parshvanath have legacy quizzes; Sukumaraswami has story/comic interactive variants. Current Chanakya/Gajakumara/Chilataputra/Vidyucchora quiz lookups are empty, so their reader completion must not be documented as an implemented quiz. **SOURCE:** `lib/models/{quiz,interactive_quiz,quiz_variant_progress}.dart`, `lib/data/{sample_quiz,interactive_quiz_repository,sukumaraswami_quiz_data}.dart`, `lib/screens/{quiz_screen,interactive_quiz_screen}.dart`.

## Models and sources of truth

| Entity | Authority and persistence |
| --- | --- |
| `Story`, `StoryPage`, `StoryChapter`, `ComicPage`/`ComicPanel` | Compiled `lib/data/` definitions plus bundled illustrations. `fromJson` helpers are not proof of an external content API. |
| `Quiz`, `InteractiveQuiz`, `QuizAnswer` | Compiled localized question records; active attempt in screen/session memory. |
| `StoryProgress`, `QuizVariantProgress` | `ProgressService` state backed by per-profile preference JSON. Story completion is based on a saved quiz result, not merely opening/finishing every story page. |
| `LocalProfile` | Registry with ID, name, built-in avatar, local custom-photo path and creation timestamp. `ProfileService` owns active/recent child identity. |
| Avatar/badges/glossary | Static families/definitions plus progress-derived unlocks and deduplicated earned/learned IDs. Quiz points determine avatar evolution/unlocks. |
| `ParentAccount` | Projection of Firebase user UID/name/email/photo/provider metadata; no child Firebase account or app administrator role. |
| `CloudAccountSnapshot` | Validated portable projection of each registered child using the backup whitelist; cloud is optional replication, not the per-frame UI store. |

## Device storage, progress and account workspaces

Ordinary application data is stored through SharedPreferences, not a SQL/NoSQL local database engine. Per-child keys use `profile_<profileId>_<key>`. `ProfileService.maxProfiles` is **5**; creation uses a timestamp-based ID. Legacy migration retains original source keys while copying them before creating the registry. Switching children changes identity and reactive service state; it is not separate authentication between siblings. A service-level `deleteProfile` exists and is used by cloud tests, but no production delete-profile UI was found. **SOURCE:** `lib/services/profile_service.dart:16–74,133–223,241–333`.

`ProgressService` owns quiz results, scores/stars, reading seconds, streak/activity dates, glossary IDs, earned/pinned badges, avatar progression and separate story/comic resume positions. Existing restore/reset/content migrations are part of persistence semantics and must be preserved. Its synchronous UI methods often begin asynchronous writes; an accepted local action is not a remote acknowledgement or a guarantee that every disk write survived a crash.

```mermaid
flowchart TD
  A[Settled reader / quiz / glossary / preference action] --> B[ProgressService or relevant active-child service]
  B --> C[Update reactive in-memory state]
  B --> D[Write scoped key through TrackedPreferences]
  D -->|successful changed write| E[LocalDataChange stream]
  E --> F[Mark portable account snapshot dirty]
  F -->|guest workspace| G[Remain device-local]
  F -->|signed-in UID and eligible| H[Debounce then revision-checked cloud transaction]
  H -->|failure| I[Retain local state and dirty flag; retry]
```

`TrackedPreferences` emits only successful changed writes. `batch` defers publication until multi-key operations finish; it is event coalescing, not a storage transaction. **SOURCE:** `lib/services/tracked_preferences.dart:11–76`, `lib/services/progress_service.dart:592–706,709–844,871–995`, `lib/services/cloud_sync_service.dart:79–93`.

```mermaid
flowchart TD
  A[Create child: valid nonempty name and capacity] --> B[Add LocalProfile and persist registry]
  B --> C[Switch active profile ID]
  D[Switcher / quick switch] --> C
  C --> E[Persist active and recent IDs]
  E --> F[Profile-ID workers reload Progress Settings Theme Language Parent controls]
  F --> G[UI rebuilds against selected child's scoped keys]
  E --> H[Portable registry / active ID change can schedule account sync]
```

There are **three different scopes** that future changes must not conflate:

1. **Child scope:** progress, portable preferences/theme/language, and selected parent settings use profile-prefixed keys.
2. **Account workspace scope:** `PreferencesAccountStore.switchSpace` archives the outgoing working keys and activates a separate guest or Firebase-UID cache. Keys are encoded names, not encrypted authorization. `AuthGate` and SDK/rules enforce session boundaries; local namespacing does not defend against a compromised app sandbox.
3. **Device scope:** parent PIN/recovery and certain parent options, device haptic opt-in, comic magnifier dock and native permission state. The haptic and dock keys deliberately bypass tracked portable serialization.

Workspace switching uses a persisted transition journal and commits the active marker last, with rollback/recovery on interruption. Unknown cache keys/owner mismatch are rejected. Outgoing UID caches are retained on sign-out; signing out does not erase account progress or clear child data. Custom photos remain app-local files and are excluded from portable backups/cloud; their paths can remain in local workspace caches. **SOURCE:** `lib/services/cloud_local_store.dart:45–145,317–426`, `lib/services/settings_service.dart:64–66,118–167`; **TEST:** `test/cloud/progression_spaces_test.dart`, `test/cloud/workspace_gate_test.dart`.

## Authentication, authorization and sessions

```mermaid
flowchart TD
  A[Welcome / Create / Login / Settings account action] --> B[AuthValidation and busy-operation guard]
  B -->|guest| C[Persist guest choice; no Firebase identity]
  B -->|email| D[Firebase createUser / signIn / reset]
  B -->|Google Android/native| E[GoogleSignIn authenticate; ID token to Firebase credential]
  B -->|Google Web| F[Firebase Google signInWithPopup]
  D --> G[Firebase authStateChanges projects ParentAccount]
  E --> G
  F --> G
  G --> H[CloudSyncService activates matching UID workspace]
  C --> I[Guest workspace]
  H --> J[AuthGate enters when workspace ready]
  I --> J
  G -->|sign-out / confirmed revoked login| K[Unmount app routes; preserve local UID caches]
```

**SOURCE:** `lib/services/auth_service.dart:58–202,231–295,298–520`, `lib/screens/auth/auth_screen.dart`, `lib/widgets/auth/account_section.dart`, `lib/auth/auth_gate.dart`.

- Firebase's auth-state stream is the account routing authority. `AuthService.canEnter` accepts a resolved account or deliberately saved guest choice, while a confirmed invalid login blocks entry.
- Email validation is shared at UI/service boundaries; passwords retain their exact characters and require at least eight characters in the app. Account creation updates display name. No email-verification or MFA workflow is implemented by this app; provider-console policies are unknown.
- Change-password is available only for a password-provider account with UID/email. The backend reauthenticates with the **current** password before update, rechecks UID, and retries recent-login reauthentication once. UI/provider checks alone are not treated as the authorization boundary.
- Firestore permission failure alone does not revoke an account: `AuthSessionCloudRepository` requests Firebase token validation only for current guarded authorization failures. Network failures leave the session/local state intact; confirmed invalid-token/disabled/deleted-user failures show sign-in recovery. Late failures from an old UID are guarded against ending the new session.
- Google ID tokens are passed transiently to Firebase credentials. Application code does not serialize auth tokens or passwords to its backup/preferences. Firebase/Google SDK session persistence and browser/native token handling remain dependency/platform responsibilities; `FlutterSecureStorage` is used for the parent PIN, not as a claimed custom Firebase token vault.
- SDK error codes are mapped to translated friendly copy rather than exposing raw backend exceptions. Password-reset messaging is deliberately generic. Backend quotas/rate limits, email protections, provider settings and actual OAuth certificate registration require external verification.

**TEST:** `test/auth/{auth_test,password_backend_test,auth_session_recovery_test,email_auth_test}.dart` covers offline/fake routing, reauthentication ordering, stale-UID behavior, inline errors and form validation. These tests do not establish live OAuth success, production Firebase policies or rules deployment.

## Firestore sync boundary and conflict policy

`FirestoreCloudProgressRepository` uses explicit document transactions:

- `users/{uid}/metadata/main`: schema version, revision, server timestamp, active profile ID and profile IDs.
- `users/{uid}/children/{profileId}`: five-field portable profile metadata and a validated backup envelope.

Each child is bounded to **450 KiB**, with maximum five unique, well-formed profile IDs. Snapshot validation reuses `BackupService.decodeAndValidate`, rejects unknown fields, requires valid IDs/dates/avatars and validates backup/profile consistency. PIN/recovery data, auth tokens, custom photos, parent enforcement controls and arbitrary preferences are not in the portable allowlist. **SOURCE:** `lib/models/cloud_account_snapshot.dart:22–96`, `lib/services/cloud_local_store.dart:147–288`.

Fetch reads metadata and its named children in a server transaction. Save validates again, verifies current Firebase UID/session guard, compares expected revision, writes new children/metadata and deletes removed **current-UID** child documents atomically. Transaction timeout is 15 seconds, maximum two attempts. Client session guards stop stale work from being applied locally; an already dispatched server commit cannot be recalled, so cloud rules remain the ownership boundary. **SOURCE:** `lib/services/cloud_progress_repository.dart:34–137`.

`CloudSyncService` listens to tracked local mutations with a **two-second trailing debounce**, uses **30-second retry** and resume-triggered sync, and tracks dirty state independently of cloud availability. Guest work makes no cloud requests. Current login first activates a separate UID workspace; it does **not** automatically migrate guest children into a newly created account. Same-UID dirty data against a changed remote revision requires a conflict decision. Choosing account progress re-fetches and validates, writes a recovery checkpoint, applies locally and refreshes services; choosing device progress pauses sync rather than overwriting the cloud. Automatic field merges/addition of totals are not implemented. **SOURCE:** `lib/services/cloud_sync_service.dart:36–68,175–431`.

Settings `AccountSection` intentionally omits Sync now/status/retry widgets although the automatic coordinator still operates. Conflict presentation remains installed at the root. This corrects obsolete flows in `docs/cloud_sync.md`; `docs/regression_restoration_report.md` records the UI removal. No normal UI for restoring the retained internal cloud checkpoint was found.

Committed `firestore.rules:5–6` restricts the entire `users/{uid}` subtree to matching authenticated UID; other paths have no allow rule. This provides source-level ownership isolation but does not enforce narrow document paths/schema/size/revision constraints server-side (`SEC-008`). Whether these rules are deployed, and provider abuse controls/App Check/console permissions, is unverified (`SEC-009`). There is no rules emulator test harness. Do not describe client validation as a server security rule.

## Manual backup and restore

```mermaid
flowchart TD
  A[Settings export] --> B[Capture active child portable progress preferences theme language]
  B --> C[Plaintext versioned JSON temporary file]
  C --> D[OS share sheet / recipient selected by user]
  E[Settings native JSON picker] --> F[5 MiB limit and UTF-8 decode]
  F --> G[Exact envelope whitelist ranges IDs dates and positions validation]
  G --> H[Explicit replacement confirmation]
  H --> I[TrackedPreferences batch: Progress Settings Theme Language]
  I --> J[Refresh notification schedules]
  I -->|exception| K[Attempt rollback using previous portable snapshot]
  I -->|signed in| L[Completed change becomes dirty for normal cloud sync]
```

**SOURCE:** `lib/screens/settings_screen.dart — _exportData/_importData` (approximately `433–580`), `lib/services/backup_service.dart:45–165,167–600`, `lib/services/{progress_service,settings_service}.dart — exportBackupData/restoreBackupData`.

Export contains the **active child only**, not the entire profile registry or every UID cache. It excludes parent credentials/security questions/control settings and custom photo bytes/paths. A successful import replaces portable active-child data; it is not a general account/credential/device recovery image. The explicit confirmation and extensive input validation are present. No parent gate protects this destructive Settings import (`SEC-003`); plaintext portability is a privacy recommendation (`SEC-012`). Batch publication and attempted rollback do not make the multi-key operation crash-atomic. OS backup is a separate mechanism and is not controlled by this JSON allowlist (`SEC-005`).

## Parent-protected operations

```mermaid
flowchart TD
  A[Parents entry from Home/Profile] --> B[ParentGateScreen reads device parent configuration]
  B -->|configured PIN lock| C[Verify four-digit PIN or recovery flow]
  B -->|not configured| D[Setup / supported unconfigured entry]
  C -->|accepted| E[Begin dashboard session]
  D --> E
  E --> F[FamilyDashboardScreen settings and reports]
  F --> G[ParentService / scoped preferences / OS share]
  F --> H[PIN and recovery operations in secure storage]
  I[App inactive or paused] --> J[ParentService clears dashboard-session flag]
  J -. existing route does not reactively re-gate .-> F
```

**SOURCE:** `lib/screens/parent_gate_screen.dart`, `lib/screens/family_dashboard_screen.dart`, `lib/services/parent_service.dart — verifyPin/configurePin/verifyRecoveryAnswerWithLimit/didChangeAppLifecycleState`. Firebase account identity, local sibling profiles and the device PIN are different controls. There is no app-defined remote parent/child RBAC claim or administrator role.

Parent secrets use secure storage with migration away from legacy plaintext PIN; ordinary control values use preferences. Recovery has a bounded attempt/temporary lock policy, but PIN attempts lack a corresponding limit (`SEC-002`). Dashboard lifecycle invalidation does not itself hide/recheck the existing route (`SEC-001`); secure-store read failure can be interpreted as missing configuration and needs runtime verification (`SEC-004`). The Family Dashboard's daily target and weekly selector are reading/goal controls, not established hard screen-time enforcement. Quiet Hours is implemented, but the active state is cached until refreshed rather than proven to change exactly at a foreground time boundary (`SEC-011`). These limitations must accompany descriptions of parental protection.

## External services and platform data flows

| Service/surface | Initiating owner, data and authentication | Error/visibility boundary |
| --- | --- | --- |
| Firebase Authentication / Google | `FirebaseAuthBackend`: parent email/password/name or transient Google ID token; Firebase user session. Reset sends email; password change reauthenticates. | SDK plus translated `AuthService` errors; external provider/certificate policy unknown. |
| Firestore | Sync repository: UID path, portable child names/avatar metadata/progress/preferences; Firebase SDK authenticated transactions. | CAS/conflict/epoch guards, validated read projection, local-first retry; deployed rules unknown. |
| Provider account photo | `_AccountAvatar` in `lib/widgets/auth/account_section.dart:216–244` downloads `ParentAccount.photoUrl` through `Image.network`. | Loading/error avatar fallback; no app custom photo server. |
| Google Fonts | `lib/theme/app_theme.dart — AppFonts` requests font families through package loader. The app bundles no text-font assets and does not set `allowRuntimeFetching=false`. | Installed package tries bundled asset/cache then HTTPS font fetch, validates length/checksum; offline cold-start availability remains unverified. No child text is passed by app to a custom font API. |
| Device/browser TTS | `ReaderController` and Settings preview send localized prose/preview text and voice/rate/pitch to `flutter_tts`, configured by `NarrationConfiguration`. | Current-request guards and warnings; local voices preferred, network-dependent engine voices remain eligible. Do not promise all speech stays offline. |
| Gallery | `AvatarPhotoService.pickFromGallery` asks `image_picker`, requests maximum 512 dimensions/quality 80, persists selected bytes under app documents/avatars. | Cancellation/permission/unreadable results; no cloud upload. Some error logs need sensitive-path minimization (`SEC-010`). |
| Backup/file picker | Settings receives native JSON bytes, then validates/replaces active portable state; export goes through share sheet. | Size/type/schema checks and confirmation; recipient/provider and OS file handling outside app trust boundary. |
| Notifications | `LocalNotificationService` uses OS local schedules, timezone, notification consent and per-profile preferences. | No FCM/push server in application. Permission and exact-alarm capability handling does not prove device delivery. |
| Sharing | `ShareService` rasterizes a real `ShareCard` to PNG bytes and invokes `SharePlus`; dashboard shares text, Settings shares backup, About shares installed APK or fallback text. | User chooses recipient. Achievement cards intentionally include active child display name/score; sharing is an external disclosure boundary, not cloud synchronization. |
| External links/mail | About helper functions use fixed contributor HTTPS URLs, mailto feedback and `url_launcher`. | OS/browser resolves handlers; failure UI exists. No incoming app deep-link route was found in the manifest/root navigation. |

The Google Fonts default runtime-fetch and checksum behavior was also checked in the installed **6.3.3** dependency's library sources (`google_fonts_all_parts.g.dart:44`, `google_fonts_base.dart:146–175,255–285`, `google_fonts_descriptor.dart:35`), without issuing requests. These filenames refer to the installed package, not a Balnadu `lib/src/` directory. SDK internal endpoints are dependency-managed rather than invented application endpoints. Browser TLS/CSP/CORS and deployed hosting configuration need external verification.

## Native Android and platform support

`MainActivity.configureFlutterEngine` exposes **`balnadu/installed_apk` → `prepareShare`** on a background task queue. It rejects all arguments and uses `ApplicationInfo.sourceDir/splitSourceDirs` rather than caller paths. `InstalledApk.prepare` refuses split installs, validates the installed source, replaces only `cache/share/Balnadu.apk`, and removes a partial copy on failure. About receives its status/path and invokes the share plugin; the channel does not install APKs or accept arbitrary filesystem targets. **SOURCE:** `android/app/src/main/kotlin/com/balnadu/app/{MainActivity,InstalledApk}.kt`, `lib/screens/about_page.dart — _shareBalnadu`.

The app manifest declares notification, boot-completed and exact-alarm permissions; main launcher activity is exported as required for launch, while notification receivers are not exported. TTS service and process-text visibility queries are present. Plugin-merged manifest permissions/providers must be assessed from built output as well as this source manifest. `BalnaduHapticService` delegates optional Android semantic feedback through Flutter drivers and device preference; the reader wheel retains its own independent direct selection feedback. No new native haptic channel is implied. **SOURCE:** `android/app/src/main/AndroidManifest.xml:2–7,13–55,63–74`, `lib/services/{local_notification_service,balnadu_haptic_service}.dart`, `lib/widgets/reader_page_wheel.dart`.

Firebase generated options cover Web, Android, iOS, macOS and Windows; Linux explicitly throws unsupported in `lib/firebase_options.dart:18–40`. Native plugin support also varies. Builds/runner folders are not evidence of full iOS/macOS/Linux/Windows acceptance. Web has guest reading/auth/cloud code, but native JSON import and installed APK sharing have platform-specific paths, browser sharing/download behavior differs, and secure storage requires suitable browser context.

## Build and deployment architecture

**BUILD CONFIGURATION:** `pubspec.yaml` identifies Dart package `jain_stories_app`, version **1.0.0+1**, while Android `namespace`/`applicationId` is **`com.balnadu.app`** (`android/app/build.gradle.kts:10–29`). `appVersion` is also declared as `1.0.0` in `lib/app_info.dart`; it is not dynamically read from an installed package, so future build-name overrides need metadata consistency review.

Android uses AGP **9.0.1**, declared Kotlin plugin **2.3.20**, Google Services plugin **4.3.15**, Java/JVM 17 and core-library desugaring; compileSdk is **36**, while min/target/version values delegate to Flutter. The inspected/prior-audited universal APK resolves minSdk **24** and targetSdk **36**; delegated future SDK values require revalidation. Maven repositories are Google/Maven Central. Release currently selects the **debug signing configuration** (`android/app/build.gradle.kts:33–38`), independently of release/AOT/debuggable status. Production signing/update identity remains a gate (`SEC-006`), and local OAuth certificate alignment is unverified against server registration (`SEC-007`).

`web/index.html` uses Flutter's base-href placeholder and async bootstrap; it declares no custom application server or response headers. `firebase.json` references Firestore rules and Flutter platform registrations, not a Firebase Hosting target. The checked-in `client/` is static compiled output; no repository-defined Render/Catalyst service or CI deployment workflow was found. Actual hosting provider, TLS/headers/origin settings, deployed artifact freshness and console state remain unknown. Do not infer deployment from a successful local web build.

**PRIOR VALIDATION, 27 October 2026:** `.codex-review/android_release_readiness/VALIDATION_SUMMARY.json` and logs record analyzer success, **1,498 tests passed / 333 skipped / 0 failed**, standard release web/universal APK builds and separate ARM64 size analysis success. The universal APK measured **312,484,627 bytes (298.009 MiB)**; most bytes are packaged illustration assets and multi-ABI native libraries. Four installed-APK helper tests passed through an isolated host Kotlin/JUnit harness; the requested Gradle unit-test task was absent and remains an integration gap. No Android device was connected. These existing results were read, not rerun for this documentation task; they do not certify physical gestures, TTS, TalkBack, performance, Firebase rules or cross-device sync.

## Architectural limitations and follow-ups

- Local-first preferences and full portable snapshots are deliberately simple; they are not an encrypted local database, per-field CRDT merge, crash-atomic storage transaction or complete backup image.
- Sibling profiles are convenience identities inside a guest/parent workspace, not isolated user sessions. Local filesystem/preferences access requires the OS/app-sandbox threat model; namespace prefixes alone do not provide encryption.
- Client allowlists/session guards are extensive, but server-side schema restrictions/rules testing and external-console state remain separate work.
- Parent controls have the specific lifecycle/PIN/import/quiet-hour gaps in `SEC-001`–`004` and `SEC-011`; do not characterize a protected-looking screen as universal authorization.
- Account deletion/retention/export policy, email-verification/MFA policy and provider abuse prevention are follow-ups requiring product/security decisions; no automatic changes are authorized by this knowledge-base task.
- Offline bundled reading is established by content paths, while cold fonts, speech engines, authentication and cloud transactions have additional device/network dependencies.
- Hardware, hosting, signing/provider alignment and OS backup/recovery remain unverified release boundaries. See [Phases.md](Phases.md) and [security/security-checklist.md](security/security-checklist.md) for explicit next work.


## Android performance and stability pass — 28 October 2026

Prose preloading resolves the destination then radius-two neighbours on every window change. Flutter ImageCache deduplicates pending/retained requests and permits rewarming after eviction; the old permanent page-number set is removed. Decode dimensions, cache limits, reader engines, artwork and progress semantics are unchanged. Comic already uses this approach. Host evidence and hardware limits: `.codex-review/android_performance_stability/package/VALIDATION_SUMMARY.json`.

## Authentication gateway presentation — 29 October 2026

`AuthScreen` retains the existing Welcome/Create/Login state machine and Firebase gate ownership. Its route owns a one-time introduction controller. `AuthGatewayScope` opts authentication entry and password reset into `auth_gateway.dart` presentation; shared Account/Change Password widgets outside that scope keep their prior styling. Google is the first action in the single form pane; email submission, autofill, duplicate guards, reset privacy copy, guest handling and UID workspace/profile services are unchanged. Authentication presentation/localization, its tests and the confirmed OAuth resource keep-list fix changed. Existing Google ID-token exchange (Android) and Firebase popup (Web) remain the SDK boundaries. The current local Firebase file contains the current signer SHA-1; deployed-provider and physical login acceptance remain separate external gates.

The final APK audit additionally confirmed a release-only Google OAuth resource-shrinking defect: the app's `android/app/src/main/res/raw/keep.xml` overrides the plugin keep file and omitted `default_web_client_id`. Generated XML contained the value but the pre-fix release resource table did not. The app keep list now retains it alongside the existing launcher/notification resources. A focused regression fails before the keep-list change; final resource-table verification is recorded in the review package. Dart SDK flow, keys, Firebase configuration and user data were not changed. This is a confirmed local packaging fix, separate from physical sign-in and external provider acceptance.


## Auth entry ownership and setup — 29 October 2026

Settings opts its pushed AuthScreen into returnToPrevious. A successful guest choice dismisses that extra route; successful account entry removes that owned route explicitly, so it cannot accidentally pop a concurrently presented dialog. Gate-owned entry continues to let AuthGate replace the signed-out navigator. Internal Welcome/Create/Login and reset routes remain unchanged.

AuthService.setupPending is a transient UI request after successful explicit Google/email login or creation, not persisted state or a migration. It is cleared by guest/sign-out/confirmed invalid-session handling. AccountSetupPresenter lives within the authorized AuthGate child; it consumes the request only after account/workspace readiness, initial sync and any conflict choice. It never mutates cloud/profile records. LanguageService and LocalNotificationService remain preference/permission owners. Notifications require an explicit tap and do not automatically enable schedules. About and ParentGate are pushed over the setup dialog, preserving Back. Working native/Web Google authentication, client IDs, Firebase files, Gradle and signing configuration are untouched by this follow-up.

## Auth/setup refinement — 29 October 2026

Account page failures are presented by a widget-owned, disposed error listener and a centered native dialog; Firebase/Google service contracts and route ownership remain intact. Reset errors remain owned by the reset dialog. The optional setup reminder toggle now writes the existing profile-scoped daily reminder preference and uses LocalNotificationService scheduling/cancellation at the saved time (default 19:00). It checks existing permission before requesting, does not prompt on opening, avoids repeat denied prompts within the same sheet, and never requests exact-alarm access. Target profile/account are rechecked after permission; schedule mutations use LocalMutationLock. Failed scheduling leaves a previously off reminder off. No migration, new cloud records or credential changes.
