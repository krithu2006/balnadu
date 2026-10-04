# Vidyucchora Shivagupta teaching insertion — 4 October 2026

## Authority and replacement

The authority for this addition is the user's newly supplied Kannada pages 11–12 in chat, accompanying task attachment `C:/Users/jaink/.codex/attachments/bfef4864-1dc0-4916-9045-d81b9236e564/Pasted text.txt`. The teaching source, with normalized paragraph breaks and speaker headings, is preserved in `docs/vidyucchora_shivagupta_source_kn.md`. The original Akarsh Jain source stays in `docs/vidyucchora_source_kn.md` with a supersession note. No generic web doctrine was used. No disagreement between the supplied teaching and task concepts was found; all requested concepts, the one-lakhth comparison and thirty-two punishments are explicitly supplied.

Old page 11 compressed the winter ordeal and a brief adult memory into a general message about passing hardship. Its artwork showed an adult pupil. New page 11 restores the childhood visit with the upadhyaya worshipping Jina while the boy hears Shivagupta on sinful actions, karmic bondage and naraka. New page 12 continues dana, puja, shila, upavasa, shravaka dharma, tapa, punya, svarga/apavarga and the moral path; it then returns to present pain, the one-lakhth comparison, thirty-two ordeals, and resolve through understanding karma, faith and mental restraint. Brief explanatory transitions connect this resolve to later confession; no new event is invented.

## Final sequence and languages

There are **19 source/narrative pages plus one separate Balnadu Moral page = 20 pages** in both modes and all three languages.

- 1–10 unchanged.
- 10: disguise exposed → 11: winter ordeal triggers the childhood teaching → 12: positive teaching and remembered karmic consequences strengthen present resolve → 13: confession to save Yamadanda.
- Old 12–18 become 13–19; old moral 19 becomes 20.
- 17 initiation → 18 Varangayi's trial → 19 steadfast meditation/moksha → 20 the broad moral of truth, repair, forgiveness, restraint and transformation.

Kannada closely follows the supplied text; English and Hindi faithfully adapt it and retain Jain terms with explanation. All unaffected localized content keys were compared against a before snapshot and preserved exactly under their shifted numbers. The whole 1–20 narrative was read for continuity. The moral remains broader than fear of naraka.

## Generated and reused artwork

Four new assets were actually generated using built-in `image_gen.imagegen`, visually reviewed, then exported:

| Page | Mode | Asset | Size |
|---|---|---|---|
| 11 | Story | `assets/stories/vidyucchora/story/story_11.jpg` | 1536 × 864 |
| 12 | Story | `assets/stories/vidyucchora/story/story_12.jpg` | 1536 × 864 |
| 11 | Comic | `assets/stories/vidyucchora/comic/page_11.jpg` | 1024 × 1536 |
| 12 | Comic | `assets/stories/vidyucchora/comic/page_12.jpg` | 1024 × 1536 |

Approved old comics 12–19 were copied exactly to 13–20 without regeneration. Story page 20 retains `moral.png`; thumbnail, banner and hero retain their approved assets. Story pages 1–10 and 13–19 remain text-only. Each comic has exactly two stacked panels and uses Flutter captions/dialogue; present reflection on page 12 is a thought bubble. Existing metadata text pockets keep heads clear; prior special pockets shift with the reused images.

The updated production manifest records all 20 mappings, modes, filenames/paths, source events, characters, visual directions, Jain restrictions, generation status and asset hashes. Page 20's source event is null.

## Visual QA

Shivagupta is an adult Digambara acharya with a smooth shorn head, bare shoulders/body and natural stone concealment; no robe, crown, jewellery, marks or Buddhist iconography. Jina images have smooth heads and calm meditation poses. Child Vidyucchora is clothed and recognizably matches childhood artwork; the adult night figure retains the approved face. Final reviewed faces/heads are unobstructed.

Naraka uses abstract darkness and muted red-brown paths only: no injured or burning bodies, demons, torture, blood or horror. Svarga is serene symbolic light, distinct in text from ultimate apavarga/moksha; no angels, flying bodies or fantasy pleasure palace. Comics return explicitly to the present cold night.

Rejected/revised comic outputs included a duplicate adult royal used as the upadhyaya, figurative naraka background, acharya lap cloth, an oversized Jina/caption collision, and a warm daytime present panel. Final edits corrected these. Both Story outputs were accepted after review.

## Compatibility and validation

Counts, illustrated-page membership, comic overlays, downstream asset paths, completion tests, locale fixtures and review scenes now use the 20-page sequence. Existing readers derive their page count, Jump to Page range and completion index from the arrays; no reader architecture or Reading Options UX changes were needed.

A small `ProgressService` migration uses a profile-scoped local sequence marker. Existing zero-based positions 0–10 retain their event; 11–18 shift once to 12–19. Invalid positions clamp safely. A regression test covers earlier pages, the insertion boundary, ending/moral, invalid indices, idempotence and unaffected other-story positions. No backup/import, Firebase, authentication, badges, Home/Profile/Search or reader-engine code was changed by this task.

- Dart format: completed on all changed Dart files.
- Flutter analyzer: no issues found.
- Full Flutter suite: **741 passed, 120 intentionally skipped, 0 failed**.
- Focused integration tests: **23 passed**.
- Initial visual run: **84 passed**; final page-11/page-12 caption and Story recheck: **24 passed**.
- Required English/Kannada pages 10–13, final meditation 19 and moral 20 reviewed in both modes; Hindi spot checks also reviewed.
- `git diff --check`: clean.

Review output and logs are only in ignored `.codex-review/vidyucchora_shivagupta_insert/`. No commit or push was performed.
