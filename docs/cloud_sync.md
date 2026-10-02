# Parent account sync (cloud schema 1)

Balnadu keeps its existing SharedPreferences services as the immediate source of
screen state. CloudSyncService subscribes to successful, changed persistence
writes through TrackedPreferences; readers and quizzes never call Firestore.
AuthService exposes the Firebase UID without changing Google authentication,
Guest Mode, or AuthGate.

## Storage and ownership

- `users/{uid}/metadata/main`: schemaVersion (1), revision (integer), updatedAt
  (Firestore server timestamp), activeProfileId, profileIds.
- `users/{uid}/children/{profileId}`: portable profile metadata and a validated
  existing version-1 backup envelope for that child.
- Existing IDs remain `profile_1` / `profile_<microseconds>`; identical child
  names are permitted. Maximum five children. Each serialized child is bounded
  at 450 KiB before a request; binary data is forbidden. This avoids a growing
  single account document while keeping the current small data set practical.
- Fetch reads metadata and all named children in a server transaction. Save
  compares the expected revision, atomically replaces children/metadata and
  deletes only removed child documents under that UID. No collection-wide
  queries or screen-level account listeners exist. Revision comparison, rather
  than device clocks, decides whether a replacement is safe.
- Server transactions require connectivity. Native Firestore persistence is
  unchanged; web persistence is not enabled. SharedPreferences remains the
  offline source and pending state is durable independently of Firebase caches.

`firestore.rules` restricts every owned subtree to
`request.auth != null && request.auth.uid == uid`, recursively. All other paths
are denied by default. Client checks also verify the current Firebase UID before
and after asynchronous repository operations. Session epochs invalidate pending
work on signout/account changes; a canceled local restore rolls back before a
new account can restore. An already dispatched server commit cannot be recalled,
but ownership rules restrict it to its original UID.

## Portable whitelist

The backup validator remains the progression authority; there is no second
independent score, completion, or avatar-unlock model. Every child uses:

- Profile: id, name, avatarId, avatarMode, createdAt.
- Progress: childName, avatarId, avatarMode, lastCelebratedAvatarStage,
  quizResults (including story scores/stars/completedAt and existing quiz variant
  latest/best scores/answers), currentStreak, longestStreak, lastOpenedAt,
  earnedBadges, badgeEarnedAt, pinnedBadges, perfectScoreCount,
  languagesCompleted, comicLanguagesCompleted, comicsCompleted,
  comicPagesTurned, earlyBirdAchieved, nightOwlAchieved, totalReadingSeconds,
  todayReadingSeconds, dailyReadingDate, languageReadCounts, wordsLearned,
  readerPositions, comicPositions, readingSecondsByStory,
  storyReadingSecondsByStory, comicReadingSecondsByStory, openedDates,
  readingDates. Story completion and cumulative quiz points use the existing
  quiz result semantics; comics retain existing cumulative completion inputs.
  Avatar stage/unlocks continue to derive from existing progression inputs.
- Preferences: readerStyle, textSize, audioNarrationEnabled,
  autoplayNarration, narrationVoiceGender, narrationSpeechRate, narrationPitch,
  lineSpacing, dyslexiaFriendlyFont, dailyReminderEnabled, dailyReminderHour,
  dailyReminderMinute, streakRiskWarningEnabled, badgeNotificationsEnabled,
  newStoryNotificationsEnabled. Reminder consent/actual scheduling remain
  device-specific; restored preferences refresh the existing schedule service.
- Theme: mode, colorTheme. Language: existing en/hi/kn code. Active child ID.

Never serialized: PIN, recovery answers, secure-storage contents, passwords,
Google/Firebase/OAuth tokens, parent-control enforcement settings, custom photo
paths or image bytes, share/APK caches, notification scheduling IDs, recent
profile switch history, pending avatar celebrations, logs/debug data, arbitrary
SharedPreferences values or internal ownership/dirty/recovery metadata.
No Firebase Storage or child Firebase Auth account is added.

A local photo path is retained only when restoring the same owning UID on this
device. Fresh devices and different parents fall back to the built-in family.
The filesystem photo is never uploaded or deleted by sync.

## Migration and conflict policy

- Guest: no Firestore reads/writes; local behavior works offline as before.
- Unowned guest data + empty cloud: upload all local children, then persist owner
  UID and base revision. Local state is retained.
- Empty local state + existing cloud: validate every child first, checkpoint the
  affected local keys, restore and refresh Profile/Progress/Settings/Theme/
  Language and notification schedules.
- Meaningful unowned device state + existing cloud: show **Progress found** with
  **Use account progress** (re-fetch and restore) and **Keep this device progress**
  (explicit revision-checked replacement). No automatic merge or total addition.
- Locally owned data + a different signed-in UID: always require a choice, even
  if the new account is empty. **Keep this device progress** keeps it local and
  pauses sync; it never transfers the former parent's data into the new UID.
  **Use account progress** restores that UID, or starts a fresh child for an empty
  account. The former state is retained in a device-only checkpoint. This is a
  deliberate exception to the ordinary unowned guest migration choice.
- Same UID + clean local state + newer cloud revision: restore. Same UID + dirty
  local state + changed server revision: require an explicit choice. A stale
  retry never overwrites a newer completion/best score. No field merging,
  double-counting, or unrestricted last-write-wins behavior is used. Explicit
  reset/import or conflict replacement can intentionally reduce progression.
- Signout retains local data and metadata, cancels scheduled cloud work and clears
  in-memory account state. Later guest activity remains local. Returning to the
  same UID retries pending changes with revision protection.

The internal keys are cloud_sync_local_owner, cloud_sync_base_revision and
cloud_sync_dirty. cloud_sync_before_restore is a device-only checkpoint of keys
about to be replaced, including local paths. It is not an exported backup and
is never uploaded. Restore failures roll back affected keys. The checkpoint is
retained for local recovery/support; no separate recovery UI is introduced.

## Triggers, costs and failure behavior

Changed profile registry/active ID, whitelisted settled reader/comic positions,
quiz/achievement/activity writes and portable preferences schedule a two-second
trailing debounce. One transaction writes at most five child documents plus
metadata per coalesced account snapshot. There are no per-frame writes. Equal
snapshots skip writes after confirming the server revision. Unchanged manual
sync does not make a request. Import and reset batch their multi-key changes,
then the completed state becomes dirty; normal local actions remain automatic.
Profile deletion removes the corresponding cloud child in the next transaction.

Write/read failures never prevent local reader saves. Dirty state stays on disk;
retry runs after 30 seconds, on app resume, after another persisted change or
through Account's **Sync now**. Malformed/unsupported cloud schemas require
attention and never apply partial data. Account displays Synced, Syncing,
Offline — saved on this device, or Sync needs attention, with calm error copy
and a Review sync action. Guest copy says Progress is stored on this device.
Import uses the existing validated backup path; Reset Progress retains existing
identity/preference semantics and sends the reset snapshot, avoiding a restore
loop. Remote concurrent changes require a choice before either can replace them.

## Validation and manual Firebase steps

The offline tests inject FakeCloudProgressRepository with UID-keyed state,
compare-and-swap revisions, failures and controllable pending requests. Tests use
real SharedPreferences mock storage and existing profile/progression/preference
services. They cover guest isolation, migration choices, A/B isolation,
in-flight signout, durable retry, concurrent changes, completion/best-score
protection, deletion, import/reset, batching/debounce, whitelist parity,
secret/photo exclusions, schema rejection and Account/conflict UI.

No Firestore emulator/rules-test harness exists in this repository. The rules
have not been emulator-validated, deployed, or verified against a live project.
Offline fakes do not establish production rule enforcement. Android device and
multi-device Google-account sync remain manual validation.

Required before using live sync:

1. In project `balnadu-studio`, create/enable the default Cloud Firestore database
   if absent, using a suitable region and secure production settings.
2. Review `firestore.rules` and deploy those rules explicitly when authorized.
   `firebase.json` already references them. The operator command is
   `firebase deploy --only firestore:rules --project balnadu-studio`.
   This implementation has not executed that command. No extra index is needed
   for direct document reads used by this implementation.
3. Keep the existing Google Auth/provider configuration. No new OAuth credentials,
   Firebase options, native code or Android package change is required here.
4. Verify on Android: guest progress migrates to an empty account; a fresh device
   restores that account; local/cloud data prompts a choice; A -> signout -> B
   cannot upload A's data; airplane mode saves locally and later retries;
   import/reset/deletion match the cloud; photo paths/secrets are absent.
5. If adding emulator tooling later, seed A and B subtrees and assert: unauthenticated
   reads/writes denied; A can read/write its metadata/children; A cannot read,
   write, list or delete B's metadata/children; B has symmetric restrictions;
   requests outside users/{uid} are denied. Test descendant documents too.

No deploy, commit or push is part of this task.

## File manifest

Added:
- firestore.rules
- lib/models/cloud_account_snapshot.dart
- lib/services/cloud_local_store.dart
- lib/services/cloud_progress_repository.dart
- lib/services/cloud_sync_service.dart
- lib/services/tracked_preferences.dart
- lib/widgets/auth/cloud_sync_conflict.dart
- test/cloud/cloud_sync_test.dart (40 offline unit/widget cases)
- docs/cloud_sync.md

Changed:
- firebase.json: rules reference, preserving existing Flutter Firebase configuration.
- lib/main.dart: register sync coordinator and authorized conflict presenter.
- lib/models/local_profile.dart: update the local identity documentation.
- lib/services/auth_service.dart: expose UID from the existing Firebase stream.
- lib/services/profile_service.dart: tracked persistence, reload and explicit deletion.
- lib/services/progress_service.dart: tracked persistence and reset batching.
- lib/services/settings_service.dart: tracked persistence.
- lib/services/theme_service.dart and lib/services/language_service.dart:
  tracked persistence and reload hooks.
- lib/services/backup_service.dart: batch the existing import/rollback path.
- lib/widgets/auth/account_section.dart: guest storage copy, compact sync status
  and retry/review action.

The three authentication pages, Google sign-in implementation, AuthGate,
reader/quiz artwork and visual behavior, story data, Android native code,
package identity and Firebase options were not changed.

Final automated validation:
- Changed Dart sources formatted with dart format.
- flutter analyze: no issues found.
- flutter test (full suite): 466 passed, 10 skipped, 0 failed.
- New cloud test file: 40 passed, 0 skipped, 0 failed.
- git diff --check: no whitespace errors.
- No real Firebase network, Firestore rules emulator, Android device or
  cross-device account sync was exercised. Those steps remain as described above.
- No commit, push or deployment was performed.
