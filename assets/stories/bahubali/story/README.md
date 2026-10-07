The Story Reader uses the numbered `page_XX.jpg` images in this folder only on
its illustrated pages (see `lib/data/bahubali_story.dart`). The historical
art-direction brief below predates the current page numbering and is retained
as reference, not as a file manifest.

## Filenames (exact)

### Chapter 1 — The Kingdom Divided
- `scene_1.jpg` — The Dance That Ended (Neelanjana collapses in the court)
- `scene_2.jpg` — A Father's Farewell (the kingdom divided) — **cover image**
- `scene_3.jpg` — The Wheel That Stopped (the Chakra halts at the palace gate)

### Chapter 2 — Two Brothers, One Choice
- `scene_4.jpg` — The Message to the Brothers (98 princes give up their crowns)
- `scene_5.jpg` — Bahubali's Answer (two armies facing off)

### Chapter 3 — The Three Peaceful Contests
- `scene_6.jpg` — The Staring Contest (Drishti Yuddha)
- `scene_7.jpg` — The Water Fight (Jala Yuddha)
- `scene_8.jpg` — The Wrestling Match (Malla Yuddha)

### Chapter 4 — The Change of Heart
- `scene_9.jpg` — "What Am I Doing?" (Bharata set down gently) — *most
  emotional weight of all 17*
- `scene_10.jpg` — The Chakra That Would Not Strike

### Chapter 5 — The Path to Peace
- `scene_11.jpg` — A Year of Stillness (creepers and anthills)
- `scene_12.jpg` — Step Down from the Elephant (Brahmi and Sundari)
- `scene_13.jpg` — Bharata's Ring

### Chapter 6 — The Giant of Shravanabelagola
- `scene_14.jpg` — Chavundaraya's Search
- `scene_15.jpg` — The Arrow and the Hill
- `scene_16.jpg` — Twelve Years of Carving
- `scene_17.jpg` — The Grandmother's Little Pot

`scene_2.jpg` is also used as the Home-screen cover, so give that one extra
attention — every main character appears in it.

The full art-direction brief for each scene (style prefix, character sheet,
mood) lives on the matching `sceneDescription` in
`lib/data/sample_stories.dart`.

**Note for scenes 11, 12 and 16:** Bahubali as an ascetic is traditionally
depicted unclothed (Digambara). For a children's app, ask for a simple
loincloth, or compose so the vines and creepers cover the figure — say it
explicitly in the prompt.

If you'd rather use `.png`, update the extension in `_bahubaliArt`'s usage in
`lib/data/sample_stories.dart` (all 17 `imagePath` entries plus
`coverImagePath`) to match.

## Dimensions
Aspect ratio **4:3** (matches the illustration area's top ~60% crop). Target
**1200×900px** — sharp on retina phones without being oversized. The image is
displayed with `BoxFit.cover`, so it'll crop gracefully even if not exactly 4:3.

## Format & size
- `.jpg` at ~80–85% quality for painted/illustrated art — much smaller than
  PNG for this kind of content.
- Use `.png` only if a scene needs transparency.
- Keep each file **under ~500KB**. These bundle into the app binary, so
  oversized files cost download size and runtime memory. The reader only keeps
  a few scenes decoded at a time, but 17 oversized files still bloat the APK.

## Fallback
Until a file is dropped in, that scene shows a warm gradient placeholder
with a book icon — the app won't crash or show a broken-image icon. Scenes can
be added one at a time; each one appears as soon as its file exists.
