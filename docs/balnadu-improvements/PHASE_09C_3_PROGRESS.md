# Phase 9C.3 handoff

## Starting checkpoint

Phase 9C.2 was reproduced from `36635ea6f0fdd213c657719a02b0a8124f09d359`
and committed locally as `03581b48b23f395557dfeacb191361777e12ac68`.
The verified tree is `54ead78fbbdabbbd81b87ba2928c97c3e2f3cbfc`.
The Phase 9C.2 review ZIP, APK and Android coverage are recorded in the
workstation review directory `.balnadu-review`. That phase passed 1,861
regression tests with 333 existing skips and zero failures.

## Stage A · Catalogue cleanup

The active catalogue has ten stories. Gajakumara Muni, Chilataputra and
Sukumaraswami are removed from the catalogue, reader and quiz content, and
bundled artwork. The cleanup removed 37 image files totaling 12,104,691
bytes. The artwork validator regenerated and verified the 270 remaining
image entries.

Historical quiz scores, original denominators, reading totals and earned
rewards still belong to the same profile. Backups retain and validate those
records with the former page bounds. Active readers, history, favourites,
notifications and the Family Dashboard exclude retired stories. The
current quiz approval allowlist remains empty.

Local evidence is under `.codex-review/phase-09c-3/`, including
`removed-assets.json` and the Stage A test logs. The migrated shared tests
retained reader, quiz, notification and history coverage. The focused
retirement, backup, asset and catalogue rerun passed all 24 tests.

## Stage B · Matching and sequencing

Linked cards carry matching numbers and distinct accents. The two-column
board draws short animated connectors only in the gap. Linked numbers stay
visible in the stacked layout and screen readers receive the partner name.
Sequencing shows numbered destinations, and feedback lays out the child's
order and the correct order as illustrated lists. The focused English and
large Kannada interaction tests passed.

## Stage C · Optional games

The flagged quiz introduction and results open replayable picture pairs and
four-piece picture puzzles for selected stories. The boards use bundled
artwork, offer description clues and have no scoring or reward writes.
Memory reveal, shuffle, mismatch recovery, successful matching, puzzle
dragging, tap swaps and completion passed the Flutter interaction harness.

## Stage D · Liquid Glass

The Settings, Family Dashboard and About lenses keep a translucent gradient
behind the foreground. Home uses the same separation beneath the fixed
wordmark. Settings and Family cards still use paint-only glass. Inspected
the actual paired scroll frames. The eight before and eight after capture
tests passed. The protected Home, parent flow, score and Bhaktamara group
passed all 96 tests.

## Stage E · Delivery

Static analysis passed. The complete regression passed 1,817 tests with 333
existing skips and zero failures. The flagged review passed 35 tests and the
final Settings and Search rerun passed 19. The Android review APK contains
270 story images from exactly ten catalogue IDs and weighs 494,399,097 bytes.

The review uses the exact unstaged diff from the Phase 9C.2 checkpoint.
The review ZIP and APK live in `.balnadu-review`. The package records
device coverage separately from the rendered Flutter tests.

## Exact changed files

```text
A	docs/balnadu-improvements/PHASE_09C_3_PROGRESS.md
A	lib/data/learning_games.dart
A	lib/data/retired_story_history.dart
A	lib/screens/learning_game_screen.dart
A	lib/widgets/quiz_connection_board.dart
A	test/interactive_quiz_fixture.dart
A	test/retired_story_history_test.dart
A	tool/phase_09c_3_games_test.dart
A	tool/phase_09c_3_interaction_test.dart
D	assets/stories/chilataputra/banner.png
D	assets/stories/chilataputra/comic/README.md
D	assets/stories/chilataputra/README.md
D	assets/stories/chilataputra/story/README.md
D	assets/stories/chilataputra/thumbnail.jpg
D	assets/stories/gajakumara_muni/banner.jpg
D	assets/stories/gajakumara_muni/comic/page_01.jpg
D	assets/stories/gajakumara_muni/comic/page_02.jpg
D	assets/stories/gajakumara_muni/comic/page_03.jpg
D	assets/stories/gajakumara_muni/comic/page_04.jpg
D	assets/stories/gajakumara_muni/comic/page_05.jpg
D	assets/stories/gajakumara_muni/comic/page_06.jpg
D	assets/stories/gajakumara_muni/comic/page_07.jpg
D	assets/stories/gajakumara_muni/comic/page_08.jpg
D	assets/stories/gajakumara_muni/hero.jpg
D	assets/stories/gajakumara_muni/story/page_01.jpg
D	assets/stories/gajakumara_muni/story/page_02.jpg
D	assets/stories/gajakumara_muni/story/page_03.jpg
D	assets/stories/gajakumara_muni/story/page_05.jpg
D	assets/stories/gajakumara_muni/story/page_07.jpg
D	assets/stories/gajakumara_muni/story/page_09.jpg
D	assets/stories/gajakumara_muni/thumbnail.jpg
D	assets/stories/sukumaraswami/banner.jpg
D	assets/stories/sukumaraswami/comic/page_01.jpg
D	assets/stories/sukumaraswami/comic/page_02.jpg
D	assets/stories/sukumaraswami/comic/page_03.jpg
D	assets/stories/sukumaraswami/comic/page_04.jpg
D	assets/stories/sukumaraswami/comic/page_05.jpg
D	assets/stories/sukumaraswami/comic/page_06.jpg
D	assets/stories/sukumaraswami/comic/page_07.jpg
D	assets/stories/sukumaraswami/comic/page_08.jpg
D	assets/stories/sukumaraswami/comic/page_09.jpg
D	assets/stories/sukumaraswami/comic/page_10.jpg
D	assets/stories/sukumaraswami/comic/README.md
D	assets/stories/sukumaraswami/story/page_02.jpg
D	assets/stories/sukumaraswami/story/page_03.jpg
D	assets/stories/sukumaraswami/story/page_04.jpg
D	assets/stories/sukumaraswami/story/page_06.jpg
D	assets/stories/sukumaraswami/story/page_07.jpg
D	assets/stories/sukumaraswami/story/page_08.jpg
D	assets/stories/sukumaraswami/story/page_10.jpg
D	assets/stories/sukumaraswami/story/README.md
D	lib/data/chilataputra_comic.dart
D	lib/data/chilataputra_story.dart
D	lib/data/chilataputra_translations.dart
D	lib/data/gajakumara_comic.dart
D	lib/data/gajakumara_story.dart
D	lib/data/gajakumara_translations.dart
D	lib/data/sukumaraswami_comic.dart
D	lib/data/sukumaraswami_quiz_data.dart
D	lib/data/sukumaraswami_story.dart
D	lib/data/sukumaraswami_translations.dart
D	test/chilataputra_integration_test.dart
D	test/fixtures/chilataputra_approved_content.json
D	test/fixtures/gajakumara_approved_content.json
D	test/fixtures/sukumaraswami_approved_content.json
D	test/fixtures/sukumaraswami_quizzes.json
D	test/gajakumara_integration_test.dart
D	test/sukumaraswami_integration_test.dart
M	docs/balnadu-improvements/INTERACTIVE_QUIZ_STANDARD.md
M	docs/balnadu-improvements/LIQUID_GLASS.md
M	docs/balnadu-improvements/ROADMAP.md
M	lib/data/comic_catalog.dart
M	lib/data/interactive_quiz_repository.dart
M	lib/data/interactive_quiz_translations.dart
M	lib/data/phase_09c_quiz_content.dart
M	lib/data/sample_stories.dart
M	lib/data/story_artwork_dimensions.dart
M	lib/screens/comic_reader_screen.dart
M	lib/screens/family_dashboard_screen.dart
M	lib/screens/home_screen.dart
M	lib/screens/interactive_quiz_screen.dart
M	lib/screens/quiz_intro_screen.dart
M	lib/screens/settings_screen.dart
M	lib/screens/story_detail_screen.dart
M	lib/services/backup_service.dart
M	lib/services/in_app_notifications.dart
M	lib/services/language_service.dart
M	lib/services/progress_service.dart
M	lib/widgets/glass.dart
M	lib/widgets/reading_access_gate.dart
M	pubspec.yaml
M	test/artwork_fit_test.dart
M	test/h3_event_owner_test.dart
M	test/home_story_card_localization_test.dart
M	test/interactive_quiz_test.dart
M	test/maharakshasa_integration_test.dart
M	test/phase_03b_reader_interactions_test.dart
M	test/phase_06a_inbox_test.dart
M	test/phase_08b_quiz_accessibility_test.dart
M	test/phase_09c_interactive_quiz_test.dart
M	test/search_discover_redesign_test.dart
M	test/settings_theme_refresh_test.dart
M	test/story_asset_integrity_test.dart
M	test/story_banner_card_test.dart
M	test/story_header_balanced_title_test.dart
M	tool/final_search_comic_capture_test.dart
M	tool/floating_header_review_test.dart
M	tool/liquid_top_header_review_test.dart
M	tool/phase_03a_reader_review_test.dart
M	tool/phase_05_review_test.dart
M	tool/phase_08a_rewards_review_test.dart
M	tool/phase_09c_quiz_review_test.dart
```
