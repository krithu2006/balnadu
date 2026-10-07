The 24 Bahubali comic pages live here. The reader maps source page 0 to
`page_01.jpeg` and source page 23 to `page_24.jpeg` (see
`lib/data/sample_comic.dart`). Shravanabelagola reuses pages 15–24.

These are separate from the Story Reader's art in
`assets/stories/bahubali/story/`. That folder holds 17 single-scene
illustrations for the prose reader; this one holds full comic pages.

## Filenames (exact)

`page_01.jpeg` … `page_24.jpeg`

**`.jpeg`, spelled out — not `.jpg`.** Flutter resolves asset paths by exact
string match, so a file saved as `page_11.jpg` will not be found and
that page will silently fall back to the placeholder. If you'd rather use
`.jpg`, rename every file *and* change the one extension in
`bahubaliComicPages()` in `lib/data/sample_comic.dart` — the two have to agree.

Each page holds three consecutive panels from
`bahubali_comic_final_prompts.md` — page N carries panels 3N-2, 3N-1, 3N.

| Page | Panels | Chapter | Beats on the page (top → middle → bottom) |
| --- | --- | --- | --- |
| 1 | 1–3 | 1 — The Kingdom Divided | Neelanjana dances → she collapses → the king rises in silence |
| 2 | 4–6 | 1 | He removes his crown → the kingdom divided over a map → he leaves with Brahmi and Sundari |
| 3 | 7–9 | 1 | The brothers grow up → the Chakra appears in the armoury → conquest after conquest |
| 4 | 10–12 | 2 — Two Brothers, One Choice | The Chakra stops at the gate → the ministers explain → Bharata dictates his ultimatum |
| 5 | 13–15 | 2 | 98 princes lay down their crowns → they join their father → Bahubali reads the scroll |
| 6 | 16–18 | 3 — The Three Peaceful Contests | Two armies face off → the ministers confer → terms are set |
| 7 | 19–21 | 3 | The staring contest → Bharata blinks → the water fight begins |
| 8 | 22–24 | 3 | Bharata goes under → wrestling, evenly matched → Bahubali gains the upper hand |
| 9 | 25–27 | 4 — The Change of Heart | Bharata held overhead → Bahubali's realisation → he sets him down gently |
| 10 | 28–30 | 4 | The Chakra is hurled → it circles harmlessly → Bharata kneels and apologises |
| 11 | 31–33 | 5 — The Path to Peace | He walks into the forest → meditation begins → a year on, vines and anthills |
| 12 | 34–36 | 5 | Rishabhanatha's vision → the sisters speak → the elephant dissolves |
| 13 | 37–39 | 6 — The Giant of Shravanabelagola | Bharata's ring → Kalaladevi hears the story → the arrow strikes Vindhyagiri |
| 14 | 40–42 | 6 | Twelve years of carving → the milk stops at the waist → it reaches his feet |

**Chapters follow the panels, not an even split.** The 42 panels don't divide
evenly along the story's six chapters, so each page takes the chapter most of
its three panels belong to: pages 1–3, 4–5, 6–8, 9–10, 11–12, 13–14. The
reader's chapter gate fires between pages, so this grouping is what makes the
gate land in the right places. Keep it if you re-cut the pages.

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

- `.jpeg` at ~80–85% quality. Good for this kind of full-colour painted art,
  and far smaller than PNG for the same page.
- Keep each file **under ~1MB** — 14 pages bundle into the app binary, so
  oversized files cost download size and runtime memory. The current pages sit
  at roughly 600–750KB each, which is comfortably inside that.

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
