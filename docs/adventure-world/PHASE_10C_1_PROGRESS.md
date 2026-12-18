# Phase 10C.1 checkpoint

The implementation starts from `1b41b525a7cddaf25848d7fb04db809e729ac3be` and is scoped to Lanchhana Forest. The Read and Play content boundary is recorded in the Adventure architecture.

## Review edition

Symbol Hunt searches for emblems in the clearing, with a labeled list alternative. Find the Pair matches names and artwork by tap, offers emblem labels, and provides a live result. Tirthankara Trail orders short consecutive groups with drag and move buttons. Discovery Album opens all 24 entries directly. The activity-specific state resumes locally and is isolated by profile and account space. No story history, scores or question bank supplies the game. The original Memory Garden decks remain in place for their own phase.

Use `BALNADU_ADVENTURE_REVIEW=true`, `BALNADU_PHASE_09C_QUIZ_REVIEW=true`, and `BALNADU_LANCHHANA_REVIEW=true` when building the review APK. Default builds and Adventure-only builds cannot enter the unapproved Forest. The 24-row catalog and original assets are pending religious, translation and artwork approval. Modern and historical source disagreements are recorded in the content table.

The design and implementation were independently reviewed in fresh contexts. Findings led to a documented edition, individually labeled visual alternatives, different silhouettes for the lotuses, randomized larger Hunt layouts, feedback during matching, and separate activity and difficulty checkpoints.

## Evidence

Flutter captures include the former preview, entrance, difficulty controls, four activities, hints, feedback, completion, Kannada small phone, and Hindi tablet. The activity MP4s were encoded from actual widget interaction captures. The compact navigation title can ellipsize with large Kannada text. The activity content and controls reflow and scroll.

The Android `RenderFractionalTranslation` report remains open. The handset diagnostic still needs the affected build, model and API level, display metrics, orientation, font scale, banner and keyboard state, exact tab or route sequence, and the full first layout exception before the follow-on assertion. See the Phase 10B.4 progress document.

## Verification results

- Static analysis found no issues. The complete default regression passed 1,838 checks with 361 skips. The Forest review suite passed 8 checks. The existing Adventure review suite passed 36 checks with 12 skips, and the dedicated before capture passed.
- The API 37 Android emulator entered Lanchhana Forest through the banyan and rendered Symbol Hunt in airplane mode, in portrait and landscape. The captured interval had no matching layout exception. Physical Android verification remains outstanding.
- All 26 Forest artwork files in the APK match their workspace assets byte for byte. The APK is separate from both evidence ZIPs. The protected bottom-navigation source and golden, Home, map artwork and motion, quiz screens and Memory Garden match the base checkpoint.
