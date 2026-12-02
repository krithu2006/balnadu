# Padmavathi Mathe of Hombucha artwork

The Kannada Word manuscript in the supplied source folder determines the sequence and ending. The Kannada prose preserves the manuscript's wording, with its paragraphs split at scene boundaries and the moral appended after the ending. English and Hindi follow the same events. The app renders the cover titles, subtitles, captions and dialogue in the active language.

## Covers and prose

- Story cover. `1b.png` cropped to a 3:4 portrait with less foreground floor. Shriyaladevi and the shrine remain visible.
- Comic cover. The separate 2:3 crop of `5D.png` shows Jinadatta carrying the idol out of Mathura. The app places the title and subtitle together at the foot of the cover.
- Prose. The original `1a.png`, `1C.png`, `1F.png`, `4E.png`, `5D.png` and `5G.png` remain byte-for-byte copies in the app. The new prose selections for the council, the Lakki tree, and the two pearls use the corresponding comic illustrations. The new idol and the pond reuse the earlier ImageGen work. Images fill the prose column at their declared aspect ratio.

## Comic panel map

Every page is 1000 × 1500 pixels with two equally tall, full-width panels. Crops and splits retain source proportions. The page art has a narrow drawn divider and no lettering. Each panel has its own normalized text pocket, shared across the three translations. Speech bubbles have a separate direction for the tail.

The correction uses nine source-art crops, five panels from the earlier Codex ImageGen work, and 18 new Codex ImageGen panel compositions. The generation prompts used the source faces and costumes as visual references, requested fully illustrated single-scene panels without lettering, and reserved naturally quiet locations for Flutter's lettering.

| Page | Top | Bottom |
| --- | --- | --- |
| 01 | ImageGen recomposition of `1a.png`, preserving the three people and keeping the pichhi and kamandalu inside the frame | ImageGen recomposition of `1b.png`, her prayer to Padmavathi Mathe |
| 02 | ImageGen crane scene from `1C.png`, with the dream presented as one scene | ImageGen prophecy scene using Siddhantakirti Muni in `1D.png` and `5C.png` as references |
| 03 | `1F.png`, crop around Jinadatta's birth | ImageGen forest meeting from `2.png`, with the marriage promise |
| 04 | ImageGen birth of Maridatta from `2B.png` | `3A.png`, proportionate crop of the king at dinner |
| 05 | `3B.png`, crop of the cook and a covered figure | `3C.png`, crop of the cook confessing to the king |
| 06 | ImageGen lemon signal from `4C.png`, with the symbol inset removed | ImageGen families asking the clerk about the children, based on `3D.png` |
| 07 | ImageGen council scene from `4.png` | ImageGen second queen's accusation based on `4B.png` |
| 08 | `4D.png`, crop of the king giving Jinadatta the lemons | `4E.png`, crop of Maridatta accepting the lemons |
| 09 | ImageGen Maridatta and the cook from `4F.png`, before any harm | ImageGen soldiers receiving the king's order, from `5A.png` |
| 10 | ImageGen forest hermitage from `5C.png`, with the muni's advice | `5D.png`, crop of Jinadatta riding south |
| 11 | Reused ImageGen illustration of the soldiers halting | ImageGen dream setting from `5F.png`, as a single moonlit view |
| 12 | `5G.png`, proportionate crop of the iron turning to gold | Reused ImageGen town view with two Jain basadis |
| 13 | `6A.png`, isolated and cropped close-up of both pearls | ImageGen queen receiving the nose ornament, based on `6A.png` |
| 14 | Close crop of the original idol from the repentance illustration in the bottom panel | Existing ImageGen illustration of Jinadatta asking forgiveness, based on `6B.png` and reused on story Page 15 |
| 15 | Reused ImageGen scene of the well beside the temple | Reused ImageGen installation of the new idol |
| 16 | ImageGen Jinadatta walking beside Muttina Kere at dawn | ImageGen Jinadatta bowing at the pond as the moral closes the story |

`1E.png` is an alternate birth scene. `5B.png` and `5E.png` are alternate pursuit scenes. None is needed in the final edit. The original Downloads artwork remains intact.

## Visual continuity

In the final polish, the pearl reveal and the repentance now share the same depiction of the original shrine. Story Page 15 uses the repentance panel with its comic divider cropped off. The installation scene still shows the separate replacement idol. No new image generation was used for this polish.

| Character | Reference and continuity |
| --- | --- |
| Sakararaya | `1a.png`, `2B.png`, `4D.png`, `5A.png`. Keep the dark moustache and gold crown. Preserve the source's changes from ivory or magenta to blue and gold during the plot. |
| Shriyaladevi | `1a.png`, `1b.png`, `1D.png`, `5C.png`. Keep her facial profile, crown and jewelry. The blue sari for the prophecy and the red sari for prayer and departure follow the source. |
| Prince Jinadatta | `4D.png`, `4E.png`, `5C.png`, `5D.png`. Keep dark curls, youthful profile, and ivory or gold royal dress. The horse is white and carries a red-and-gold saddle. |
| Maridatta | `2B.png`, `4E.png`, `4F.png`. Use the source's blue-and-gold outfit and youthful face for the lemon exchange and kitchen arrival. |
| Second queen | `2.png`, `2B.png`, `3A.png`, `4B.png`. Preserve the source's face, jewelry, and green sari at the accusation. |
| Siddhantakirti Muni | `1a.png`, `1D.png`, `5C.png`. Keep the shaven head, dark green peacock-feather pichhi and handled kamandalu. Foliage screens his lap in regenerated panels. An earlier generated prophecy image used a pale whisk and was rejected. |
| Padmavathi Mathe | `1b.png`, `5G.png`, `6B.png`. Use the supplied bronze shrine, serpent symbolism, ornaments, and small Jina above the deity as the continuity reference. The travel shrine and replacement idol follow their separate source compositions. |
| Jinadatta Raya | `6A.png`, `6B.png`. His adult scenes retain dark hair, a gold crown, and ivory dress with a magenta sash. |
| Jinadatta Raya's queen | `6A.png`. Reuse the green and magenta sari, gold jewelry and hair arrangement in the pearl scene. |
| Royal cook | `3B.png`, `3C.png`, `4C.png`, `4F.png`. Keep the dark moustache, pale wrapped turban and simple work clothes. |
| Royal soldiers | `5A.png`, `5B.png`, `5E.png`. Use period helmets, armor and horses. The soldiers lower their weapons when they halt. |

The iconography review checked the serpent association and relationship to Parshvanatha against Jainpedia, and the lotus seat, miniature Jina, and cock vehicle against the Met's Jain Padmavati sculpture. Historical forms vary. The generated idols and temple buildings are storybook depictions. Their exact correspondence to the consecrated Humcha shrine or its historical architecture remains unverified. [Jainpedia on Padmavati](https://jainpedia.org/article/themes/practices/deities/padmavati/) · [Met collection object](https://www.metmuseum.org/art/collection/search/76744)
