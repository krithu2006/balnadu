Drop the 5 Bahubali illustrations directly in this folder — no code changes
needed, the app already points here (see `lib/data/sample_stories.dart`).

## Filenames (exact)
- `scene_1.jpg` — Two royal brothers, palace hall
- `scene_2.jpg` — Armies facing off, elders urging peace
- `scene_3.jpg` — The wrestling match
- `scene_4.jpg` — Bahubali gently setting Bharata down
- `scene_5.jpg` — Meditating in the forest / the statue at Shravanabelagola

If you'd rather use `.png`, update the extension in `_bahubaliArt`'s usage in
`lib/data/sample_stories.dart` (all 5 `imagePath`/`coverImagePath` entries) to
match.

## Dimensions
Aspect ratio **4:3** (matches the illustration area's top ~60% crop). Target
**1200×900px** — sharp on retina phones without being oversized. The image is
displayed with `BoxFit.cover`, so it'll crop gracefully even if not exactly 4:3.

## Format & size
- `.jpg` at ~80–85% quality for painted/illustrated art — much smaller than
  PNG for this kind of content.
- Use `.png` only if a scene needs transparency.
- Keep each file **under ~300–500KB** (resize to a 1600px long edge if a raw
  export comes in larger). These bundle into the app binary and get fully
  decoded in memory when shown, so oversized files cost startup size and
  runtime memory, not just download time.

## Fallback
Until a file is dropped in, that scene shows a warm gradient placeholder
with a book icon — the app won't crash or show a broken-image icon.
