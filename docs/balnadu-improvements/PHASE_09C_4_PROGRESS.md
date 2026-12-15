# Phase 9C.4 progress checkpoint

## Starting point

- Branch `development/balnadu-experience`; base commit `03581b48b23f395557dfeacb191361777e12ac68` remains HEAD.
- The full Phase 9C.3 patch is retained at `C:\Users\jaink\.balnadu-review\BALNADU_Phase_09C_3_Recovery.patch`, SHA-256 `d266ab5157e61219d4240a9c174b8fb2ffde1efe1e868a6ad0cb11e2bda3a35d`.
- Phase 9C.3 story cleanup remains intact: exactly ten active stories; none of the three retired stories were restored.

## Completed work

- Added playable, asset-backed learning activities for all ten active stories. Memory instructions and clues are localized in English, Kannada, and Hindi. The Padmavathi four-piece puzzle uses the approved Muttina Kere pond image.
- Added optional in-quiz activity breaks. Advancing after question two opens memory; after question five, stories with a suitable puzzle open the picture puzzle. The mounted quiz route restores its exact question and answers after a game. Game play and skip do not submit quiz scores or rewards.
- Reworked memory to a larger two-column portrait board with an animated shuffle, reduced-motion handling, card flips, visible pair confirmation, mismatch recovery, and a short lotus completion state.
- Enlarged the four-piece puzzle, preserved artwork proportions, kept drag and tap-swap input, and added a coherent full-image completion reveal.
- Improved matching art sizes and pair connectors; sequencing feedback displays submitted and correct story orders.
- Reduced Settings section fills and removed a blur layer from each in-flow card. The floating header remains blurred. Family Dashboard summary and parent-control panels use bounded blur and lighter fills; repeated panels use lightweight translucent glass.

## Final source verification

- `flutter analyze --no-pub`: no issues.
- `flutter test --no-pub --reporter expanded --concurrency=2`: 1,818 passed, 333 skipped, no failures.
- Final Settings/Family/Home glass regression: 99 passed.
- Focused game, matching/sequencing, quiz-interlude/skip, and ten-story coverage run: 10 passed.
- Signature/Peacock light/dark captures at 320 dp and 360 dp were refreshed and inspected.
- Recovery and incremental source patches reconstruct the pending tree from the base commit with a temporary Git index. The real index is empty.

## APK

- Built with `flutter build apk --debug --dart-define=BALNADU_PHASE_09C_QUIZ_REVIEW=true`.
- Output: `C:\Users\jaink\.balnadu-review\BALNADU_Phase_09C_4_Review_debug.apk`.
- Size: 494,399,097 bytes. SHA-256: `138a2135ffb3444a78eedbb2dff2c6a0abddfc6983fec15fd7d5b8f9bd42c6ae`.
- Package identity: `com.balnadu.app`.

## Android evidence and limit

An earlier 9C.4 review APK was installed on an offline API 37 emulator. The Bhaktamara Comic Quiz reached 8/8; device screenshots record the picture challenge, memory 3/3, matching, sequencing, quiz result, and Settings/Family Dashboard scrolls in light and dark. Memory returned to Question 3 with the same two answers. Direct Android captures and Flutter widget replays are labelled separately in the review package.

Padmavathi's Android route was not completed. The AVD host process repeatedly exited during that 17-page Storybook/quiz transition. On the final APK attempt, boot completed but `emulator.exe` exited before the launched app could produce a screenshot; ADB lost the device. Therefore the final APK is built and hashed, but its fresh installation and the Padmavathi puzzle interlude are not claimed as device-verified. Puzzle movement and completion are covered by the labeled Flutter widget replay.

## Delivery and working-tree state

- Review archive: `C:\Users\jaink\.balnadu-review\BALNADU_Phase_09C_4_Game_Experience_Review.zip` (final integrity check recorded in the archive README).
- All source changes remain unstaged and uncommitted. No push, deploy, or content activation occurred.
