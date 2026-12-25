# BALNADU improvement roadmap

Start each phase with [Baseline](BASELINE.md) and [Progress](PROGRESS.md). Inspect the targeted files and tests for that phase. The existing production UI approved by the project owner is the authoritative design reference. Prioritize localized refinements and preserve BALNADU branding, approved Jain text/artwork, routes, all three languages, profile data and preferences. Treat a phase as a separate review and implementation decision.

Apply the [BALNADU Liquid Glass design standard](LIQUID_GLASS.md) in every phase. Reuse the existing glass materials, spring controls, rendering paths and haptic ownership. Verify readability, keyboard and screen-reader access, large text and both reduced-motion signals before extending a surface.

| Phase | Scope and review evidence |
| --- | --- |
| 0. Baseline audit | Record the current repository, motion and notification inventory, validation, and safe local Git checkpoint commands. |
| 1A. Motion pilot | Exercise a small motion convention on the Settings reading-font switch. Review matched captures, reduced motion and protected Home behavior. |
| 1B. Controlled rollout | Apply the approved convention to App Touch Feedback. Record harness evidence for keyboard, semantics, haptic ownership, interruption and reduced motion. Gate any broader rollout on approval. |
| 1C. Settings accessibility finalization | Keep floating header content readable at normal, large and reduced-motion settings. Preserve the approved A/B switch motion and verify the existing selectors. |
| 2A. Illustrated Home and Continue Reading | Give approved covers a dedicated illustration panel and show real story/comic resume positions. Preserve the Home header, hamburger spring and glass navigation. |
| 2B. Existing UI refinement | Fit approved illustrations and improve their fallbacks in existing Home and discovery frames. Keep Home ordering, categories, Search layout and both reader entry points. |
| 3A. Existing reader correctness and artwork fitting | Preserve the manuscript and full-page comic. Align live page counts, resume validation, artwork geometry and reduced motion. |
| 3B. Magnification and completion | Tap or activate existing comic lettering for a scrollable reading lens. Keep drag magnification and full-page mode. Offer a localized lotus celebration after a committed finish and let the child choose whether to take the existing quiz. Guided panels are deferred until verified, artwork-relative crops and a reading order are available. |
| 4. Narration and synchronized read-along | Deferred pending explicit approval of narration restoration, recordings and locale coverage. |
| 5. Jain virtues, rewards, avatars and quizzes | Refine existing badge, avatar, quiz and progress feedback using the approved Liquid Glass system and existing per-child rules. |
| 6A. In-app notifications and notification centre | Localized device-only inbox scoped by workspace and child, Home utility menu entry, durable read actions, validated destinations and optional Home Liquid Glass banners. |
| 6B. Android notification delivery | Parent-authorized native notifications, inexact local reminders and isolated tap routing. Review API 37 evidence, remaining hardware checks and the bounded Notification Centre ornament. Remote announcements remain a feasibility assessment. |
| 7. Family and parental experience | Review secured PIN replacement, workspace-bound switching and export, opt-in reading limits, quiet-hour access, and selective family Liquid Glass ornament. |
| 8A. Liquid Glass consistency and accessibility | Refine the approved lotus-and-vine treatment. Review matched production visuals, large-text Settings, reader chrome and Hindi quiz, and protected motion and artwork. |
| 8B. Physical Android performance and reliability | Measure profile-mode frame pacing, startup, memory, image cache, blur and shader costs on affordable phones. Verify TalkBack, physical haptics, immersive insets and offline behavior. Continue [physical Settings accessibility checks](SETTINGS_HEADER_ACCESSIBILITY.md) and Android notification checks for pre-Android 13, OEM standby, autonomous reboot delivery and timezone behavior. Carry the quiet-hours scheduling limitation and progress-to-inbox recovery forward. |
| 9. Play Store release readiness | Verify release signing, production AAB and download size, Kotlin/Gradle compatibility, deployed Firebase authorization, Android backup and secure-storage restoration, account deletion and retained child-data cleanup, privacy and Families disclosures, permissions and closed-track readiness. |
| 10. Optional post-launch mascot and advanced storytelling effects | Proceed after release feedback and only with approved artwork and evidence of reduced-motion and performance coverage. |

## Android release verification

Keep physical-device frame pacing, startup, memory, TalkBack, vibration, insets and offline validation open until measured on representative Android hardware. Keep older Android delivery, manufacturer standby and autonomous reboot delivery separate from emulator smoke tests. Use an authorized Flutter toolchain for profile-mode builds.

Phase 9 must establish and verify end-to-end account deletion, its external request path and retained child-data cleanup. Verify Android backup and secure-storage restore, deployed Firebase authorization, production signing and distribution size, Kotlin/Gradle compatibility, privacy, Data safety, target audience, Families and testing requirements before release.

## Phase 3 cover transition

The shared story-cover Hero remains deferred through Phase 3B. A future trial should run only between one selected Home cover and its Story Detail route, in the same Navigator and using the same asset and fit. Give that entry a route-scoped unique tag. The same story can appear in Featured, Explore and Continue Reading, so a tag keyed by story ID alone would collide. Leave direct reader resumes on their own routes.

## Phase 6 notification requirements

- Plan an accessible entry from Home content once a real notification centre exists. Preserve the fixed wordmark, hamburger lane and existing tabs. Route only to destinations the active child can access, honoring profile boundaries and quiet hours.
- Phase 6A uses bounded floating glass, adaptive tint, existing spring motion and a static reduced-motion fallback. Phase 6B uses supported native Android notification styles for OS surfaces.

- Provide unread indicators, mark as read and mark all as read, and route taps to the corresponding destination.
- Keep parent-approved reading reminders, new-story and festival announcements, quiet hours and profile isolation consistent across in-app alerts and Android system notifications. Test Android permission states and channels, reboot, app termination and profile switching.
- Localize alerts in Kannada, English and Hindi. Respect reduced motion, keep lock-screen content privacy-safe, and use neutral reminders without guilt or pressure.
- Verify existing local scheduling before deciding whether to adopt Firebase Cloud Messaging for remote story announcements.
- Use neutral reminder language. Keep native scheduling separate from inbox history and cancel scheduled reading reminders while a quiet-hours interval is configured. Reconcile the local zone again when the app opens or resumes. Confirm lock-screen and OEM behavior on representative hardware before release.
- Reuse the approved lotus and vine ornament on the Phase 7 family surfaces specified in the [Liquid Glass design standard](LIQUID_GLASS.md). Review each new surface under large text and alternate palettes before extending it.

## Phase 1 motion review gates

Start with one existing Settings control and reuse the current press feedback and haptic contracts. Compare rest, press, reversal and reduced-motion states before deciding whether a shared timing or motion policy should apply elsewhere. Keep the approved Home gesture, animation, header and haptic behavior out of the pilot. Use the [menu spring](../../test/home_utility_menu_spring_test.dart), [glass continuity](../../test/home_morph_glass_continuity_test.dart), [scroll-under header](../../test/home_scroll_under_header_test.dart) and [haptic event ownership](../../test/h3_event_owner_test.dart) tests as regression gates.

## Phase 9A release gates

The starting checkpoint is 42a20f730d1ed04884da6af8f189f7ae52acf90c. Phase 9A includes shared Story Detail composition, reading control differentiation, scoped ornamental changes, an explicit Android backup policy, and locally testable account deletion. Production activation requires owner-approved privacy and retention information, hosted policy and deletion URLs, Firebase verification, and separate release authorization.

Cloudflare migration remains deferred until the owner completes the content collection and explicitly authorizes this work. Plan stable catalog and asset IDs, approved translations, integrity-checked offline packages and a content publishing workflow after that authorization. Keep Firebase for identity and private family records. No distribution or Play submission is part of Phase 9A.

### Phase 9A.3 production verification

The approved Phase 9A.2 checkpoint is `9f171d9898af0a80a0fb6c4d408118c24753cd78`. Release requires owner approval of operator identity, privacy and support contacts, website domain, policy and deletion pages, actual retention, Google Play Data Safety and Families declarations. Verify the production Firebase project, IAM, Cloud Scheduler, event retries, Firestore TTL, ingress limits, monitoring and exact HTTPS origin and endpoint. The recovery fence collection also needs TTL on `expireAt`.

Verify Android and browser deletion with isolated synthetic accounts on a release candidate. Physical TalkBack, haptics, Liquid Glass timing and reminder delivery after reboot remain release gates. Cloudflare stays deferred until the owner completes the approved story collection.

## Phase 9C story quizzes

Follow the [interactive quiz standard](INTERACTIVE_QUIZ_STANDARD.md) for new
stories and have the owner review each story and comic variant before
activation.

Phase 9C.2 prepares the illustrated quiz journey for review. Keep pending
variants practice-only. Approve each language and reader variant against its
source, then test the explicit approved entry in the default build. Android
install and offline interaction evidence is a separate device check.

## Future standalone games

Phase 9C.3 offers optional picture pairs and puzzles within the flagged story
quiz journey. Expansion beyond the existing quiz entry and activation for
children require owner approval. The ten active stories stay bundled for
offline use.

## Rewards after Jina Trails

Begin this work after all Jina Trails games are complete. Replace blocking
badge-unlock dialogs with non-blocking floating Liquid Glass notifications so
reading, narration, and gameplay can continue uninterrupted. Add meaningful
badges and design a balanced points system across the application. Keep Read
and Play content independent. Exclude spiritual merit rankings and rewards for
excessive screen time.

## Owner sequence following ca82fc2

1. Approved native vector backgrounds integrated. Private review pending.
2. Implement Liquid Glass using the Telegram reference.
3. Standardize floating top navigation.
4. Redesign Explore and Search.
5. Refine Theme Selection and finish UI polish.
6. Address Akarsh’s Lanchhana Forest feedback with a proper introduction, connected pathways, natural butterfly movement, correct object placement, continuous educational storytelling and meaningful gameplay.
7. Complete the remaining six Jina Trails games.
8. Complete rewards, badges, points and non-blocking achievement notifications.
9. Prepare the release and consolidate branches after owner authorization.
