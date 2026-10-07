# Balnadu story asset migration

The canonical story IDs in the existing registry are `bahubali`,
`shravanabelagola`, `parshvanath`, `sukumaraswami`, `chanakya_muni`,
`gajakumara_muni`, `chilataputra`, and `vidyucchora`. No IDs, progress keys,
quiz IDs, backup fields, captions, translations, or artwork bytes were changed.

## Inventory and moves

Before migration, story art was split among `images/stories`, `images/comics`,
`images/story_banners`, `images/story_thumbnails`, and `images/template`.
The so-called templates were live cover and detail images. Parshvanath's comic
directory also used a capital `P`. The complete 134-row old path → new path →
source-reference table is [asset_migration.csv](asset_migration.csv): 133 files
were moved and one obsolete marker was removed. Fifty moves also changed the
basename. The sole deleted tracked item was an
obsolete `.gitkeep` in a directory that now contains art. No duplicate image
bytes were deleted: Gajakumara's repeated pages are existing placeholders,
and the Chilataputra banner intentionally duplicates the global custom avatar
banner while final art is pending.

| Old grouping | New grouping | Mapping detail |
| --- | --- | --- |
| `assets/images/stories/<id>/` | `assets/stories/<id>/story/` | Existing page numbers retained; Chanakya and Gajakumara `thumbnail`/`hero` moved to each story root. |
| `assets/images/comics/<id>/` | `assets/stories/<id>/comic/` | Bahubali `comic_page_0..23.jpeg` became `page_01..24.jpeg`; Parshvanath `comic_page_1..10.jpeg` became `page_01..10.jpeg`. |
| `assets/images/story_banners/` | `assets/stories/<id>/banner.*` | Mapped by the existing Story metadata, including the `parshvanatha` and `sukumara_swami` spellings. |
| `assets/images/story_thumbnails/` | `assets/stories/chilataputra/` | The only thumbnail and its note moved together. |
| `assets/images/template/<id>/` | `assets/stories/<id>/` | `1.*` became `cover.*`; `2.*` became `hero.*` for Bahubali, Shravanabelagola, and Parshvanath. |
| `assets/stories/vidyucchora/story/story_11/12.jpg` | `assets/stories/vidyucchora/story/page_11/12.jpg` | No page 1–10 image files were created. |

`pubspec.yaml` removed 20 obsolete directory entries and added 20 explicit
story directories. Global About, avatar, contributor, and logo assets remain
in their global locations. Audio remains under `assets/audio/stories/bahubali/`.
The checked-in `client/` web bundle was rebuilt from the migrated source;
its 267 generated files now match `build/web` byte for byte. The custom
`client/client-package.json` was preserved. This is a local build only.

## Final `assets/` tree

```text
assets/
  audio/stories/bahubali/                  README only
  images/about/                           1 image
  images/avatar_banners/                  16 images
  images/avatars/                         45 images
  images/contributors/                    3 images
  logo/                                   4 images; launcher/ 2 images
  stories/
    bahubali/                             banner.jpg cover.jpg hero.png; story/ 6; comic/ 24
    shravanabelagola/                     banner.jpg cover.jpg hero.jpg; story/ 6; comic reuses Bahubali 15–24
    parshvanath/                          banner.jpg cover.png hero.png; story/ 9; comic/ 10
    sukumaraswami/                        banner.jpg; story/ 7; comic/ 10
    chanakya_muni/                        banner.jpg hero.jpg thumbnail.jpg; story/ 9; comic/ 11
    gajakumara_muni/                      banner.jpg hero.jpg thumbnail.jpg; story/ 6; comic/ 8
    chilataputra/                         banner.png thumbnail.jpg; story/ pending; comic/ pending
    vidyucchora/                          cover.png moral.png; story/ pages 11–12; comic/ pages 01–20
```

Sukumaraswami deliberately uses its existing illustrated prose page 6 as its
card image. Vidyucchora uses `cover.png` for its card and `moral.png` for its
banner and detail image. No duplicate cover/banner files were created.

## Mapping checks and known art gaps

The existing Story page metadata still determines which prose pages are
illustrated; text-only pages remain text-only. Bahubali comic reader page 1
still uses the old source page 0 image (now `page_01.jpeg`), and its title
card remains reader page 15 (now `page_15.jpeg`). Shravanabelagola retains
the static-cover curl behavior and reuses Bahubali comic pages 15–24.
Vidyucchora prose pages 11 and 12 map to the renamed files, page 20 still
uses `moral.png`, and its comic pages 11 and 12 remain in order.

The asset-integrity test checks registered covers, banners, heroes, prose
images, comic images, exact path casing, stable IDs, and deprecated Dart roots.
Its only allowed missing paths are the five documented Chilataputra prose
illustrations and nine documented Chilataputra comic pages. Chilataputra's
detail hero references the pending prose page 2. These pre-existing gaps
continue to use the app's existing image fallback. Sampled first, middle,
and last comic art, card art, and prose art were visually inspected in a
contact sheet; Gajakumara's neutral placeholder images remain unchanged.

Home, Search, and Detail read the same Story metadata, so their cover and
banner references were updated together. The detail hero for the first three
stories is now explicitly held in their Story metadata. The existing UI
render tests exercise Home, Search, Detail, Story Reader, and Comic Reader.

## Validation

- `flutter pub get`: passed.
- `flutter analyze`: passed with no issues.
- `test/story_asset_integrity_test.dart`: passed (2 tests).
- `git diff --check` and `git diff --cached --check`: passed.
- Full test suite with one worker: 781 passed, 120 skipped, 0 failed. A
  concurrent run left three theme tests unfinished after font-loading errors;
  the theme suite passed alone, and the full serial run passed.
- `flutter build web --release`: passed. Its Wasm dry run noted existing
  `flutter_tts` package interop warnings; the standard web build succeeded.

The untracked `assets.zip` present before migration was left untouched. No
commit or push was made.
