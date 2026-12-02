# Namokara Mantra Mahime artwork

## Visual continuity

The five supplied PNGs are the visual reference. The fourth and fifth files are byte-identical. Preserve the source images in Downloads and keep the supplied depictions wherever the composition matches the comic.

| Character or subject | Continuity reference |
| --- | --- |
| Ramachandra | `1.png`, leftmost visitor. Gold clothing and tall headdress. |
| Lakshmana | `1.png`, second visitor. Green drape and tall headdress. |
| Vibhishana | `1.png`, third visitor. Gold crown, purple drape and dark moustache. |
| Sakalabhushana Kevali | `1.png`, shaven head and seated under the tree, with flowers naturally screening his lap. |
| Bhatrubhaya | The manuscript names him as Shridatta's husband. The reference does not unambiguously depict him as a separate character. |
| Shridatta | `3.png`, yellow-gold sari and jewelry in the royal birth scene. |
| Padmaruchi Shreshthi | `2.png` and `4.png`, pale wrapped turban, cream clothing with a purple and gold drape, dark moustache. |
| Vrishabhadhwaja | `3.png`, child with Shridatta and adult on the elephant. `4.png` shows the adult king with a gold crown, dark moustache and purple and gold drape. |
| Sugriva | Named in the manuscript. The supplied artwork gives no clear standalone depiction, so the closing art distinguishes his later birth through a separate royal figure. |
| Two bulls | `2.png`, one pale and one russet. The pale bull lies down as Padmaruchi recites the mantra. |
| Temple attendant | `4.png`, upright at the right of the temple scene and behind Padmaruchi in court, with a pale turban and cream clothing. |

## Covers and illustrations

| Bundled artwork | Source |
| --- | --- |
| `story_cover.jpg` | 3:4 portrait crop of the retouched lower panel of `2.png`, framing Padmaruchi’s act of compassion and the bull’s head. |
| `comic_cover.jpg` | 2:3 portrait crop from the upper panel of `1.png`, framing Kevali Bhagavan and Vibhishana in the garden. |
| `banner.jpg` | 3:2 crop of the retouched recitation scene. This also supplies the story detail artwork. |
| `story/garden.jpg` | Upper panel of `1.png`. |
| `story/bulls.jpg` | Upper panel of `2.png`. |
| `story/birth.jpg` | Upper panel of `3.png`, showing Shridatta with her child and his growth. |
| `story/elephant.jpg` | Lower panel of the new comic page 03. |
| `story/temple.jpg` | Lower panel of the new comic page 04. |
| `story/recognition.jpg` | Upper panel of `4.png`. |
| `story/honour.jpg` | Upper panel of the new comic page 06. |

All prose crops are 3:2 and exclude the original panel borders. The conclusion and the manuscript’s moral share a text-only story page. Both cover titles and subtitles are rendered by Flutter.

## Comic panels

| Narrative page | Top | Bottom | Source and format |
| --- | --- | --- | --- |
| 01 | Ramachandra, Lakshmana and Vibhishana visit and worship Sakalabhushana Kevali and hear his discourse | Vibhishana asks about Sugriva | `1.png`, byte-for-byte, 1024 × 1536 |
| 02 | Shreshthapura and the two bulls | Padmaruchi recites the mantra into the fallen bull’s ear | Original top from `2.png` and ImageGen-retouched lower panel with the red scrape removed, composed at 1000 × 1500 |
| 03 | Birth to Queen Shridatta and the passage to kingship | On the elephant, Vrishabhadhwaja faints and remembers his earlier birth | ImageGen based on `3.png` and `4.png`, cropped and composed at 1000 × 1500 |
| 04 | The revived king returns home and commissions the temple | The king stations an attendant by the two stone figures | ImageGen based on `2.png`, `3.png` and `4.png`, cropped and composed at 1000 × 1500 |
| 05 | Padmaruchi recognizes the figures | The attendant brings him before the king and he explains what he did | `4.png`, byte-for-byte, 1024 × 1536. `5.png` has the same SHA-256 and is represented by that copy. |
| 06 | Vrishabhadhwaja reveals his earlier birth and honours Padmaruchi | The later celestial and human births | ImageGen based on `3.png` and `4.png`, cropped and composed at 1000 × 1500 |
| 07 | The later birth as King Sugriva | Return to the garden for the manuscript’s moral | ImageGen based on `1.png`, `3.png` and `4.png`, cropped and composed at 1000 × 1500 |

The source elephant panel has a thought inset. The new elephant panel shows the fainting episode as a single scene, and Flutter narration describes Jatismarana. Original `3.png` is represented by its birth illustration in prose mode. In the new art, the court at Sugriva’s birth and the celestial garden are illustrative interpretations. The manuscript gives no visual descriptions for these settings or a separate portrait of Bhatrubhaya. The bull retouch carries the original composition, poses and palette with small differences in painted details.

### Built-in ImageGen prompt brief

The five generated or retouched compositions followed the source painting style, faces, costumes, warm gold palette and Jain architecture. Each prompt specified two equal full-bleed panels, one fine central divider, no embedded lettering or insets, and an upper area of sky or architecture for Flutter text. The prompts specified Shridatta with her newborn and the fainting king on the elephant for page 03, the temple commission and attendant with stone figures for page 04, the gift of clothes and ornaments and a peaceful celestial birth for page 06, and Sugriva in distinct green-and-gold dress and the return to the garden for page 07. The garden prompt required natural foliage to screen Kevali Bhagavan’s lap. The retouch prompt requested removal of only the pale bull’s red scrape and preservation of the merchant, bull and environment.

## Translation verification

The Kannada prose was extracted from the nonempty paragraphs in `NAMOKARA MANTRA STORY.docx`. The eight prose sections preserve all eleven source paragraphs in order, including the moral heading. The English and Hindi prose were compared section by section against those paragraphs. The comic condenses wording while keeping the same acts and chronology. It ends with the same localized moral as the story mode.

| Prose section | Verified in Kannada, English and Hindi |
| --- | --- |
| 1 | Ramachandra, Lakshmana and Vibhishana visit, worship and hear the discourse. Vibhishana requests the story of Sugriva, who is dear to Ramachandra. |
| 2 | Bhatrubhaya rules Shreshthapura. Shridatta is his queen. Padmaruchi sees the fighting bulls on his way home after visiting the Jina. One collapses. |
| 3 | Padmaruchi recites the mantra to the dying bull, which is reborn as Shridatta’s son Vrishabhadhwaja and later becomes king. |
| 4 | At the place where the bull died, the king faints on an elephant, experiences Jatismarana, recovers and returns home. |
| 5 | The king builds a Jain temple to find the reciter and stations an attendant beside the two representations. |
| 6 | Padmaruchi visits and recognizes the scene. The attendant brings him to the king, who asks why he was startled. Padmaruchi recalls reciting the mantra to the bull. |
| 7 | The king reveals that he was the bull and honours Padmaruchi with clothes and ornaments. |
| 8 | Celestial and human births precede the birth as Sugriva. The original question about liberation closes the story. |

The spelling `ಭತ್ರುಭಾಯ` is retained in Kannada, with `Bhatrubhaya` in English as requested and `भत्रुभाय` in Hindi. The manuscript alternates between calling the temple representations figures and pictures. The corresponding translations use “figures” and “मूर्तियाँ” because the earlier description identifies them as sculpted forms. Kannada preserves both source terms.

## Integration files

New files are the 17 images listed in the two artwork tables, this record, and the following Dart files.

- `lib/data/namokara_mantra_mahime_story.dart`
- `lib/data/namokara_mantra_mahime_translations.dart`
- `lib/data/namokara_mantra_mahime_lettering.dart`
- `test/namokara_mantra_mahime_integration_test.dart`
- `tool/namokara_reader_review_test.dart`

Modified files register the story, add its Search aliases, bundle assets, or extend the catalog fixtures.

- `lib/data/sample_stories.dart`, `lib/data/sample_quiz.dart`, `lib/data/search_taxonomy.dart` and `pubspec.yaml`
- `lib/screens/search_tab.dart`, `lib/screens/story_reader_screen.dart` and `lib/screens/comic_reader_screen.dart`
- `test/search_discover_redesign_test.dart`, `test/story_asset_integrity_test.dart`, `test/story_banner_card_test.dart` and `test/sukumaraswami_integration_test.dart`

The shared reader screens select the existing long-title layout for this story. At 320 dp the default comic header truncated the English title. The prose reader uses the same scroll indicator as Hombucha to show when a longer section continues below the viewport. Both changes are scoped to the new story ID.

## Review captures

The capture harness renders the production Flutter readers with bundled artwork and the repository’s existing review font fixtures. It visits all prose and comic pages at 320, 360, 390 and 430 dp, plus 768 dp tablet and 1280 dp desktop widths. It saves both covers and all seven narrative comic pages for every language and width, and every narrative prose page at 390 dp. The contact sheets are in the local `.codex-review/namokara_mantra_mahime/contact-sheets/` directory.

- Flutter analysis reported zero issues. The combined integration, reader regression and visual capture run passed 89 tests. Ten existing optional Home capture tests were skipped according to their opt-in setting.
- The running Flutter web app was checked as a guest. Home opened the new detail page, Search found the English title through the full alias and the Kannada title through “Navkar,” both readers opened and turned pages, and the language controls updated the on-page title and text. Native Android and iOS rendering were outside this verification run.
- The Git whitespace check passed. The Kannada prose comparison matched all 11 manuscript paragraphs exactly, and the original comic PNG copies matched their source SHA-256 hashes.
