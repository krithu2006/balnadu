# Color themes

Exactly eight families each have independently authored light and dark palettes.
Appearance (Light / Dark / System) remains a separate per-profile preference.
`lib/theme/app_theme.dart` is the source of truth. Background, surface, elevated
surface variant, foregrounds, primary, secondary, highlights and button fills
are explicit. Tinted glass and paper washes are derived from those authored roles.

## Identities

| Theme | Subtitle | Dominant / supporting accents |
|---|---|---|
| Balnadu Signature | Warm & golden | Gold / terracotta |
| Peacock | Cool & curious | Turquoise / royal blue |
| Forest | Fresh & adventurous | Leaf green / mint |
| Lotus | Gentle & joyful | Rose pink / raspberry |
| Mango | Sunny & playful | Orange / sunny yellow |
| Ruby | Bold & energetic | Ruby red / crimson |
| Amethyst | Magical & imaginative | Violet / magenta-violet |
| Ocean | Bright & adventurous | Cobalt blue / azure |

## Authored palettes

Light grounds are subtly tinted; dark grounds stay calm with theme-coloured
raised surfaces. Text accents may be deeper on light and brighter on dark than
the suggested design values so they also pass AA on elevated/tinted surfaces.
Button fills keep the same hue family at a luminance that supports existing white
labels. Decorative highlights do not substitute for contrast-safe text roles.

| Theme | Mode | Background | Surface | Surface variant | Primary | Secondary | Button |
|---|---|---|---|---|---|---|---|
| Balnadu Signature | Light | #FFF9F0 | #FFFDF8 | #F5EAD8 | #915E00 | #B95136 | #996300 |
| Balnadu Signature | Dark | #17110E | #241915 | #32231D | #E4B64F | #D97855 | #996300 |
| Peacock | Light | #F1FBFC | #FFFFFF | #DCF4F5 | #006D69 | #286BD8 | #007570 |
| Peacock | Dark | #07151F | #0D2230 | #123346 | #42D6CF | #3B8DFF | #007570 |
| Forest | Light | #F3FBF3 | #FFFFFF | #DFF3E2 | #207334 | #148569 | #237B36 |
| Forest | Dark | #09170F | #10261A | #173622 | #66D17A | #29B88A | #237B36 |
| Lotus | Light | #FFF5F9 | #FFFFFF | #FBE2EC | #AF255E | #A92E63 | #BA2863 |
| Lotus | Dark | #1B0D17 | #2B1425 | #3C1C34 | #F276A2 | #D94D86 | #BA2863 |
| Mango | Light | #FFF9EA | #FFFFFF | #FFF0C7 | #A74E00 | #B47700 | #B55A00 |
| Mango | Dark | #1A1207 | #2B1C0A | #3B2810 | #FF9829 | #FFD34E | #B55A00 |
| Ruby | Light | #FFF4F5 | #FFFFFF | #FCE0E3 | #B81E36 | #A91530 | #C8233D |
| Ruby | Dark | #18090D | #290F16 | #3C1520 | #F76978 | #E84B64 | #C8233D |
| Amethyst | Light | #F8F5FF | #FFFFFF | #ECE4FF | #6C3CC6 | #A13BC4 | #7346CF |
| Amethyst | Dark | #100C20 | #1C1633 | #2A2048 | #B184FF | #D16CFF | #7346CF |
| Ocean | Light | #F2F8FF | #FFFFFF | #DFEDFF | #1D60C6 | #087DAF | #246BD8 |
| Ocean | Dark | #07111E | #0D1D32 | #132C49 | #619DFF | #31B7F2 | #246BD8 |

Existing `maroon`/`saffronDeep` aliases use primary; `gold`/`saffron` use the
family's highlight, and `softGreen` uses its supporting accent. This makes
buttons, selection, navigation, icons and reading controls follow the chosen
family without modifying screen layouts. Material primary/onPrimary and the
Done button use the semantic button fill and white foreground. Status colours
and static achievement medal artwork are not recoloured.

## Persisted preferences

| Stored identities | Canonical value |
|---|---|
| signature / Balnadu Signature | signature |
| royal / Royal Blue + Gold / peacock / Peacock | peacock |
| emerald / Emerald + Gold / forest / Forest | forest |
| lotus / Lotus + Deep Green / Lotus | lotus |
| aurora / Aurora / sandalwood / Sandalwood / mango / Mango | mango |
| marigold / Marigold / ruby / Ruby | ruby |
| amethyst / Amethyst | amethyst |
| monsoon / Monsoon / ocean / Ocean | ocean |

AppThemeService uses this direct mapping on profile load, then writes the
canonical name to that profile's settings_color_theme key. Other profiles
migrate when opened. Existing current selections, appearance and the legacy
single-profile import remain intact. Unknown/missing names default to Signature.
No migration chains or loops are needed.

## Picker

The existing bottom sheet, scrolling cards, four swatches, Light/Dark preview,
Selected label and Done button retain their layout. Swatches show background,
elevated surface variant, primary and supporting accent. The selected outline,
check and pill use the candidate palette's primary accent. Pill lettering uses
a contrasting surface/background. Done follows the active selection and actual
app appearance; preview brightness stays local and never writes the saved mode.
Theme subtitles are localized in English, Hindi and Kannada.

## Verification

The contrast matrix requires 4.5:1 for main, secondary, faint, primary-accent
and highlight-text roles against ten page/card/tinted/paper backgrounds, plus
button/highlight label pairs; supporting icons require 3:1. All sixteen palettes
must pass, including the explicitly authored surface variants. Static fallback
AppPalette.light/dark values remain for standalone callers.

Tests verify primary hue families/saturation in both appearances, green Forest
highlights, unique palettes, migration/restart/profile isolation, candidate
selection colours and swatch values, semantic Done styling, and appearance
independence. Existing rendering coverage exercises eight screens × eight themes
× two appearances × three languages (384 combinations), and compact picker
layouts at 1.6× text scale. The Profile scroll regression now uses Mango in place
of retired Aurora.

Run `flutter analyze` and the complete `flutter test` suite. Translucent surfaces
over arbitrary artwork still benefit from real-phone visual review.
