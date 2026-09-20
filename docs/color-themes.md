# Color themes

Eight theme families each have an authored light and dark palette. Appearance
(Light / Dark / System) remains an independent, per-profile preference.
`lib/theme/app_theme.dart` is the source of truth. `_ThemeTones` names each role;
foregrounds and button fills are explicit, with no blanket whitening formula.

## Palette identities

- **Balnadu Signature — Warm & golden:** sandalwood cream, maroon, saffron gold;
  cocoa surfaces in dark mode.
- **Peacock — Cool & curious:** blue paper or indigo, royal blue and turquoise.
- **Forest — Calm & earthy:** sage paper or leafy green, terracotta/peach accents.
- **Lotus — Soft & sunny:** blush paper, dusty pink and soft plum, with berry/plum dark surfaces.
- **Ruby — Bold & graceful:** warm ivory or black-red, with garnet, crimson and rose.
- **Amethyst — Magical & thoughtful:** lavender paper or jewel plum, with violet and lilac details.
- **Aurora — Bright & imaginative:** luminous aqua or blue-black, with cyan, teal and indigo-violet.
- **Monsoon — Quiet & refreshing:** misty blue-grey or rain-cloud slate with calm cyan.

| Theme | Mode | Background | Surface | Main text | Button fill | Highlight |
|---|---|---|---|---|---|---|
| Balnadu Signature | Light | #FFF6E5 | #FFFCF5 | #38251E | #813E32 | #E8AC35 |
| Balnadu Signature | Dark | #281B16 | #3B2921 | #FFF0D8 | #914838 | #F4C45E |
| Peacock | Light | #EDF3FF | #F8FAFF | #192B50 | #3346A0 | #087F83 |
| Peacock | Dark | #141F46 | #22325C | #EEF3FF | #4054B4 | #64DDD0 |
| Forest | Light | #EEF4E7 | #F9FCF3 | #223C2D | #286047 | #B95132 |
| Forest | Dark | #172D24 | #284236 | #F0F5E6 | #32664C | #FFB38A |
| Lotus | Light | #FFF1F4 | #FFFAFB | #482A3B | #874A6A | #F0A2A8 |
| Lotus | Dark | #38202F | #503044 | #FFF0ED | #814260 | #FFC0B9 |
| Ruby | Light | #FFF5F5 | #FFFBFA | #421923 | #8F263D | #F0A6A6 |
| Ruby | Dark | #180F13 | #29151D | #FFEDEF | #8F263D | #FFD2CF |
| Amethyst | Light | #F4EEFF | #FCF9FF | #31204D | #67409B | #8A5BD5 |
| Amethyst | Dark | #1E1630 | #302246 | #F7EEFF | #6D43A5 | #B889FF |
| Aurora | Light | #EDFBFA | #FBFEFF | #102F3A | #146A73 | #57CFCB |
| Aurora | Dark | #09151B | #10252D | #E8FFFE | #12646D | #9BEAE3 |
| Monsoon | Light | #EAF1F4 | #F7FAFC | #20343F | #315D73 | #39778A |
| Monsoon | Dark | #17242B | #253740 | #EAF4F7 | #315F75 | #6EC6D0 |

White labels sit on every primary button. Small colored text uses dedicated
contrast-safe foregrounds rather than decorative highlights. Surface washes
remain derived: warm 6% highlight, subtle highlight 10%, stronger highlight 18%,
secondary wash 10%; page tint 4% primary foreground and paper depth 8% highlight.
Legacy role getters (`gold`, `maroon`, `cream`, etc.) resolve to the selected
family so existing screens change throughout. `gold` now means the family's
highlight, including turquoise, peach, and terracotta. Material primary/onPrimary
and secondary/onSecondary pairs are explicit. Legacy static AppPalette.light/dark
remain standalone fallbacks; the running app uses AppColorTheme.palette.
Quiz success/error colors and artwork pigments keep their separate meanings.

## Saved preference migration

| Previously stored identity | Replacement / canonical stored value |
|---|---|
| signature / Balnadu Signature | Balnadu Signature / signature |
| emerald / Emerald + Gold | Forest / forest |
| royal / Royal Blue + Gold | Peacock / peacock |
| lotus / Lotus + Deep Green | Lotus / lotus |
| ruby / Ruby | Ruby / ruby |
| marigold / Marigold | Ruby / ruby |
| amethyst / Amethyst | Amethyst / amethyst |
| aurora / Aurora | Aurora / aurora |
| sandalwood / Sandalwood | Aurora / aurora |
| monsoon / Monsoon | Monsoon / monsoon |

AppThemeService resolves aliases on profile load and writes the canonical value
to that profile's `settings_color_theme` key. Other profiles migrate when loaded;
brightness is untouched. First-time conversion from single-profile storage also
copies `settings_color_theme`. Missing/unknown values fall back to Signature.
Tests exercise both retired identities, every current enum value, canonical
persistence after restart, profile isolation, and the earlier single-profile
storage path.

## Preview gallery

Settings opens ThemePicker as a scrollable sheet. Wide layouts use two columns;
phones and enlarged text use one. Each compact opaque preview shows its name,
mood, and four equal swatches: background, surface, highlight, and button.
The swatches have accessibility labels and borders so nearby creams and whites
remain distinguishable. Glass translucency cannot blend candidate palettes into
the active theme.

A selected preview has a thick primary-colored outline, filled check circle,
Selected badge, and mutually exclusive selected accessibility semantics. The
entire compact preview is one selection target; it contains no nested story,
button, or progress-bar mock-up.
Selection applies immediately without closing the sheet; Done dismisses it.
Light/Dark preview controls are local state initialized from resolved appearance
and never change the saved appearance preference. Header and controls scroll with
the gallery so large text cannot squeeze the options out of the viewport; Done
stays reachable. Copy is localized in English, Hindi and Kannada.

## Contrast and validation

Contrast uses sRGB relative luminance: `(lighter + .05) / (darker + .05)`.
Automated checks require **4.5:1 even for button labels**. They cover main,
secondary, faint, primary-accent and highlight-text foregrounds on page, card,
warm card, both highlight washes, secondary/violet washes, page tint, and both
paper surfaces. Preview icon contrast is checked at 3:1. All sixteen authored
light/dark palettes pass this matrix.

`test/color_theme_test.dart` checks these pairs using Flutter's
`Color.computeLuminance`, highlight labels, preview icon contrast at 3:1, Material
button pairs, migration, persistence and mounted updates. Its rendering matrix
covers 8 screens × 8 themes × 2 modes × 3 languages (384 combinations).
`test/theme_picker_test.dart` checks accurate preview fills, exactly four swatches
per compact card, absence of the former mock-up controls, appearance isolation,
selection semantics, immediate apply/Done, two columns, and 320px layouts at 1.6×
text scale in all three languages and both modes.

These checks cover the specified solid and tinted palette roles. Artwork and
translucent overlays over arbitrary images require their own contextual review.

Run `flutter analyze` and the full `flutter test` suite after palette changes;
the focused tests are intentionally part of the same project-wide gate.
