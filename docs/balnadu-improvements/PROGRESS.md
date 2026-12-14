# BALNADU improvement progress

## 2026-12-14 · Phase 9C.2 quiz review

Phase 9C.1 (`a8b96e7`) and the Bhaktamara continuity correction
(`36635ea`) were verified against their reviewed patches and committed
separately. Phase 9C.2 starts from their combined tree.

The quiz review adds larger neutral answer cards, two adaptable true-or-false
cards, a wrapping large-text header and static decoration for each activity.
The result shows percentage, correct-answer count and raw points. Profile
keeps Story points, classic history and reader results distinct.

The content approval allowlist is empty. Review every pending story and
reader mode in all three languages before activation. Preserve the existing
approved quiz. Use the flagged APK for local practice review and verify
Android interaction and offline use separately from the Flutter widget runs.

## 2026-12-03 · Phase 0

[Baseline](BASELINE.md) maps the checkout and [Roadmap](ROADMAP.md) describes the future phases. The starting tree at `7da4dba` was clean on `main`, aligned with the locally recorded `origin/main` (0 ahead, 0 behind). Recent overlap for future work includes `def6390` (Home header/menu), `01e0760` and `ed65ccf` (Android immersion and reader header layout), `76749dc` (profile touch feedback and narration removal), and `7da4dba` (localized story titles and comic content). Those areas merit focused regression checks when edited.

### Static analysis and type check

`flutter analyze --no-pub` exited 0 with no issues. It exercises Dart type checking and the repository's `flutter_lints` configuration. The repository does not define a separate app lint or type-check command.

### Flutter tests

`flutter test --no-pub --reporter expanded` completed with 1,676 passed, 333 skipped and 0 failed. The skips include opt-in visual/review cases that require output flags. The default suite exercises protected Home behavior, reader layout and content, localization, theme, haptics policy, notification preferences, auth/cloud with test doubles, family profiles and parent flows. These checks do not exercise real Firebase accounts or native notification delivery.

### Web build

`flutter build web --release --no-pub --no-web-resources-cdn` exited 0 and generated `build/web`. The default JavaScript release build also passed Flutter's Wasm compatibility dry run. A Wasm release build and browser offline behavior were outside this check.

### Android build and native tests

`flutter build apk --debug --no-pub` exited 0 and generated `build/app/outputs/flutter-apk/app-debug.apk` (499 MB on disk). Measure the signed app bundle separately for release. Flutter warned that `firebase_auth`, `firebase_core` and `flutter_timezone` still apply Kotlin Gradle Plugin and will need built-in Kotlin compatibility for future Flutter upgrades. Production signing, Play install/upgrade, Android haptics, notification delivery, immersive insets and frame pacing require further validation.

From `android/`, `./gradlew.bat :app:testDebugUnitTest --console=plain` exited 0. The `InstalledApkTest` report recorded 4 passed, 0 failed and 0 skipped. Gradle also reported deprecated features incompatible with Gradle 10. Native instrumentation and device checks were outside the executed suite.

### Screenshots

Ran the existing `tool/home_menu_true_morph_review_test.dart` with the `resting` capture set and the single test named `light reduced motion actual production resting capture`. The test passed. Reviewed the Home and open hamburger menu stills at a 390 × 844 test viewport, stored locally under the workstation-local `%USERPROFILE%/.balnadu-review/phase-00/7da4dba/`. The harness uses production widgets with local test state. These stills are resting-layout references rather than motion or device evidence.

### Git checkpoint after review

Run locally after reviewing `git status` and the three documents. The tag points at the audited source, and the dedicated branch carries the baseline documentation commit. If the index already contains changes, stop before committing and preserve that staging. These commands were recorded for review.

```powershell
git status --short --branch
git diff --cached --name-only
git tag -a balnadu-phase-0-baseline 7da4dba -m "BALNADU Phase 0 audited source"
git switch -c development/balnadu-experience
git add -- docs/balnadu-improvements/BASELINE.md docs/balnadu-improvements/ROADMAP.md docs/balnadu-improvements/PROGRESS.md
git diff --cached --check
git diff --cached --name-only
git commit -m "Document BALNADU Phase 0 baseline"
```


## 2026-12-03 · Phase 1A motion pilot

The Dyslexia-Friendly Font switch is the single pilot. Its existing directional thumb stretch is now a uniform scale to 0.97 over 120 ms on pointer press, with a 180 ms release. Accepted state changes ease the thumb and track color to their target over 160 ms. Bounded ease-out retargets from the painted value on rapid input or cancellation. The native 60 × 48 logical pixel control owns the preference, switch semantics, keyboard input and cancellation. Both Flutter reduced-motion signals snap directly to the preference value, and the existing silent haptic policy is preserved.

Validation passed with 144 Settings and shared press tests (including 9 pilot cases), 169 protected Home and haptic ownership tests, and clean static analysis. Checked light and dark, Kannada/English/Hindi, and 160% text with synthetic local profile state. Before/after and Home evidence came from widget harnesses. Native device feel, TalkBack output and frame pacing are pending device validation.

Phase 6 can reuse short, interruptible opacity or state transitions for notification banners, announcements, achievements and dismissals. Use static state changes in reduced motion and leave delivery, permissions, parent preferences and haptic ownership with the relevant services. Centre entry and exit should get their own motion review.

Local review bundle: `%USERPROFILE%/.balnadu-review/BALNADU_Phase_01A_Review.zip`. Phase 1B was subsequently approved.


## Phase 1B controlled Settings rollout

The approved Phase 1A checkpoint is `3edf7bf` on `development/balnadu-experience`. App Touch Feedback is the single Phase 1B addition. It uses the existing 97% thumb compression, 120 ms press, 180 ms release, 160 ms accepted state transition and bounded ease-out. The native switch, local preference, semantic state, keyboard interaction and silent haptic policy retain their existing owners.

Static analysis passed. The focused pilot passed 17 tests, including eight App Touch Feedback cases. The Settings, press and header suite passed 154 tests, and the protected Home and haptic suite passed 169. Home and menu captures match Phase 0 byte for byte. The paired header captures and geometry also match before and after. See the separate [Settings header accessibility finding](SETTINGS_HEADER_ACCESSIBILITY.md).

The local bundle is `%USERPROFILE%/.balnadu-review/BALNADU_Phase_01B_Review.zip`. Evidence comes from the Flutter widget harness. Physical Android haptics, TalkBack and frame pacing remain unverified. Phase 1B was subsequently approved.


## Phase 1C Settings accessibility finalization

Phase 1A is approved at `3edf7bf`. Phase 1B is approved and checkpointed at `60885c7` (Extend accessible Settings switch motion) on `development/balnadu-experience`. Phase 1C gives Settings title and Back lenses palette-matched backing during scroll. It protects the foreground without changing scroll clearance, fits localized titles in narrow lanes and preserves static expanded geometry for both Flutter reduced-motion signals. See the [header findings](SETTINGS_HEADER_ACCESSIBILITY.md).

Appearance, Reader Text Size and Line Spacing retain their existing reduced-motion-aware segmented capsule. Reading Style, Language and Theme retain their established picker interactions, press feedback, preference persistence and haptic ownership. The two approved switches retain their exact existing motion.

Static analysis passed. Widget validation passed 134 Settings and selector tests, including 11 new header cases and 17 approved switch cases, plus 169 protected Home/haptic tests and 159 shared-consumer tests. The Home and open-menu PNGs matched Phase 0 byte for byte. The review ZIP is `%USERPROFILE%/.balnadu-review/BALNADU_Phase_01C_Review.zip`. Physical TalkBack, Android haptic feel and device frame pacing remain unverified. At 320 dp and 200% text, some existing segmented labels wrap within their targets; the selector layout was outside this header fix.

Phase 2 planning focuses on featured stories, approved illustrations, Continue Reading, discovery and readable responsive phone hierarchy for ages 6–12. It preserves the approved Home header, hamburger and glass navigation.


## Phase 2A illustrated Home

Phase 1C is approved and checkpointed locally at `165c935` (Improve Settings floating header legibility), the exact starting point for Phase 2A on `development/balnadu-experience`. Featured now displays the intact approved cover in a dedicated illustration panel, with localized text and one action on the existing palette surface. Continue Reading shows a compact cover, mode, saved one-based position and a progress bar. It keeps one valid entry per mode in stable catalogue order because the data has no reliable recency field. Completed, absent and invalid saved positions remain outside the shelf. Home uses the reader page list for the comic denominator and validates saved indices against it. The Bahubali Home count now matches the live reader at 14 pages. Story Detail retains its existing catalogue summary. If every story has history, the Featured fallback prefers a title outside the shelf when possible.

The new cards use the existing spring wrapper with a 0.98 scale, remove scale for both Flutter accessibility signals and keep stable input bounds. Native activation owns the existing haptic request and a route-in-flight guard prevents duplicate story routes. Quiet hours still block activation. Explore Stories and Home chrome retain their existing layouts, assets and interaction contracts.

Static analysis passed. The final focused Home suite reported 171 passed, 10 opt-in cases skipped and zero failures. The targeted total and resume rerun reported 77 passed with 10 opt-in cases skipped. Protected Home and haptic gates reported 169 passed, and menu and navigation geometry match Phase 1C. Matched widget captures and frame replays are in `%USERPROFILE%/.balnadu-review/BALNADU_Phase_02A_Review.zip`. An Android API 37 emulator clip shows Home rendering and scrolling with a first-run fullscreen prompt over the upper portion. Physical haptics, TalkBack, device frame pacing and Android inset behavior were not verified.


## Phase 2B existing UI refinement

Phase 2A is approved and checkpointed at `b56c16b` on `development/balnadu-experience`. Existing production UI approved by the project owner is the authoritative design reference. The comparison image informed artwork fitting and polish. Home, its sections, category rails, Search, and separate Storybook and Comic Book entry points retain their design and workflow.

Featured uses more of the existing artwork panel. Explore, All Stories and Search fit covers to their existing frames with a palette-matched matte and a local book fallback. Continue Reading retains the live comic count, saved mode and active profile. Search results use the approved gentle press scale, respect both reduced-motion signals, and guard reader route re-entry while preserving native haptic ownership. Search filters and localized copy retain their existing behavior.

The focused suite recorded 100 passed and 10 opt-in skips. The protected Home suite recorded 179 passed. Phase 3 should align the Story Detail comic summary with the actual reader count and refine existing story/comic dialogue, page transitions, guided panels, reading restoration and completion. Phase 6 retains the notification requirements. Local review bundle: `%USERPROFILE%/.balnadu-review/BALNADU_Phase_02B_Review.zip`.

The Android recording attempt was interrupted before a current build and usable recording could be verified. The bundle contains a Flutter widget-frame replay. Physical Android haptics, TalkBack and frame pacing remain unverified.


## Phase 3A reader correctness and image fitting

Phase 2B is approved and checkpointed at `c358ea5` on `development/balnadu-experience`. The production UI remains authoritative. Phase 3A preserves the existing manuscript, full-page comic, Home ordering, page controls and magnifier.

The localized comic page resolver now also drives Story Detail totals, Home resume validation and Family progress. Bahubali displays 14 actual comic pages. Historical position data remains intact, and the readers retain their existing range checks and save-on-commit behavior. Search rejects an in-flight route before asking for haptic feedback.

Featured uses the approved wide Shravanabelagola composition and fitted square and landscape frames. Story Detail uses verified intrinsic proportions for non-Bahubali heroes. The Parshvanath 4:3 scene now fills its manuscript illustration frame without cropping. Existing discovery thumbnails and comic artwork keep their contained fitting. Either Flutter accessibility signal bypasses decorative page-curl motion. Existing spring physics, full-page aspect ratios, comic overlays, magnification and reader prefetching are preserved.

Validation and dimensions are recorded in `%USERPROFILE%/.balnadu-review/BALNADU_Phase_03A_Review.zip`. The bundle includes both before-and-after comparison images. Physical Android validation remains pending. Phase 3B covers the existing magnifier, verified optional panel navigation and completion flow.

## Phase 3B comic magnification and reading completion

Phase 3A was matched against its approved 15-file review patch and committed as `b4263bbf03fd62576c68ccec7dc063d9c1d989ea` on `development/balnadu-experience`. This is the exact Phase 3B starting point.

Existing comic dialogue and narration can be activated by tap, keyboard or accessibility action. The high-contrast lens uses the selected box's actual painted coordinates, retains localized speaker and passage text, and allows long text to scroll. It opens over 220 ms and closes over 170 ms. The existing drag lens, artwork zoom and dock remain available. Close, Back, Escape or a tap elsewhere in the viewing area dismisses the lens. Page and reader context changes clear stale selections. Either Flutter reduced-motion signal makes the tapped lens immediate.

An accepted story or comic finish clears the appropriate resume position for the active child and offers a localized completion card. Its golden lotus blooms once over 1,050 ms, with an immediate static state under reduced motion. The existing quiz is optional where available. The card uses approved virtue metadata and the progress service still owns achievements and badge alerts. Repeated Finish input and cancelled vertical end pulls cannot duplicate or manufacture completion.

The reader counts, approved artwork, aspect ratios, fitting, caching and prefetching are preserved. The matched full comic page and its restored view after dismissal are pixel-identical. Guided panels are deferred because the reviewed lettering and artwork-protection zones do not establish verified crops and reading order for guided navigation.

Static analysis passed. The reader, progress and notification suite passed 238 tests and protected Home and haptic checks passed 240. The final magnifier and Phase 3A correctness rerun passed 78 tests. Each group reported zero failures and zero skips. The review evidence uses production Flutter widgets and synthetic child profiles. Physical Android haptics, TalkBack, notification delivery, frame pacing and the readability of heavily scaled legacy reader chrome still need device review.

The local review bundle is `%USERPROFILE%/.balnadu-review/BALNADU_Phase_03B_Review.zip`. The shared cover Hero remains deferred. Phase 4 begins with a decision about narration, approved audio and synchronized read-along. The existing text-highlighting support is available for that decision.

## Phase 5 achievements, avatars and quizzes

Phase 3B is approved and checkpointed locally at `be86a71bac617ed8100d366b8407b6de7dafdaa9`. Its approved patch and exact 13-file allowlist were verified before committing. The [Liquid Glass design standard](LIQUID_GLASS.md) applies to this phase and later phases. Phase 4 remains deferred pending approval of narration and audio sources.

Earned badge dialogs retain the original artwork and glass surface. A localized, dismissible 800 ms reveal replaces the old confetti and elastic motion. Progress serializes new unlock presentations across commits and closes a badge if its child or account changes. Avatar tiles retain their assets and selection layout, add a checkmark to the current choice and animate the existing glass selection over 220 ms. An accepted change owns one selection haptic. The existing evolution dialog emphasizes the new stage once. Avatar progress and the Profile streak ring animate committed changes over 420 ms from the rendered value, with a fresh static reading on profile change.

Classic and interactive quizzes retain their questions, explanations, scoring rules and routes. The existing spring press and restrained answer states make feedback easier to read, including a calm correction state. The result surfaces keep their actions and score, give the existing success motif a short reveal and display approved virtue tags in the interactive result. The classic delayed result and the interactive final action check their original child before persisting. Both Flutter accessibility signals show the static achievement and quiz feedback. The Phase 3B lotus and original image fitting remain in place.

Static analysis reported no issues. The focused reward, Profile, avatar, quiz, workspace, notification and reader group passed 192 tests. The protected Home and haptic group passed 240. The final quiz foreground and accepted-action rerun passed 35. These groups reported zero failures and skips. Matched Flutter captures use synthetic profiles, and the Phase 5 lotus regression PNG matches the approved Phase 3B PNG byte for byte.

Local review evidence is recorded in `%USERPROFILE%/.balnadu-review/BALNADU_Phase_05_Review.zip`. Phase 6A is next for the in-app notification centre and banners, followed by Phase 6B for Android delivery. The native device, TalkBack, delivery and frame pacing checks remain device follow-ups.

## Phase 6A Liquid Glass notifications

Phase 5 was verified against its approved 15-file patch and checkpointed at `3e826656ca0bad9326dea5c0e74fbf82df501ab2` on `development/balnadu-experience`. Phase 4 remains deferred.

The Home utility menu opens a Notifications centre with persisted unread counts and individual or bulk read actions. The inbox uses a versioned, device-local SharedPreferences envelope independently scoped to the guest or signed-in account and child. It retains up to 100 complete rows, evicts older read rows first and reports older unread overflow explicitly. Stored subject IDs resolve approved catalogue names in Kannada, English and Hindi. Unknown destinations stay readable and unavailable for navigation.

The existing progress owners publish committed badges, story and comic finishes, first completions of each supported quiz variant, and avatar stage crossings. First catalogue discovery is silent; later verified bundled additions are eligible. Story and comic rereads receive a distinct occurrence ID. Irregular reading milestones stay with their existing display owners. Historical restores and hydration produce no inbox notices. Progress and inbox commits are independent, so abrupt termination between them can omit a notice without replaying the progress event.

Home-only glass banners enter in 300 ms and exit in 210 ms. A bounded queue shares the host, pauses during interaction, and releases when the route or scope changes. Both reduced-motion signals render a static state. The Family Dashboard banner switch follows the existing parent gate. Quiet hours suppress banners and close inbox-owned routes. All eligible history remains available when restrictions end. Existing native notification preferences and scheduling retain their original service.

Static analysis reported no issues. The final inbox, reader, rewards, workspace and notification suite passed 156 checks. Protected Home and haptics passed 240. An overlapping route and reader rerun passed 33, and the capture harnesses passed eight. All final runs reported zero failures and skips. The golden lotus capture matches the approved Phase 3B PNG byte for byte. Native TalkBack, Android delivery and device performance remain hardware follow-ups. Local review bundle is `%USERPROFILE%/.balnadu-review/BALNADU_Phase_06A_Review.zip`.

Phase 6B covers actual permission and channel behavior, reminders, quiet hours, background and terminated routing, reboot and timezone changes, profile-switch scheduling and lock-screen privacy. Review existing streak-risk wording for neutral optional reminders. Remote announcement feasibility follows native delivery validation.

## Phase 6B Android delivery and Liquid Glass pilot

Phase 6A was verified against its review patch and 17-file allowlist and checkpointed at `715de00f645051e173a60a1be8429c45a3714591`. Phase 6B is ready for local review. Its existing notification preferences respect the parent gate and show the Android app-level grant. BALNADU preserves its two Android channels and uses generic, private, localized notification text. An opt-in reading reminder uses inexact alarms and stable scoped IDs. The app reconciles on opening, returning to the foreground or changing child or workspace. Typed notification taps revalidate the ready owner and existing access rules before opening Home or Notification Centre.

A configured nonempty quiet-hours interval pauses scheduled native reading reminders. The existing plugin can delay their delivery and its receiver cannot recheck the parent interval. Immediate alerts check current quiet time and suppressed alerts do not replay. The local progress-to-inbox persistence gap remains deferred. Recovery requires a durable event journal so historical imports and legitimate rereads are handled correctly.

The API 37 emulator showed the native permission dialog, OS denial, grant and revocation, channel blocking, real foreground and background delivery, warm and normally terminated taps, profile switching and lock-screen redaction. A reboot restored the scheduled alarm. Android standby deferred it until BALNADU was reopened, after which it delivered in the background. Quiet hours kept the rebooted schedule empty. Timezone reconciliation kept the selected wall time when the app returned to the foreground. Physical Android coverage, especially pre-Android 13, OEM standby and autonomous delivery after reboot, remains open alongside TalkBack and frame pacing. Carry these checks into Phase 8 and the final release checklist.

The Notification Centre now has a bounded, static lotus and vine border behind the existing Liquid Glass. Matched captures and the native test matrix are in `%USERPROFILE%/.balnadu-review/BALNADU_Phase_06B_Review.zip`. The complete app layout and timing remain as approved. The [Liquid Glass standard](LIQUID_GLASS.md) now covers decorative backgrounds.

FCM remains a separate feasibility decision. Any later pilot needs explicit parent consent, trusted sending, careful installation-token handling, versioned catalogue checks and child privacy review. Phase 7 is a separate review of family profiles, parental controls, trust, security and privacy. Phase 4 narration remains deferred.

## Phase 7 family experience and child privacy

Phase 6B was checkpointed at `01f92417a3e6be29b78cb9a82054521e688612b9` after matching its approved 15-file patch and allowlist. Phase 7 reuses the glass layout and introduces the approved static ornament on the Family Dashboard, PIN and recovery screens, and profile switcher. Family controls remain localized in Kannada, English and Hindi.

PIN recovery grants a short-lived, single-use PIN replacement authorization. A bound parent account must freshly verify through its existing provider. Legacy and guest credentials retain their device recovery answer, with persisted attempt limits. Signed-in recovery of an unbound legacy PIN also requires the configured device answer. The replacement preserves restrictions and progress. Local PIN verification and Firebase UID authorization remain independent.

Child switching and creation recheck their requesting workspace. Cloud hydration that changes the active child hides the outgoing workspace and preserves conflict handling. Parent-authorized export stages a single child under the original portable backup format and removes the app's temporary file after sharing. The current app has no production account-deletion path. The review documents local child retention, secure-storage backup configuration, and production deletion and policy requirements for release.

Parents can opt into a daily foreground reading cap for Storybooks and Comics. Existing daily goals and weekly screen-time settings remain advisory. Quiet hours update while the app is visible and on resume, and block interaction and semantics underneath the existing overlay. Phase 6B continues pausing native scheduled reminders during configured quiet-hours intervals. Its progress-to-inbox durable recovery gap remains open.

The review bundle is `%USERPROFILE%/.balnadu-review/BALNADU_Phase_07_Review.zip`. Keep physical Android delivery, older Android versions, OEM standby, autonomous reboot delivery, physical TalkBack, frame pacing and material consistency in Phase 8. Phase 9 retains Android release signing, production app bundle sizing, account deletion, privacy and Families requirements, and verification of deployed Firebase resources. Phase 4 narration remains deferred.

## Phase 8A Liquid Glass consistency and accessibility

The approved 36-file Phase 7 patch was verified and checkpointed locally at `adfdacfcffe5fa2fd7a8634f40717697a7e62abe`. Phase 8A preserves the existing Home layout, navigation, artwork, controls and content. Selective Search, Profile and Settings backgrounds reuse the approved cached lotus-and-vine painter. Stronger outer strokes and softer details remain at the edge. Settings notification tiles use the existing paint-only glass instead of their separate flat decoration.

At large text, Settings stacks ill-fitting segments. Both readers give titles space and reserve the actual footer height on narrow phones. The compact page counter keeps its full localized semantic label. The classic Hindi quiz can scroll its question and answers together and no longer reserves a blank feedback slot in this layout. Search empty states grow with the text, and the Profile favorite cover remains fully visible in its existing frame. Both Flutter reduced-motion signals disable shared press compression.

The [Liquid Glass standard](LIQUID_GLASS.md) and the review archive at `%USERPROFILE%/.balnadu-review/BALNADU_Phase_08A_Review.zip` record the matched production-widget review and the API 37 debug-emulator walkthrough. Windows application control denied the Android profile-mode compiler invocation. The emulator evidence is visual.

Phase 8B retains physical Android performance, TalkBack, haptics, offline and inset validation, pre-Android 13 and manufacturer-specific delivery, autonomous reboot and timezone notification behavior, and the documented quiet-hours scheduler limitation. Durable progress-to-inbox recovery remains open. Phase 9 retains signing, AAB and download size, the existing Kotlin/Gradle warnings, deployed Firebase authorization, Android backup and secure-storage restoration, account deletion, retained child-data cleanup, privacy and Families requirements. Narration remains deferred.

## Phase 8B Android and offline reliability

The Phase 8A 26-file patch was verified and checkpointed locally at `23302da176e69f62f51286aca0adff913a5d2fd9`. Phase 8B keeps the existing typefaces and bundles their original font files and licenses. The API 37 debug emulator reproduced font download errors offline before the change. The corrected build advanced both readers and recovered their page positions after normal process death with Wi-Fi and mobile data disabled. The sampled fixed run reported zero font errors.

Regression coverage exercises the full semantic label of a truncated Hindi quiz title and follows the result actions by scrolling at 320 dp and 230% text. Reader completion tests now exercise the approved lotus card before checking the existing routes and progress. The review archive records actual emulator and web evidence separately from the automated tests.

The emulator received a badge notification and opened the Notifications centre after normal process death. Reboot restored the reading alarm, and no notification was observed during the 213-second window before reopening. Windows Application Control still blocks profile compilation. Physical performance, haptics and the full TalkBack walkthrough remain open. The progress and inbox stores still commit independently. See `%USERPROFILE%/.balnadu-review/BALNADU_Phase_08B_Review.zip` for the device matrix, test results and release blockers.

The Phase 8B correction registers the existing font faces in Flutter's asset manifest so text layout and paint use stable metrics. The Padmavathi hero sits clear of the floating header, the Bahubali feature clips the baked-in corner matte, and Settings and Family Dashboard use the existing translucent header lenses while scrolling. Matched captures and the regression evidence are in `%USERPROFILE%/.balnadu-review/BALNADU_Phase_08B_Fix_Review.zip`.

## Phase 9A local work

The approved 94-file Phase 8B patch was verified by SHA-256 and committed locally as 42a20f7. Phase 9A changes remain unstaged. The deletion endpoint is enabled only in builds supplied with the verified HTTPS endpoint. A private Firestore job locks synchronization before recursive data deletion, then removes the Auth identity. Auth, Firestore and Functions emulator checks use only demo accounts. Android debug validation and the final regression report accompany the Phase 9A review package. Production Firebase, signed delivery, physical TalkBack and timing, remote device cleanup, and policy publication remain release gates.

## Phase 9A.3 final validation

The reviewed Phase 9A.2 patch was committed locally as `9f171d9898af0a80a0fb6c4d408118c24753cd78`. Fresh owner verification can resolve a locally uncertain deletion request. A Firestore transaction checks the accepted job and records a time fence before releasing sync for an unaccepted request. Receipt failure remains unconfirmed. Static analysis passed. The complete Flutter suite reported 1,826 passed, zero failures and 333 existing skips. The final review records Node 22 emulator validation and separates that evidence from the older Android APK smoke test and the local Edge page check. The Phase 9A.3 correction is pending review.
