# Color themes

Eight theme families each have an authored light and dark palette. Appearance
(Light / Dark / System) remains an independent, per-profile preference.
`lib/theme/app_theme.dart` is the source of truth. `_ThemeTones` names each role;
foregrounds and button fills are explicit, with no blanket whitening formula.

## Palette identities

- **Balnadu Signature — Warm & golden:** sandalwood cream, maroon, saffron gold;
  cocoa surfaces in dark mode.
- **Peacock — Cool & curious:** blue paper or indigo, turquoise and lavender.
- **Forest — Calm & earthy:** sage paper or leafy green, terracotta/peach accents.
- **Lotus — Soft & sunny:** peach cream and rose, with berry/plum dark surfaces.
- **Marigold — Bright & festive:** sunny yellow, burnt saffron, and a deep ochre night palette.
- **Amethyst — Magical & thoughtful:** lavender paper or jewel plum, with rose-pink details.
- **Sandalwood — Earthy & gentle:** quiet tan and clay with muted olive warmth.
- **Monsoon — Quiet & refreshing:** misty blue-grey or rain-cloud slate with calm cyan.

| Theme | Mode | Background | Surface | Main text | Button fill | Highlight |
|---|---|---|---|---|---|---|
| Balnadu Signature | Light | #FFF6E5 | #FFFCF5 | #38251E | #813E32 | #E8AC35 |
| Balnadu Signature | Dark | #281B16 | #3B2921 | #FFF0D8 | #914838 | #F4C45E |
| Peacock | Light | #EDF3FF | #F8FAFF | #192B50 | #3346A0 | #087F83 |
| Peacock | Dark | #141F46 | #22325C | #EEF3FF | #4054B4 | #64DDD0 |
| Forest | Light | #EEF4E7 | #F9FCF3 | #223C2D | #286047 | #B95132 |
| Forest | Dark | #172D24 | #284236 | #F0F5E6 | #32664C | #FFB38A |
| Lotus | Light | #FFF0E8 | #FFFAF5 | #4A2B32 | #A44754 | #B54824 |
| Lotus | Dark | #38202F | #503044 | #FFF0ED | #A44754 | #FFB59E |
| Marigold | Light | #FFF4CC | #FFFBEB | #3C2A13 | #A4430A | #E98B00 |
| Marigold | Dark | #2A1C0B | #443015 | #FFF0CA | #A5410D | #FF9E2D |
| Amethyst | Light | #F4EEFF | #FCF9FF | #31204D | #67409B | #8A5BD5 |
| Amethyst | Dark | #1E1630 | #302246 | #F7EEFF | #6D43A5 | #B889FF |
| Sandalwood | Light | #F3E6D2 | #FFF8EC | #433329 | #8B4935 | #AF5734 |
| Sandalwood | Dark | #241C17 | #382B23 | #F8EADB | #8D4936 | #F19A6B |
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
| marigold / Marigold | Marigold / marigold |
| amethyst / Amethyst | Amethyst / amethyst |
| sandalwood / Sandalwood | Sandalwood / sandalwood |
| monsoon / Monsoon | Monsoon / monsoon |

AppThemeService resolves aliases on profile load and writes the canonical value
to that profile's `settings_color_theme` key. Other profiles migrate when loaded;
brightness is untouched. First-time conversion from single-profile storage also
copies `settings_color_theme`. Missing/unknown values fall back to Signature.
Tests exercise every old enum value, canonical persistence after restart,
profile isolation, and the earlier single-profile storage path.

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

Ratios below use sRGB relative luminance: `(lighter + .05) / (darker + .05)`.
AA is checked at **4.5:1 even for button labels**. The final column is the lowest
ratio across main, secondary, faint, primary-accent and highlight-text foregrounds
on page, card, warm card, both highlight washes, secondary/violet washes, page tint,
and both paper surfaces. It includes stricter combinations than background alone.

| Theme | Mode | Main text / page | Main text / card | White / button | Lowest tested text pair |
|---|---|---|---|---|---|
| Balnadu Signature | Light | 13.48:1 | 14.12:1 | 7.87:1 | 5.20:1 |
| Balnadu Signature | Dark | 14.86:1 | 12.27:1 | 6.59:1 | 4.75:1 |
| Peacock | Light | 12.55:1 | 13.38:1 | 8.32:1 | 4.53:1 |
| Peacock | Dark | 14.38:1 | 11.26:1 | 6.68:1 | 4.51:1 |
| Forest | Light | 10.69:1 | 11.55:1 | 7.36:1 | 4.79:1 |
| Forest | Dark | 13.16:1 | 9.83:1 | 6.69:1 | 4.50:1 |
| Lotus | Light | 11.22:1 | 12.03:1 | 5.82:1 | 4.84:1 |
| Lotus | Dark | 13.38:1 | 10.25:1 | 5.82:1 | 4.52:1 |
| Marigold | Light | 12.44:1 | 13.21:1 | 6.20:1 | 5.50:1 |
| Marigold | Dark | 14.63:1 | 11.06:1 | 6.25:1 | 5.16:1 |
| Amethyst | Light | 12.82:1 | 13.94:1 | 7.54:1 | 4.99:1 |
| Amethyst | Dark | 15.36:1 | 12.91:1 | 7.01:1 | 5.69:1 |
| Sandalwood | Light | 9.78:1 | 11.40:1 | 6.77:1 | 4.52:1 |
| Sandalwood | Dark | 14.19:1 | 11.56:1 | 6.69:1 | 4.74:1 |
| Monsoon | Light | 11.32:1 | 12.33:1 | 7.13:1 | 4.69:1 |
| Monsoon | Dark | 14.19:1 | 11.05:1 | 6.94:1 | 4.87:1 |

The darker Lotus light accent-text role and adjusted faint text/highlight text
in several variants keep tinted-card combinations above AA without changing
the approved core backgrounds or button fills.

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

Validation for this redesign: `flutter analyze` reported no issues; the expanded
full `flutter test` suite passed all 129 tests.
