# Vidyucchora integration

Story `vidyucchora` is registered as **Vidyucchora / विद्युच्चोर / ವಿದ್ಯುಚ್ಚೋರ**. Each language has exactly 12 approved prose pages and 8 two-panel comic pages. Illustrations occur only on prose pages **02, 07, 10 and 12**. The ending retains “higher state / उच्च गति / ಉನ್ನತ ಗತಿ,” without substituting moksha.

## Files added

- `lib/data/vidyucchora_story.dart`
- `lib/data/vidyucchora_translations.dart`
- `lib/data/vidyucchora_comic.dart`
- `test/fixtures/vidyucchora_approved_content.json`
- `test/vidyucchora_integration_test.dart`
- `test/vidyucchora_visual_review_test.dart`
- `docs/vidyucchora_artwork.json`
- `docs/vidyucchora_integration_report.md`
- The 13 assets listed below.

## Existing files modified

- `lib/data/sample_stories.dart`: append catalog entry and ID lookup.
- `lib/data/sample_quiz.dart`: explicit empty quiz registration.
- `lib/data/search_taxonomy.dart`: character and virtue tags.
- `lib/services/language_service.dart`: translated tag labels.
- `lib/screens/search_tab.dart`: search translated taxonomy labels.
- `lib/screens/comic_reader_screen.dart`: comic registration, existing lettering style, locale-aware title and page-indicator fonts to fix Kannada glyphs.
- `pubspec.yaml`: declare three asset directories.
- `test/story_banner_card_test.dart`: new localized catalog entry/banner; preserve explicit existing-story assertion.
- `test/search_discover_redesign_test.dart`: approved captions and content-driven card-height/scroll checks for the expanded catalog.
- `test/sukumaraswami_integration_test.dart`: append the new ID in the catalog expectation.

## Generated production artwork

Every image was genuinely generated with the built-in image tool and individually inspected. Final files are RGB JPEGs, exported at quality 92. Where generation returned another resolution, the whole image was resized without cropping. No placeholder, composited substitute, baked lettering, logo or watermark remains. Complete prompts, generation filenames, dimensions and SHA-256 hashes are recorded in `vidyucchora_artwork.json`.

All paths below are relative to `assets/stories/vidyucchora/`.

| Path | Actual dimensions | Format | Acceptance |
|---|---:|---|---|
| `thumbnail.jpg` | 1024 × 1536 | JPEG | First generation |
| `story/story_02.jpg` | 1536 × 864 | JPEG | First generation |
| `story/story_07.jpg` | 1536 × 1152 | JPEG | First generation |
| `story/story_10.jpg` | 1536 × 1152 | JPEG | First generation |
| `story/story_12.jpg` | 1536 × 864 | JPEG | First generation |
| `comic/page_01.jpg` | 1024 × 1536 | JPEG | Regenerated for caption clearance |
| `comic/page_02.jpg` | 1024 × 1536 | JPEG | First generation |
| `comic/page_03.jpg` | 1024 × 1536 | JPEG | Regenerated for departing guards, modest framing, caption clearance and divider placement |
| `comic/page_04.jpg` | 1024 × 1536 | JPEG | Regenerated for dialogue/caption clearance |
| `comic/page_05.jpg` | 1024 × 1536 | JPEG | First generation |
| `comic/page_06.jpg` | 1024 × 1536 | JPEG | First generation |
| `comic/page_07.jpg` | 1024 × 1536 | JPEG | First generation |
| `comic/page_08.jpg` | 1024 × 1536 | JPEG | First generation |

The thumbnail established Vidyucchora's character reference, story 02 established Jayandhara, and story 10 established the king. These references guided subsequent generations. One intermediate comic 03 output was rejected by the generation service; the accepted replacement uses safer upper-body framing and is the production asset.

Visual inspection of the standalone images and rendered readers checked Jayandhara and post-diksha Vidyucchora as adult Digambara munis: unclothed, dignified, nonsexual, modestly seated or cropped, without unwanted robes or exposed genitals. The sacred image has a smooth natural head without Buddhist ushnisha/topknot; no identifying emblem or named Tirthankara was introduced. The shrine remains unidentified.

## Readers, discovery and overlays

The integration reuses `Story`, `StoryPage`, `ComicPage.twoPanels`, `ComicPanel`, `SpeechBubble` and panel-local `ComicOverlayZone` data. Each language has **10 captions + 4 dialogue bubbles**, overlaid by Flutter on the 8 comic images. Safe zones were adjusted against actual artwork and reader captures. At 320 logical pixels, all overlays and zoom interactions pass in EN/HI/KN and light/dark modes, without layout exceptions. Existing page-flip and vertical-flow engines are unchanged. Both entry points and language changes preserving the current page are tested.

Vidyucchora appears through the generic catalog in Home, All Stories, Search/Discover, character filters and virtue filters. Queries match translated titles and translated virtue labels. The portrait thumbnail is used for cover/detail; story 07 supplies the wide discovery banner. The approved longer caption increases the existing content-sized discovery rail height.

## Progress and quiz behavior

Generic story/comic resume positions, reading-time accounting, guest workspace and signed-in account isolation/snapshot sync are reused. Focused tests exercise guest → account A → account B → guest → account A, restoring the appropriate positions and reading time. No authentication or cloud schema code changed. These are automated repository/mock checks, not a live backend account test.

Existing prose finish behavior clears the resume position and invokes the finish callback. Existing comic finish additionally increments comic completion and records the comic language. Profile reading-time and comic statistics therefore use their existing generic paths.

`quizForStory('vidyucchora')` explicitly returns an empty list for both variants, avoiding the default Bahubali fallback. Both readers return to the previous route on finishing, using their existing empty-quiz branch. No questions, scores or quiz history are fabricated. **Existing limitation:** prose completion records and story-language completion badges are quiz-result driven; this story does not earn those records while it has no approved quiz. No new persistence model was added.

## Validation and review

- `flutter pub get`: passed.
- `flutter analyze`: passed, no issues.
- Focused integration tests: 21 passed.
- Visual review: 40 opt-in widget captures passed; the six Kannada captures were repeated successfully after the locale-font fix.
- `flutter test`: 632 passed, 74 skipped, 0 failed (706 total).
- `git diff --check`: passed.
- `flutter build apk --debug`: passed; output `build/app/outputs/flutter-apk/app-debug.apk`. Gradle reported future Built-in Kotlin compatibility warnings for firebase_auth, firebase_core, flutter_timezone and flutter_tts; they did not block this build.

The full suite normally skips opt-in visual capture suites. The new visual suite is enabled using `VIDYUCCHORA_REVIEW_DIR`, `POLISH_FONT_DIR` and `POLISH_ICON_FONT` dart defines. Local captures and the review gallery are in `.codex-renders/vidyucchora/index.html`; they are ignored QA outputs, not app assets.

Diff review found no existing artwork overwrite, existing-story content edit, duplicate ID, missing new asset, auth/cloud architecture change or page-flip/curl modification. Content fixtures check the approved prose and overlays in all three languages. JPEG tests decode all 13 files and verify declared bundle paths and dimensions.

No Android device or emulator was available; hardware rendering, touch and live TTS remain unverified. Widget captures are not a substitute for a physical-device run. No commit was created and nothing was pushed.
