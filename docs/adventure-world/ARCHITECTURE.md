# Phase 10A architecture

## Home

The compile-time flag `BALNADU_ADVENTURE_REVIEW` defaults to false. HomeScreen still owns its existing three destinations, header and menu. The review branch inside the Home tab hosts HomeModes, keyed by active profile. A spring drives a bounded glass lens. Read and Play use different PageStorage keys and the horizontal shelf has its own key. Switching modes never writes reader positions.

AdventureWorld uses Flutter layout and a single 1024 × 1536 local illustration (about 6 MiB decoded). Fractional landmark anchors track the painting. Constrained sizing keeps targets apart. Large text and accessible navigation use list rows. No continuous animation or camera loop runs. Flutter covers this interaction without Flame. Reconsider an engine only after profiling a moving camera or continuous simulation.

## Access and games

GameEntry separates a game request from quiz state. BoardEntry resolves memory or puzzle content locally and checks review access, quiet hours and the daily limit. Only memory is linked on the map. The sheet checks its captured family and profile before routing. LearningGameScreen owns its session and rechecks access. A board gives no quiz points and adds no reading minutes. Matching, ordering and picture identification remain in the interactive quiz implementation for future adapters. No new database, analytics or account service.

## Quiz contract

ReaderCompletion still offers an optional quiz after the lotus. Both paths pay ten raw points per correct answer, at most 50. The three live classic banks retain their original ten items. sample_quiz.dart selects five shared narrative beats for each mode using their original positions. The complete 09C banks remain available for editorial review. The separate `BALNADU_PHASE_09C_QUIZ_REVIEW` flag enables practice for ten stories × two modes × five placements. The approval map remains empty. Never enable a pair based on a test alone.

The interactive repository pins question IDs, filters missing comic references and rejects incomplete editions. The script and answer order can change without changing IDs. Both readers share questions where their narratives overlap. The result reuses QuizCelebration. Test-only InteractiveQuizSource fixtures can still exercise full engines.

## History

New keys end in `_five_classic` or `_five_v1` after the original story and reading mode key. Legacy unkeyed results are retained as classic_history without guessing a mode. Original variant totals survive reload and backup. Each result keeps its own denominator and the app counts a single best raw contribution per story, preferring the larger denominator on ties. Percentage checks still consider every variant. Existing ten-entry histories use practice for new keys to remain readable by the backup validator. Reviews require stored answers. No attempt reconstructs answers for historic scalar scores.

## Permanent Read and Play content boundary

Read owns its stories, illustrations, narration, reader state, and story assessments. Play owns separate educational datasets, artwork, game sessions and local activity records. Every new Play destination must work for a child with no reading history. Technical components may be reused across the two experiences. Story questions, story-derived facts, story art, narration and completion requirements may not be imported into Play content. Legacy Memory Garden story decks await replacement in their dedicated phase.

The Lanchhana Forest is a review edition. Both `BALNADU_ADVENTURE_REVIEW` and `BALNADU_LANCHHANA_REVIEW` must be true. Owner review of the referenced edition, script copy, and illustrations is required before any production activation.
