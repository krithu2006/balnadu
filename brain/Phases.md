# Balnadu implementation phases and release roadmap

## Phase 1 parent-security remediation — 28 October 2026

NEXT-01 now has implemented SEC-001–004 corrections and 42 passing focused security tests, plus one separate committed-baseline SEC-004 reproduction. Full regression/build evidence is recorded in the review package. NEXT-05 physical acceptance remains pending: no Android device was attached. Other proposed phases remain unapproved.

See [the current SEC-001–004 status](security/threat-model.md#phase-1-parent-security-remediation--28-october-2026) and `.codex-review/parent_security/package/VALIDATION_SUMMARY.json` for final evidence and residual limits. Original documentation-only evidence below is retained as history, superseded for these four IDs. No installation, data clear, signing/Firebase-rule change or release was performed.


Last verified: **2026-10-28** (Asia/Calcutta). Source baseline: Git `8bd154b` plus pre-existing working-tree changes. Historical commit dates below are repository metadata, not deployment dates. Current code/tests are the implementation authority; reports supply explicitly labeled historical validation. No production milestone, owner decision or physical acceptance is invented here.

See [Prd.md](Prd.md) for capability scope, [Architecture.md](Architecture.md) for owners/data flows, [Memory.md](Memory.md) for handoff, and [security/security-checklist.md](security/security-checklist.md) for the shared SEC-001–013 remediation ledger. Future phases below are **recommendations**, not authorized changes or completed work.

## Current status

The application has implemented local multilingual educational experiences, eight registered stories, prose/comic readers, four story quiz paths, glossary/progress, local child profiles/avatars, parent/dashboard settings, Firebase account auth and automatic account sync, and the recent glass/motion/haptic components. Implementation does not mean every asset is final, every platform is supported, deployed services match local rules, or production release is approved.

Recorded October 27 software validation supports **controlled physical testing**, not production distribution. Current principal release gates are parent-authorization gaps, signing/update identity, backup/key recovery policy, live OAuth/rule configuration and real-device acceptance. Weekly usage enforcement remains explicitly partial; daily reading minutes is a goal. Profile identities provide data namespacing, not child authentication/RBAC.

## Recorded implementation history

Each phase groups current verified implementation; commits prove recorded development activity rather than successful production deployment.

### HIST-01 — Core educational application and localization

- **Objective:** provide Jain story reading and localized learning content.
- **Status:** implemented foundation, expanded beyond original prototype; content/asset completeness varies by story.
- **Prerequisites:** Flutter/Dart application and bundled content/asset configuration.
- **Work present:** eight `allStories` entries; English/Hindi/Kannada UI/content tables; story detail; local Search/All Stories; glossary; available quizzes and reading progress.
- **Acceptance criteria:** stable story IDs and translations; correct story routes; no invented quiz for empty-quiz IDs; assets load or show intentional fallback; search matches documented local fields.
- **Verification evidence:** `lib/data/sample_stories.dart`, `lib/data/sample_quiz.dart`, translation/data modules, `lib/services/glossary_service.dart`, `lib/screens/search_tab.dart`, story integration/asset tests. Git records prototype `c50b8a7` (2026-08-01), localization/resume `e11d1e2` (2026-08-04), asset reorganization `ef19d65` (2026-10-07), Chanakya integration `2ef9e80` (2026-10-15).
- **Risks:** stale README and old comments misstate current story/quiz counts; missing/placeholder art can be mistaken for final content.
- **Blockers:** exhaustive content/translation/art acceptance is not established by registration or a single build. No product-research or learning-outcome validation is recorded.

### HIST-02 — Readers, page mechanics and comic assistance

- **Objective:** support illustrated prose/comic reading with resumable navigation and usable comic text/artwork.
- **Status:** implemented; physical performance/gesture certification pending.
- **Prerequisites:** story/comic data, image assets, `ProgressService`, settings.
- **Work present:** Page Flip/Page Curl and layered Vertical Flow; compact page wheel; narration; comic text magnifier and zoom/pan; per-reader resume; authored captions/dialogue.
- **Acceptance criteria:** each style preserves content/order/position, page-wheel intent and independent haptics, magnifier artwork bounds and gesture ownership; narration failures do not block reading.
- **Verification evidence:** `lib/screens/story_reader_screen.dart`, `lib/screens/comic_reader_screen.dart`, `lib/widgets/page_flip_view.dart`, `lib/widgets/vertical_flow_view.dart`, `lib/widgets/manuscript_page_view.dart`, `lib/widgets/reader_page_wheel.dart`, `lib/widgets/comic_text_magnifier.dart` and associated tests. Git: comics `6fe82d6` (2026-08-06), dual-mode magnifier `52f7bee` (2026-10-17), layered Vertical Flow `1934e9d` (2026-10-19), reader/artwork polish `a573578` (2026-10-22).
- **Risks:** GPU/blur/shader/image-memory cost; locale-specific narration; some asset gaps; old chapter assumptions in comments.
- **Blockers:** phone/tablet gesture, Back/resume, TTS availability, memory plateau, lower-end frame timing and 16 KiB runtime acceptance remain unverified.

### HIST-03 — Local learning journey and parent facilities

- **Objective:** retain child learning state and provide a shared-device family experience.
- **Status:** local profile/progress/avatar/dashboard implementation present; some enforcement/recovery requirements incomplete.
- **Prerequisites:** SharedPreferences, secure-storage plugin, local content IDs and app services.
- **Work present:** profile-scoped learning/preferences, five-profile registry, switching gestures, fifteen avatar families/three progress stages, local custom photos, badges/history/Words Learned, parent PIN/recovery, daily reading goal, weekly setting, Quiet Hours, local notifications, active-child JSON backup.
- **Acceptance criteria:** sibling data stays scoped; restart retains expected state; migrations preserve valid legacy data; milestone selection enforced by service; parent actions require intended authority; backup rejects invalid input and documents exclusions.
- **Verification evidence:** `lib/services/profile_service.dart`, `lib/services/progress_service.dart`, `lib/services/parent_service.dart`, `lib/services/backup_service.dart`, `lib/services/local_notification_service.dart`, `lib/services/avatar_photo_service.dart`; `lib/screens/profile_tab.dart`, `lib/screens/parent_gate_screen.dart`, `lib/screens/family_dashboard_screen.dart`; `test/parent_service_test.dart`, `test/parent_pin_flow_test.dart`, `test/backup_service_test.dart`, `test/evolving_avatar_test.dart`, `test/notification_preferences_test.dart`. Git: profile switcher/dashboard `871c010` (2026-08-18), Profile work `8bd154b` (2026-10-26), plus current uncommitted refinements.
- **Risks:** SEC-001–005, SEC-010–012; SharedPreferences multi-key operations are not crash-atomic; active-child backup is not family/credential/photo recovery.
- **Blockers:** dashboard resume enforcement/PIN retry/import authorization; secure-store failure and OS restore validation; Quiet Hours foreground boundary handling; weekly enforcement is explicitly unfinished rather than a completed parental limit.

### HIST-04 — Account authentication and portable cloud progress

- **Objective:** allow optional parent accounts and account-isolated portable progress while retaining local reading.
- **Status:** client implementation present; production service acceptance unverified.
- **Prerequisites:** Firebase client configuration, enabled Auth providers, Firestore database/rules, local workspace store.
- **Work present:** Google and email/password auth; password reset/change; AuthGate and Navigator isolation; separate guest/UID workspaces; automatic coalesced snapshots, validation, revision conflicts, retry and cancellation/session guards; checked-in UID ownership rules.
- **Acceptance criteria:** guest does not request cloud; account A cannot access B; account changes do not transfer former data; invalid/changed snapshots do not silently overwrite; offline writes remain local and retry safely.
- **Verification evidence:** `lib/services/auth_service.dart`, `lib/services/auth_validation.dart`, `lib/services/cloud_sync_service.dart`, `lib/services/cloud_local_store.dart`, `lib/services/cloud_progress_repository.dart`, `lib/services/auth_session_cloud_repository.dart`, `lib/auth/auth_gate.dart`, `firestore.rules`, `test/auth/`, `test/cloud/`. Git: email auth `267ab3f`, workspace isolation `3fb398e` and account polish `1c9b3c2` (all 2026-10-03).
- **Risks:** local ownership wildcard lacks server-side schema limits (SEC-008); deployed rule/provider/abuse state unknown (SEC-009); OAuth signing alignment unknown (SEC-007). Existing cloud documentation has obsolete migration/manual-sync descriptions.
- **Blockers:** rules emulator/authorized deployed-rule verification and real account/multi-device testing. Offline fake tests do not prove Firebase production enforcement. No separate app server/admin service is identified.

### HIST-05 — Glass design, spring motion and haptic refinements

- **Objective:** make current navigation and controls coherent while preserving content, readers and saved state.
- **Status:** implementation present in source; software visual evidence recorded; physical feel/accessibility not certified.
- **Prerequisites:** shared theme/material components, existing interaction owners, scoped user preferences.
- **Work present:** palettes and real/decorative glass materials; floating navigation/headers; reusable `SpringPressFeedback`; reversible utility-menu morph; centered Profile dialogs; settings capsules/switches; H1 foundation, H2A/H2B accepted-action hooks and H3 semantic events; subsequent Settings/title/Profile/Search/caption corrections.
- **Acceptance criteria:** resting design and protected gestures preserved; menu closes into original trigger through same geometry; optional haptics obey opt-in/intent/cancellation; reduced motion remains useful; translations and large text fit.
- **Verification evidence:** shared widget/services and tests mapped in [Design.md](Design.md); Git `07d91fb` (2026-10-24) and `0ab2b36` (2026-10-26); existing `docs/H1_IMPLEMENTATION_REPORT.md`, `docs/H2A_IMPLEMENTATION_REPORT.md`, `docs/H2B_IMPLEMENTATION_REPORT.md`, `docs/FINAL_UI_H3_IMPLEMENTATION_REPORT.md`, `docs/HOME_MENU_TRUE_MORPH_REPORT.md`; `.codex-review/final_app_visual_consistency/IMPLEMENTATION_REPORT.md` describes later task-only refinements and measured host captures.
- **Risks:** material contrast depends on backdrop; blur/image/layout cost differs by hardware; some accessibility/reduced-motion paths remain follow-ups. Earlier proposal docs must not override actual H1–H3 implementation.
- **Blockers:** physical TalkBack/focus/contrast/gesture/haptic/frame-time acceptance. Captured Flutter frames are not Android hardware measurements.

### HIST-06 — Android release-readiness audit and knowledge base

- **Objective:** establish evidence for release decisions without silently changing signing, data policy, assets or code.
- **Status:** October 27 audit completed; October 28 documentation-only source/security investigation completed. Release gates remain open.
- **Prerequisites:** current working tree, prior artifacts/logs, readable build and platform configuration.
- **Work present:** APK payload/signing/backup/configuration audit, regression coverage and native test-gap review; ten `brain/` knowledge/security documents from current source.
- **Acceptance criteria:** preserve existing work; distinguish source findings from historical/runtime claims; no exposed secret values; only the requested ten Markdown documentation files change in this task.
- **Verification evidence:** `.codex-review/android_release_readiness/RELEASE_READINESS_REPORT.md`, `.codex-review/android_release_readiness/VALIDATION_SUMMARY.json`, `.codex-review/android_release_readiness/SKIPPED_TESTS_AUDIT.md`, `.codex-review/android_release_readiness/ANDROID_SIGNING_AUDIT.md`, native test records; current `brain/` source references and integrity review.
- **Risks:** treating successful software builds as production certification or treating the earlier report as current source truth.
- **Blockers:** remaining production/device gates below. No fresh tests/builds, production requests, fixes, key changes, deployment, commit or push are part of the knowledge-base task.

## Recorded software validation baseline

| Check | Latest recorded result | Meaning and limit |
| --- | --- | --- |
| Flutter analyzer | Zero issues, October 27 audit. | Historical software check for recorded code state; not rerun for documentation. |
| Full Flutter suite | **1,498 passed, 333 skipped, zero failed.** | Skips are recorded separately, primarily opt-in visual review cases; they are not passes or fresh screenshot acceptance. |
| Release Web / universal APK | Both succeeded. | Buildability, not hosted browser/provider/physical Android acceptance. |
| Android size investigation | Universal **298.009 MiB**; separate ARM64-targeted analysis **256.896 MiB**. | Prior measurements; ARM64 analysis is not a certified distribution artifact. Local assets and native ABI payload dominate. |
| Native Gradle unit task | Missing task; executed no native tests. | QA wiring gap, not a Dart test failure. |
| Isolated native JVM helper | Four existing tests passed. | Tests copy/refusal logic outside Android/Gradle; not native instrumentation, OS permission or hardware certification. |
| Git whitespace | Passed in prior audit. | Whitespace only; does not prove no functional regression. |
| Physical Android, live Firebase, cross-device auth/sync | Not established. | Required acceptance/console checks; do not replace them with host fakes or artifacts. |

Primary historical evidence: `.codex-review/android_release_readiness/VALIDATION_SUMMARY.json`, `.codex-review/android_release_readiness/VALIDATION_COMMAND_RESULTS.json`, `.codex-review/android_release_readiness/REGRESSION_TEST_REPORT.md`, `.codex-review/android_release_readiness/SKIPPED_TESTS_AUDIT.md`, `.codex-review/android_release_readiness/NATIVE_TEST_RESULT.json`. This documentation task performs read-only source analysis and document checks, not a fresh execution of those commands.

## Current release gates

| Gate | Current evidence | Required decision or verification | Class |
| --- | --- | --- | --- |
| Parent authorization parity | Dashboard resume does not consume invalidated-session state; PIN retries unthrottled; restore lacks reset's PIN gate. | Remediate SEC-001–003 with focused regression tests before claiming protected parent controls. | Source-confirmed security gates. |
| Secure-store error handling | Read exceptions become unconfigured in-memory PIN state. | Fail-closed/recovery design and fault/restore test (SEC-004); do not overwrite parent credentials automatically. | Potential risk requiring runtime verification. |
| Data/OS backup policy | Manual whitelist excludes parent secrets/registry/photos; no explicit Android backup rules. | Decide/test key-aware OS backup, complete-family recovery and compatible migrations (SEC-005, SEC-012). | Security/recovery requirement. |
| Signing and update identity | Release build uses debug signing; version `1.0.0+1` remains. | Owner-controlled production identity, secure key custody, increasing version policy and non-destructive existing-installation update plan (SEC-006). | Production release weakness, not remote exploit. |
| OAuth signing alignment | Local registered certificate evidence differs from actual review signer in prior audit. | Verify intended artifact certificate against Firebase/Google registration and exercise sign-in (SEC-007). | External-console/runtime unknown; not proof Google sign-in is broken. |
| Cloud rules/abuse policy | Client validation and UID rules exist; wildcard grants owner descendants without schema constraints. | Add/test appropriate server validation; verify deployed rules/provider/abuse settings (SEC-008–009). | Local weakness plus external unknown. |
| Quiet Hours | Cached state only refreshed startup/config/resume. | Foreground boundary/time-change acceptance and correction (SEC-011). | Guardian-control reliability weakness. |
| Device/accessibility/performance | No connected-device acceptance established by previous audit. | Phone/tablet, OS versions, Back/resume, permissions, TTS, notifications, sharing, TalkBack, high text scale and frame/memory checks. | Acceptance gap. |
| Native/security test wiring | Gradle task absent; Firestore emulator and key security lifecycle cases absent. | Standard executable regression gates and policy tests (SEC-013). | QA recommendation. |
| Distribution size | Local asset-heavy universal APK; single-file sharing rejects split installations. | Choose distribution/ABI strategy and validate receiver compatibility before optimizing assets or changing delivery. | Release/usability concern, not vulnerability. |

## Future recommended phases

### NEXT-01 — Parent-control authorization remediation

- **Objective:** make sensitive local parent operations consistently enforce current authorization.
- **Status:** **proposed; not implemented by this documentation task**.
- **Prerequisites:** owner-approved parent-session and retry policy; SEC-001–004 evidence review; preserve current PIN/recovery data and user work.
- **Work items:** enforce invalidated session before mounted dashboard controls execute; add central PIN retry/cooldown behavior with appropriate persistence; gate destructive import consistently with reset; distinguish secure-store failure from no PIN; separately decide export authorization/privacy.
- **Acceptance criteria:** background/resume requires intended fresh authorization; repeated failures cannot bypass via screen/process restart; child cannot replace progress through restore while parent gate is enabled; secret-store errors do not configure over unknown existing credentials; correct recovery still works without implicit data deletion.
- **Verification evidence to collect:** focused parent/dashboard/import widget and service tests; storage-fault tests; Android pause/resume/rotation/file-picker round-trips. Use synthetic data only.
- **Risks:** lockout of legitimate guardians, lifecycle races, unsupported-platform keyrings, changed recovery semantics.
- **Blockers:** parent-security policy and separate implementation authorization; current source gaps SEC-001–004.

### NEXT-02 — Backup, recovery and data-retention policy

- **Objective:** make recovery promises match recoverable data and platform key behavior.
- **Status:** **proposed**.
- **Prerequisites:** data inventory in Architecture/threat model; backup privacy and OS-backup decisions; stable profile/content IDs.
- **Work items:** define active-child export versus complete-family/device recovery; specify parent credential recovery and photo retention; review explicit Android OS-backup/transfer rules; design non-destructive recovery and interrupted-restore handling; explain plaintext sharing or consider optional protected export.
- **Acceptance criteria:** documented field-by-field coverage; backup/restore preserves intended child/profile boundaries and parent secrets; no decryption/key mismatch silently opens parent setup; interrupted writes recover safely; restored content positions migrate deliberately; no unconsented transfer to a different account.
- **Verification evidence to collect:** controlled backup/device-transfer tests with test identities/photos, storage-write failure/process-death tests, schema compatibility fixtures and exclusions assertions.
- **Risks:** key loss, stale absolute photo paths, partial multi-key state, accidental overwrite of sibling/account workspace, mistaken promise that manual JSON restores everything.
- **Blockers:** owner retention/privacy decisions; physical Android devices; SEC-005 and SEC-012 follow-up. Do not change schema or clear data automatically.

### NEXT-03 — Production identity, OAuth and update planning

- **Objective:** establish an owned release identity and compatible update/distribution path.
- **Status:** **proposed; debug-signed review artifacts remain review artifacts**.
- **Prerequisites:** owner signing/distribution decision; safe custody/recovery process; inventory of existing installed app certificate/version without exposing private key values.
- **Work items:** choose production signing/App Signing approach, version-code progression and authorized release configuration; register correct public certificate fingerprints with providers; verify Google/email account behavior; plan same-key compatible updates and recovery if identity must change.
- **Acceptance criteria:** intended release signer verified; no private credentials tracked/logged; known existing installation upgrades without uninstall/data loss where compatible; any incompatibility has explicit owner-approved migration; intended artifact passes Google sign-in and account workspace checks.
- **Verification evidence to collect:** certificate metadata without key/password values, installed/update tests, provider-console verification and release checklist sign-off.
- **Risks:** unrecoverable signing identity, forced uninstall/data loss, OAuth mismatch, distributing ABI-incompatible artifacts.
- **Blockers:** external-console access and owner decisions; SEC-006–007. Never generate/rotate keys or replace installations under this documentation task.

### NEXT-04 — Cloud security policy and executable regression gates

- **Objective:** validate account ownership, schema/size limits and lifecycle behavior at real trust boundaries.
- **Status:** **proposed**.
- **Prerequisites:** reviewed Firestore model/client allowlists, isolated emulator/test environment and explicit authorization for any eventual deployment.
- **Work items:** owner-UID and default-deny rule tests; appropriate server-side field/size/schema validation; verify deployed project rules separately; review provider abuse/App Check applicability; wire native helper unit tests through standard Gradle/CI; add parent/session/storage-fault security regression cases.
- **Acceptance criteria:** unauthenticated and cross-UID requests denied; same-UID malformed/oversized documents rejected according to approved policy; unrelated collections denied; stale revisions/session switches preserve isolation; test tasks discover and execute intended tests; local validation is not sole server defense.
- **Verification evidence to collect:** emulator rules test results, isolated auth/cloud regression outputs, Gradle-discovered helper results, authorized deployed-policy comparison. No live user records needed.
- **Risks:** overrestricting valid backup versions, accidental production requests, assuming fake repositories test real rules, scope creep into an invented server.
- **Blockers:** SEC-008–009 and SEC-013; testing infrastructure and operator approval for external checks/deployment.

### NEXT-05 — Device, accessibility and guardian-schedule acceptance

- **Objective:** establish behavior on representative phone/tablet hardware and supported Android versions.
- **Status:** **proposed; physical acceptance pending**.
- **Prerequisites:** safe test device/data and signing/update plan; focused critical fixes; defined device matrix including lower-end hardware and 16 KiB runtime where relevant.
- **Work items:** Home/menu/navigation interruption; Profile dialog focus and large text; reader wheel/magnifier/Page Curl/Vertical Flow; Back/pause/resume; Quiet Hours start/end while foreground and time changes; notification/photo permissions and denial; TTS interruptions; TalkBack/keyboard/focus/contrast; reduced motion and haptic opt-in combinations; installed-APK sharing receiver/low-storage tests.
- **Acceptance criteria:** protected gestures/navigation remain correct; parent/Quiet Hours controls follow documented policy; no clipped text/ghost overlay/blocked focus; important information remains available without motion/audio/haptics; permission denial is recoverable; sharing never offers an unsupported split or stale copy.
- **Verification evidence to collect:** device/OS/app/signature metadata, reproducible matrix, real screenshots/recordings, accessibility notes, actual notification/voice outcomes and issue reproduction steps. Do not store child data in reports.
- **Risks:** manufacturer differences, permission/state persistence, Android navigation interruptions, dynamic glass contrast, accessibility assumptions from host snapshots.
- **Blockers:** devices and authorized installation/update testing; SEC-011 and privacy logging SEC-010 follow-up; no current physical-pass claim.

### NEXT-06 — Performance, content completion and distribution sizing

- **Objective:** complete remaining content and measure efficient delivery without altering approved artwork or reader behavior without review.
- **Status:** **proposed**.
- **Prerequisites:** device measurements, asset/path inventory, content/translation approvals and chosen distribution channel.
- **Work items:** fill approved missing/placeholder art; verify every locale/story/quiz path; measure startup/frame/memory/image decoding; investigate redundant resources and conservative encoding/ABI options in isolation; evaluate APK-sharing cache peak and receiver architecture.
- **Acceptance criteria:** every intended asset exists or has explicitly approved fallback; text and stable IDs unchanged except reviewed content edits; measured savings and visual comparison demonstrate benefit; distribution artifact supports intended devices; readers, magnifier and offline assets pass focused regression.
- **Verification evidence to collect:** asset/content fixtures, visual pairs, before/after byte/size reports, device frame/memory traces and receiver compatibility results. Prior audit estimates are not promised savings.
- **Risks:** degraded illustration quality, broken path casing, missing ABI libraries, changed shader/magnifier behavior, unsafe removal of apparently unused assets.
- **Blockers:** approved art/content, real performance evidence and distribution decision. Large APK is a release concern, not a security vulnerability.

### NEXT-07 — Authorized production preparation and maintenance

- **Objective:** release an approved artifact with maintainable operational/documentation controls.
- **Status:** **future recommendation; no deployment authorized or completed here**.
- **Prerequisites:** prior gates closed or explicitly risk-accepted; intended signing, provider and rules configuration verified; data/privacy/recovery policy approved; physical acceptance complete.
- **Work items:** final artifact/version/manifest/permission review; secret-safe staged diff; deployment/rollback plan; hosting/browser-policy verification; publish only through authorized channel; establish dependency review, content regression, recovery drills and knowledge-base freshness ownership.
- **Acceptance criteria:** reproducible release evidence ties artifact to reviewed source/signing/version; no credentials or child data included in docs/build logs; monitoring/support/rollback responsibilities defined; outstanding risks explicitly recorded; owner authorizes distribution/deployment separately.
- **Verification evidence to collect:** release checklist, artifact digests/public certificate metadata, current test/device evidence, deployed rule/hosting confirmation and approval record.
- **Risks:** treating compilation as rollout approval, stale docs or provider configuration, unsigned/unowned updates, irreversible data migrations.
- **Blockers:** all applicable security/recovery/identity/acceptance gates and explicit publication authorization.

## Phase tracking rules

Keep phase status, source existence and validation status separate. A code path may be implemented while device/deployment acceptance is pending. A historical report may support a baseline but does not replace new checks after source changes. Record only evidence-backed completion; do not invent dates, production users, issue resolutions or deployments. Preserve existing uncommitted work and update these roadmap entries when authorized implementation and verification actually occur.

## Phase 1 final validation results

Analyzer: 0 issues. Full suite: **1528 passed, 333 existing visual skips, 0 failures**. Focused security suite: **42 passed**, included in the full total; separate unchanged-HEAD SEC-004 reproduction: **1 passed**. Web and Android APK release builds passed; git diff --check passed. Physical Android remains **pending** (no attached device). Exact logs/source hashes are in `.codex-review/parent_security/package/VALIDATION_SUMMARY.json`. No commit, push, deployment, installation, user-data clear or signing/Firebase-rule change occurred.

## Android performance and stability pass — 28 October 2026

Optional asset-audio probing now follows the first frame; prose prewarming re-resolves evicted neighbours and prioritizes the destination. No UI, motion, artwork, security, dependency or signing changes. Controlled minimal-shell host timing with a simulated 150 ms plugin response: median 181.874 ms awaited versus 23.151 ms deferred; not full-app or physical Android startup. Same cache regression fails on original reader source and passes final source; pending hits add zero requests.

Fresh validation: analyzer clean; 1530 passed, 333 existing visual-export skips, zero failures; Web and universal Android release builds passed. Offline host: 12 reader combinations, service restart and profile isolation passed. Inventory: 225 referenced image paths, 14 existing missing Chilataputra illustrations (unchanged). Review fonts injected locally; production cold offline fonts remain unverified. No Android device attached; physical startup/frame timing/RSS/TTS/OS restart/share checks pending. Review: `.codex-review/share/Balnadu_Android_Performance_Stability_Review.zip`. No commit, push, deploy or install.

## Premium authentication redesign — 29 October 2026

Implemented the Living Storybook Welcome, cohesive Login/Create Account glass panel, first-entry-only motion and centered translucent reset flow. Preserved authentication service, account/profile data ownership, security controls, main-app UI, story assets, theme definitions and signing. Review/validation evidence: `.codex-review/premium_auth/package/`. Owner review and physical Android Google Sign-In, native keyboard/autofill, TalkBack and motion-performance acceptance remain pending. No deployment or installed-app replacement is included.

The final APK audit additionally confirmed a release-only Google OAuth resource-shrinking defect: the app's `android/app/src/main/res/raw/keep.xml` overrides the plugin keep file and omitted `default_web_client_id`. Generated XML contained the value but the pre-fix release resource table did not. The app keep list now retains it alongside the existing launcher/notification resources. A focused regression fails before the keep-list change; final resource-table verification is recorded in the review package. Dart SDK flow, keys, Firebase configuration and user data were not changed. This is a confirmed local packaging fix, separate from physical sign-in and external provider acceptance.
