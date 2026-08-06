Drop the 14 Bahubali **comic pages** directly in this folder — no code changes
needed, the app already points here (see `lib/data/sample_comic.dart`).

These are separate from the Story Reader's art in
`assets/images/stories/bahubali/`. That folder holds 17 single-scene
illustrations for the prose reader; this one holds full comic pages.

## Filenames (exact)

`comic_page_1.png` … `comic_page_14.png` — **PNG, not JPG.**

| Page | Chapter | Beats on the page (top → middle → bottom) |
| --- | --- | --- |
| 1 | 1 — The Kingdom Divided | Neelanjana dances → she goes still → the king cannot look away |
| 2 | 1 | Rishabhadeva's choice → he becomes a monk → the kingdom divided |
| 3 | 1 | The Chakra conquers → six campaigns → it stops at his own gate |
| 4 | 2 — Two Brothers, One Choice | The ministers explain → "bow or war" → 98 brothers give up their crowns |
| 5 | 2 | One brother refuses → Bahubali's answer → two armies gather |
| 6 | 3 — The Three Peaceful Contests | Ministers intervene → the staring contest → Bharata blinks |
| 7 | 3 | The water fight → Bharata yields → wrestling begins |
| 8 | 4 — The Change of Heart | Bahubali lifts Bharata → held overhead → he stops |
| 9 | 4 | He sets Bharata down → the Chakra is hurled → it will not strike |
| 10 | 5 — The Path to Peace | Bahubali walks away → he meditates alone → a year, vines and anthills |
| 11 | 5 | Brahmi and Sundari → wisdom arrives → Bharata's ring |
| 12 | 6 — The Giant of Shravanabelagola | Kalaladevi's wish → the search → arriving at Shravanabelagola |
| 13 | 6 | The shared dream → the arrow strikes Vindhyagiri → twelve years of carving |
| 14 | 6 | The statue finished → the milk stops at the waist → the little pot |

Chapters break on page boundaries (3 / 2 / 2 / 2 / 2 / 3 pages) so the
reader's chapter gate has somewhere to fire. Keep that grouping if you
re-cut the pages.

## Page layout — this part matters

Each image must contain **three panels stacked vertically** (top, middle,
bottom) with black gutters between them, like a printed comic page. The app
overlays each panel's captions and speech bubbles onto the matching third of
the image, so a page whose panels aren't roughly equal thirds will put text on
the wrong panel.

- Three panels of **equal height**, stacked top to bottom.
- Black gutters between them (and a black border around the page) are part of
  the art, not drawn by the app.
- **Leave breathing room in the corners of each panel.** The app puts a
  caption box in one corner of a panel and a speech bubble in the opposite
  vertical half — keep faces and key action out of those corners. Which corner
  each page uses is set per panel in `lib/data/sample_comic.dart`
  (`captionAnchor` and each bubble's `position`); move a caption there if the
  art needs the other side.

## Dimensions

Aspect ratio **2:3** portrait (e.g. **1024×1536px**). The app pins the page to
that ratio and letterboxes it — it never crops, because cropping would slide
the panels out from under their captions. If your generator outputs a
different ratio, change the single `comicPageAspectRatio` constant in
`lib/models/comic_page.dart` and the zones re-align.

## Format & size

- `.png`, as generated.
- Keep each file **under ~1MB** — 14 pages bundle into the app binary, so
  oversized files cost download size and runtime memory.

## Art style

The current Story Reader art is painterly; for these pages ask for a real
comic look, or the captions and bubbles will sit oddly on top of it:

> comic book page, three panels stacked vertically with thick black borders
> and white gutters, bold black ink outlines, flat cel-shaded coloring, graphic
> novel style (not painterly, not photorealistic), simplified cartoon
> proportions, flat dramatic lighting, clear open space in the corners of each
> panel for caption boxes

Generate one page at a time — asking for several pages in a single image tends
to come back as storyboard stills rather than a comic page.

## Fallback

Until a file is dropped in, that page shows a three-panel placeholder (three
tinted blocks with black gutters, labelled PANEL 1/2/3) so caption and bubble
placement can be checked before the real art exists. Pages can be added one at
a time; each appears as soon as its file is there.
