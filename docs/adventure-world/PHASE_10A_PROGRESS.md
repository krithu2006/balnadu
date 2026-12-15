# Phase 10A plan
1. Reconstruct the pending source in two private indexes, verify the resulting tree and run baseline checks.
2. Pin reader-mode selection, replay safety and profile history in tests. Keep complete banks for review and detached engines.
3. Add an owner-only switch inside the Home scroll view. Render an offline, text-free painting with native controls. Compare navigation, locale, motion and phone layouts.
4. Review compatibility and the rendered design, analyze and run regression once. Archive the verified diff and freeze the lab starting point.

## Recovery and scope

- Original checkout C:/Users/jaink/Program/balnadu, development/balnadu-experience at 03581b48b23f395557dfeacb191361777e12ac68. Main remains 7da4dba. The unrelated detached review checkout remains registered.
- Local recovery folder %USERPROFILE%/.balnadu-review/phase10a contains base.patch and base.txt (120 changes including 14 additions). SHA-256 3f6ef0e2c7bf5e2cd8143a90827655436e64f35ee95e9c6d6755be734144f75f. Replaying in a separate index produced tree 6147672d853e9cd3864a365e73b5258b8c1aed79. Original index SHA-256 fe5f572b589888b4419b5fdeb12efa47b82e96970540f6f53812cd1ca26a6587 was unchanged.
- D:/Program/balnadu-adventure uses feature/adventure-world. The baseline commit 09fd806430be5a5ad663bc7d6429beca9cd9204f preserves pending Phase 9C.5, including medallion, scroll-under changes and retired stories. The earlier review APK predates this source. Phase 9C.5 remains unaccepted.
- Use phase10a.patch on 09fd806 or complete.patch directly on 03581b4 in a clean isolated checkout. Check RECOVERY.txt and the corresponding changed-file lists in the recovery folder. Never apply both routes to one tree. Ignored Google client configuration must be provided separately for the Google configuration tests.

## Decisions and checks

The independent compatibility review caught scalar score replacement and changed-denominator risks. Separate edition and reader keys preserve prior results and the single best contribution. A second independent review identified scroll-key collisions and missed landmark taps. The shelf now has its own key. Tests switch modes after horizontal and vertical scrolling, tap painted coordinates and compare original navigation against a golden. Both reviewers assessed specific risks. Owner visual and religious review remain open.

- Baseline coverage and the two gated celebration tests passed. The first celebration attempt lacked its review flag.
- Review runs passed 15 Home, quiz and board checks, 10 reader and ownership checks, and 5 navigation, layout and access checks. The final two classic result captures passed. These groups overlap with default tests.
- The first complete run had 1,818 passes, 333 skips and two failures. The isolated checkout lacked ignored Google client configuration. A Hindi accessibility fixture still simulated 80/100. After provisioning the local test file and changing the fixture to 40/50 with an extra return-action check, the focused rerun passed 16 with four review-only skips.
- Run flutter analyze --no-pub and flutter test --no-pub --concurrency=6 -r expanded for the default build. Review with flutter test --no-pub --dart-define=BALNADU_ADVENTURE_REVIEW=true --dart-define=BALNADU_PHASE_09C_QUIZ_REVIEW=true test/adventure tool/phase_09c_4_journey_test.dart tool/phase_09c_3_games_test.dart tool/phase_09c_5_celebration_test.dart tool/phase_09c_quiz_review_test.dart. Add --dart-define=ADVENTURE_CAPTURE=true for widget screenshots.
- See screens/ and QUIZ_REVIEW.md in the local recovery folder. No device walkthrough, APK release, Firebase change, deployment, merge, push or activation. Next step is owner review, then the isolated Memory Garden visual pilot.

## Final validation

The corrected default suite completed in 5m 25s with 1,825 passed, 337 skipped and zero failures (final-regression.log). Four skips are review-only screen sizes, all exercised separately with the flag enabled. The final analyzer reported no issues. The earlier failure log remains available. Actual widget evidence includes the classic 40/50 result and the practice medallion at 50/50 and 30/50. The classic result now uses a light surface for label contrast. The original navigation component matches baseline blob 76da41e42144213db21f0d5dd0267a5a7f820c61. Release acceptance remains separate.

See the local recovery manifest for the exact final commit, tree, both verified patch routes and SHA-256 values. Keep the lab at that starting commit until the visual gate is cleared.
