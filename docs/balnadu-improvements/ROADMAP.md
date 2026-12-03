# BALNADU improvement roadmap

Start each phase with [Baseline](BASELINE.md) and [Progress](PROGRESS.md). Inspect the targeted files and tests for that phase. Preserve BALNADU branding, approved Jain text/artwork, routes, all three languages, profile data and preferences. Treat a phase as a separate review and implementation decision.

| Phase | Scope and review evidence |
| --- | --- |
| 0. Baseline audit | Record the current repository, motion and notification inventory, validation, and safe local Git checkpoint commands. |
| 1A. Motion pilot | Exercise a small motion convention on the Settings reading-font switch. Review matched captures, reduced motion and protected Home behavior. |
| 1B. Controlled rollout | Apply the approved convention to App Touch Feedback. Record harness evidence for keyboard, semantics, haptic ownership, interruption and reduced motion. Gate any broader rollout on approval. |
| 2. Child-friendly Home and story discovery | Improve ages 6–12 discovery and continuation within existing patterns. Review localized labels, tap targets and scroll behavior across phone and desktop layouts. |
| 3. Premium story and comic reading experience | Tune reading comfort, mode transitions and controls. Verify restored positions, illustration fidelity and large text across all locales. |
| 4. Narration and synchronized read-along | Establish an approved audio source and locale coverage, then verify play/pause, seek, interruption, offline behavior and text synchronization. |
| 5. Jain virtues, rewards, avatars and quizzes | Review educational intent with the content owner, then check per-child reward, avatar and quiz persistence. |
| 6. In-app notifications, Android push/local notifications and parent preferences | Verify local scheduling on device first. Define a parent-controlled in-app history and assess whether remote push is needed. Test permissions, profile changes, reboot, quiet hours and alert routing. |
| 7. Family and parental experience | Evaluate profile switching, trust cues and PIN recovery. Verify local and signed-in workspaces and conflict resolution with test accounts or fakes. |
| 8. Performance, accessibility and reliability | Measure Flutter frame timings, memory and startup on representative Android hardware. Check TalkBack, keyboard access, large text, contrast and offline behavior. Track the [Settings header overlap](SETTINGS_HEADER_ACCESSIBILITY.md) separately. |
| 9. Play Store release readiness | Verify app signing, release bundle, child-audience and privacy disclosures, release permissions and closed-track readiness against requirements in effect at release. |
| 10. Optional post-launch mascot and advanced storytelling effects | Proceed after release feedback and only with approved artwork and evidence of reduced-motion and performance coverage. |

## Phase 1 motion review gates

Start with one existing Settings control and reuse the current press feedback and haptic contracts. Compare rest, press, reversal and reduced-motion states before deciding whether a shared timing or motion policy should apply elsewhere. Keep the approved Home gesture, animation, header and haptic behavior out of the pilot. Use the [menu spring](../../test/home_utility_menu_spring_test.dart), [glass continuity](../../test/home_morph_glass_continuity_test.dart), [scroll-under header](../../test/home_scroll_under_header_test.dart) and [haptic event ownership](../../test/h3_event_owner_test.dart) tests as regression gates.
