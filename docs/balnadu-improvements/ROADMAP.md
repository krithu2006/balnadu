# BALNADU improvement roadmap

Start each phase with [Baseline](BASELINE.md) and [Progress](PROGRESS.md). Inspect the targeted files and tests for that phase. The existing production UI approved by the project owner is the authoritative design reference. Prioritize localized refinements and preserve BALNADU branding, approved Jain text/artwork, routes, all three languages, profile data and preferences. Treat a phase as a separate review and implementation decision.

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
| 4. Narration and synchronized read-along | Decide whether to reintroduce narration and which approved recordings and languages to use. If approved, validate play/pause, seeking, interruptions, offline behavior and synchronized highlighting before rollout. |
| 5. Jain virtues, rewards, avatars and quizzes | Review educational intent with the content owner, then check per-child reward, avatar and quiz persistence. |
| 6. In-app notifications, Android push/local notifications and parent preferences | Plan a premium notification centre with unread indicators, mark-as-read actions, gentle banners and destination routing. Verify local reminders on Android and assess FCM for remotely published story announcements. |
| 7. Family and parental experience | Evaluate profile switching, trust cues and PIN recovery. Verify local and signed-in workspaces and conflict resolution with test accounts or fakes. |
| 8. Performance, accessibility and reliability | Measure Flutter frame timings, memory and startup on representative Android hardware. Check TalkBack, keyboard access, large text, contrast and offline behavior. Continue [physical Settings accessibility checks](SETTINGS_HEADER_ACCESSIBILITY.md) on Android. |
| 9. Play Store release readiness | Verify app signing, release bundle, child-audience and privacy disclosures, release permissions and closed-track readiness against requirements in effect at release. |
| 10. Optional post-launch mascot and advanced storytelling effects | Proceed after release feedback and only with approved artwork and evidence of reduced-motion and performance coverage. |

## Phase 3 cover transition

The shared story-cover Hero remains deferred through Phase 3B. A future trial should run only between one selected Home cover and its Story Detail route, in the same Navigator and using the same asset and fit. Give that entry a route-scoped unique tag. The same story can appear in Featured, Explore and Continue Reading, so a tag keyed by story ID alone would collide. Leave direct reader resumes on their own routes.

## Phase 6 notification requirements

- Plan an accessible entry from Home content once a real notification centre exists. Leave the fixed wordmark and hamburger lane intact. Route only to destinations the active child can access, honoring profile boundaries and quiet hours.

- Provide unread indicators, mark as read and mark all as read, and route taps to the corresponding destination.
- Keep parent-approved reading reminders, new-story and festival announcements, quiet hours and profile isolation consistent across in-app alerts and Android system notifications. Test Android permission states and channels, reboot, app termination and profile switching.
- Localize alerts in Kannada, English and Hindi. Respect reduced motion, keep lock-screen content privacy-safe, and use neutral reminders without guilt or pressure.
- Verify existing local scheduling before deciding whether to adopt Firebase Cloud Messaging for remote story announcements.

## Phase 1 motion review gates

Start with one existing Settings control and reuse the current press feedback and haptic contracts. Compare rest, press, reversal and reduced-motion states before deciding whether a shared timing or motion policy should apply elsewhere. Keep the approved Home gesture, animation, header and haptic behavior out of the pilot. Use the [menu spring](../../test/home_utility_menu_spring_test.dart), [glass continuity](../../test/home_morph_glass_continuity_test.dart), [scroll-under header](../../test/home_scroll_under_header_test.dart) and [haptic event ownership](../../test/h3_event_owner_test.dart) tests as regression gates.
