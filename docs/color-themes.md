# Color themes

## Centralization first

The existing `AppPalette` / `AppColors` in `lib/theme/app_theme.dart` already supplied most screens. The first pass moved remaining explicit hexadecimal UI colors into that same file (the `UiPigments` group), preserving their exact values:

- `lib/screens/comic_reader_screen.dart`: stage, header, panels, edge lighting and buttons.
- `lib/screens/search_tab.dart`: image scrims, cover badge and image text.
- `lib/widgets/story_card.dart`: muted accent colors.
- `lib/widgets/daily_quote_card.dart`: quote card gradients.
- `lib/widgets/share_card.dart`: exported artwork gradient.

The first pass passed `flutter analyze` before new palettes were added. Color values were identical by construction; no baseline screenshot comparison was performed, so this is not a claim of visually verified pixel parity. Optical white/black/transparent effects remain fixed. Image scrims, comic speech-bubble lettering, quiz success/error roles, and exported achievement-card art retain contrast-safe fixed colors rather than being indiscriminately recolored.

## Palette values

All values below are opaque sRGB hex. Gold also supplies the glass glow/rim hue. Existing glass blur radii, alpha multipliers, clipping, spacing and shadow geometry remain in place. Dark accents are intentionally lifted for foreground contrast; solid primary buttons keep the unlifted primary seed in both modes and use white text.

| Theme | Mode | Background | Surface | Primary accent | Secondary accent | Gold / glow | Main text | Secondary text |
|---|---|---|---|---|---|---|---|---|
| Balnadu Signature | Light | #FFF8E7 | #FFFCF3 | #0F5C5E | #5B8A56 | #E9AD38 | #172D2A | #495D57 |
| Balnadu Signature | Dark | #091F20 | #133233 | #ADC8C8 | #93B28F | #EEBF64 | #F6F3E9 | #CAD8D2 |
| Emerald + Gold | Light | #F8F6E8 | #FFFDF4 | #075E45 | #527C43 | #E3AF41 | #172D2A | #495D57 |
| Emerald + Gold | Dark | #081F18 | #133529 | #ABC8C0 | #8DA983 | #E9C16B | #F6F3E9 | #CAD8D2 |
| Royal Blue + Gold | Light | #FFFDF5 | #F7F9FF | #2447AB | #506AA3 | #E4B343 | #172D2A | #495D57 |
| Royal Blue + Gold | Dark | #09162F | #142747 | #B5C0E2 | #8C9DC2 | #EAC46C | #F6F3E9 | #CAD8D2 |
| Lotus + Deep Green | Light | #FFF8EF | #FFFCF7 | #245C4A | #D98298 | #C9A227 | #172D2A | #495D57 |
| Lotus + Deep Green | Dark | #0B201A | #19382D | #B5C8C1 | #E6ADBB | #D5B657 | #F6F3E9 | #CAD8D2 |

Light gold text is #795608 (the decorative gold is too bright for small text on cream). Dark gold text equals the lifted gold in the table. Faint text is #58665F / #AFBFB8. Gold-backed Comic Reader controls use #172D2A for their dark-mode icon to avoid white-on-gold contrast loss. Selected navigation fills use the palette's subtle gold-tinted surface roles.

Derived roles use `Color.lerp` in `AppColorTheme.palette`: warm surface = surface→gold seed 6%; page tint = background→primary seed 4%; secondary tint = surface→secondary seed 10%; gold tint = surface→gold seed 18%; soft gold tint = surface→gold seed 10%; deep paper = background→gold seed 8%. The exact source of all roles is `lib/theme/app_theme.dart`; legacy storybook role names remain available alongside semantic background/surface/accent/text/glow aliases.

## Persistence and updates

`AppThemeService.colorTheme` defaults to Signature, stored at `ProfileService.scopedKey('settings_color_theme')`. Missing or unknown stored values fall back to Signature. The existing `settings_theme_mode` remains independent and supports Light, Dark and System. Profile changes reload both choices. The root app observes the resolved palette and updates ThemeData. Major page roots register inherited theme changes so a color change with unchanged brightness repaints their existing page rather than recreating navigation or reader state.

Settings → READING → Theme opens a glass sheet with four named swatch cards and an active checkmark. Selecting applies immediately and leaves the sheet open for comparison; outside tap/back dismisses it. The Theme label is localized in English, Hindi and Kannada; collection names remain the supplied proper names.

## Validation and limitations

`test/color_theme_test.dart` covers:

- 8 screens × 4 palettes × 2 modes × 3 languages = 192 render combinations, at 390×844 logical pixels: Home, Search, Story Detail, Story Reader, Comic Reader, Profile, Settings and Parent Zone (Family Dashboard). This matrix uses the Parshvanath reader/detail content and default profile state.
- Primary, secondary, faint, gold and primary-accent text at ≥4.5:1 on background, surface, warm surface and soft-gold surface; white primary-button text at ≥4.5:1.
- Default choice, per-profile isolation, reload persistence, System brightness changes, picker selection and immediate mounted Settings updates.

Existing Home/Search/Profile/Story Detail/Settings/nav regression suites were also run. No failed core text-role contrast combinations were found. These are automated widget and mathematical contrast checks, not a manual device screenshot audit of every image or reading page. Blur over arbitrary art and font rasterization on devices still need visual review; no blanket claim is made that every possible text/background overlay meets AA.

