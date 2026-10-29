# Balnadu design system

Last source verification: **2026-10-28**. Baseline: Git `8bd154b` plus the existing uncommitted working tree. This is documentation of that tree, not a claim that HEAD alone contains these components. No application change or runtime validation was performed for this analysis.

Evidence labels: **Source** means inspected current implementation; **Test** means an inspected test contract, not a new execution; **Documented** means an existing design brief or report; **Recommended** means future work. Architecture and data ownership are described in [Architecture.md](Architecture.md); engineering constraints are in [Rules.md](Rules.md).

## Identity and scope

**Source:** Balnadu presents Jain educational prose, comics, quizzes and reading progress through warm illustration, rounded display type, quiet page atmospheres and translucent floating controls. The library is a local, localized catalog of eight stories, not a remote content feed: `lib/data/sample_stories.dart — allStories`, `lib/screens/home_screen.dart`, `lib/screens/about_page.dart`.

**Documented intent:** The age range **6–12** is supported by the avatar and Vidyucchora illustration briefs. It is an art-direction target, not verified user research, an enforced age gate or a measured suitability certification. The avatar brief asks for warm, polished 2D artwork, clear circular-safe silhouettes, transparent backgrounds, progressive family identity and no sacred figure collectible. Vidyucchora's source brief asks for a historical Jain setting, culturally specific and respectful Digambara portrayal, readable faces, no graphic violence and no baked-in lettering. Do not generalize that one story's exact art instructions to every asset without checking its own approved content. Evidence: `docs/avatar-art-direction.md — Art brief`; `lib/data/vidyucchora_art_direction.dart — vidyucchora art-direction strings`.

## Theme ownership and exact colors

**Source:** `lib/theme/app_theme.dart — AppColorTheme.palette`, `_ThemeTones`, `AppPalette`, `AppColors` is authoritative. There are eight stable family identities, each with an explicitly authored light/dark pair. `AppThemeService` stores appearance (`light`, `dark`, `system`) separately from color family per profile, resolves system brightness and assigns `AppColors.palette` before publishing reactive changes. Legacy family names are mapped by `AppColorTheme.fromStored`; they are not extra current themes. Evidence: `lib/services/theme_service.dart — _loadActiveProfile`, `_apply`, `setColorTheme`.

The following are exact opaque RGB values from current `_ThemeTones` (the source uses `0xFFRRGGBB`). `Highlight` is the tone named `accent`; `Button` is the stable fill carrying white labels.

| Family | Mode | Background | Surface | Variant | Button | Primary | Secondary | Highlight |
|---|---|---|---|---|---|---|---|---|
| Balnadu Signature | Light | #FFF9F0 | #FFFDF8 | #F5EAD8 | #996300 | #915E00 | #246C60 | #E5A92D |
| Balnadu Signature | Dark | #2B2521 | #3A3029 | #45392F | #996300 | #E4B64F | #8FD6BF | #E4B64F |
| Peacock | Light | #F1FBFC | #FFFFFF | #DCF4F5 | #007570 | #006D69 | #235FC3 | #37BEB8 |
| Peacock | Dark | #203039 | #2B3E48 | #324954 | #007570 | #42D6CF | #A4BEFF | #42D6CF |
| Forest | Light | #F3FBF3 | #FFFFFF | #DFF3E2 | #237B36 | #207334 | #3D703E | #72C95F |
| Forest | Dark | #253128 | #303E32 | #394A3B | #237B36 | #66D17A | #B2DBAC | #66D17A |
| Lotus | Light | #FFF5F9 | #FFFFFF | #FBE2EC | #BA2863 | #AF255E | #29756B | #F47FA8 |
| Lotus | Dark | #342731 | #42333D | #4D3B46 | #BA2863 | #FA91B4 | #78C4B4 | #FA91B4 |
| Mango | Light | #FFF9EA | #FFFFFF | #FFF0C7 | #B55A00 | #A74E00 | #276B75 | #FFB832 |
| Mango | Dark | #302A20 | #403527 | #4C3E2C | #B55A00 | #FF9829 | #93D7DD | #FF9829 |
| Ruby | Light | #FFF4F5 | #FFFFFF | #FCE0E3 | #C8233D | #B81E36 | #945B30 | #EF6173 |
| Ruby | Dark | #30252B | #3F3038 | #493942 | #C8233D | #FF929F | #E6AC72 | #FF929F |
| Amethyst | Light | #F8F5FF | #FFFFFF | #ECE4FF | #7346CF | #6C3CC6 | #A13BC4 | #A77BEE |
| Amethyst | Dark | #2B283B | #383248 | #423B53 | #7346CF | #C3A0FF | #E4ACF4 | #C3A0FF |
| Ocean | Light | #F2F8FF | #FFFFFF | #DFEDFF | #246BD8 | #1D60C6 | #086C72 | #66B5F5 |
| Ocean | Dark | #222E3E | #2E3C4F | #35465B | #246BD8 | #8BBDFF | #8BDFD6 | #8BBDFF |

| Family | Mode | Text | Muted text | Faint text | Highlight text | On highlight |
|---|---|---|---|---|---|---|
| Balnadu Signature | Light | #38251E | #6C5145 | #765D4E | #805500 | #38251E |
| Balnadu Signature | Dark | #FFF0D8 | #E0C5AC | #D5BBA3 | #E4B64F | #17110E |
| Peacock | Light | #12313B | #3F616B | #496A72 | #006762 | #12313B |
| Peacock | Dark | #E8FFFE | #B7DCDD | #A9CED2 | #42D6CF | #07151F |
| Forest | Light | #173822 | #45654D | #4C6450 | #28682C | #173822 |
| Forest | Dark | #ECFBEF | #C6E2CC | #B2CEB8 | #66D17A | #09170F |
| Lotus | Light | #482039 | #765069 | #79576C | #9D2355 | #482039 |
| Lotus | Dark | #FFF0F6 | #F0CCD7 | #E7C3D0 | #FA91B4 | #1B0D17 |
| Mango | Light | #422809 | #70542A | #74572F | #8B4A00 | #422809 |
| Mango | Dark | #FFF3D9 | #EDD2A5 | #DFC08D | #FF9829 | #1A1207 |
| Ruby | Light | #421923 | #71404B | #76505A | #9E1932 | #421923 |
| Ruby | Dark | #FFEDEF | #E8BCC5 | #D7A7B2 | #FF929F | #18090D |
| Amethyst | Light | #31204D | #5F4D75 | #68567E | #6435B1 | #28163D |
| Amethyst | Dark | #F7EEFF | #D9C7EB | #CAB6DE | #C3A0FF | #100C20 |
| Ocean | Light | #142B48 | #415D7A | #4C6380 | #195BAE | #142B48 |
| Ocean | Dark | #ECF5FF | #BDD5EF | #ABC6E4 | #8BBDFF | #07111E |

Reward accents are also explicitly authored in `AppColorTheme.palette`:

| Family | Light reward | Dark reward |
|---|---|---|
| Balnadu Signature | #705393 | #C9B6EE |
| Peacock | #875717 | #F0C58D |
| Forest | #994B2D | #FFBC9B |
| Lotus | #78519A | #D7BAF5 |
| Mango | #9B4434 | #FFB3A4 |
| Ruby | #246D64 | #9ED9D0 |
| Amethyst | #286D69 | #9BDAD3 |
| Ocean | #925125 | #FFC197 |

Semantic aliases preserve existing screens: `cream/background`, `creamCard/surface`, `creamWarm/surfaceVariant`, `maroon` and `saffronDeep` → primary, `softGreen` → secondary, `saffron/gold` → highlight, `ink/inkSoft/inkFaint` → text roles. `onButton` is #FFFFFF. `creamTint` interpolates background→primary at .04; secondary wash mixes from surface at .10 light/.06 dark; highlight washes at .18 light/.08 dark or .10; reward wash at .06; parchment is the family surface and parchmentDeep mixes background→highlight at .08. Signature has a separate decorative brightOrange (#A94837 light/#FFAD98 dark); other families use their highlight. Light shadow tint follows the button; dark shadow is black.

Status tones come from static fallback palettes: light correct #2E6B2B, wrong #8E332D, clay #C0564F, clayTint #F9E0E0; dark correct #8FD79A, wrong #F0A79F, clay #E0857E, clayTint #33201F. The complete `AppPalette.light/dark` objects are compatibility fallbacks for standalone callers/previews, not the sixteen active family palettes above. Fixed comic overlay roles (`ComicInk`) include caption #FDF6E6, bubble #FFFFFF, lettering #3B2A2F and character name #7A2E3D; individual caption renderers also have deliberate fixed art-facing paper/ink values.

**Test scope:** `test/color_theme_test.dart` checks eight distinct identities, migrations and ≥4.5 contrast for selected semantic foregrounds against ten authored surfaces in all sixteen combinations, plus white button labels, highlight labels and reward/supporting labels. These assertions do not establish contrast over every photograph, arbitrary live backdrop or intermediate animated material.

**Documentation discrepancy:** `docs/color-themes.md` retains earlier color values. For example its Signature dark ground #17110E differs from current #2B2521, and many supporting tones differ. Use source and the tables above; do not copy that historical table as current implementation.

## Material system

**Source:** `lib/widgets/glass.dart — GlassSurface` owns clipping, optional backdrop filtering, tinted fill, a sheen, uniform rim, painted top edge and shadow. A `BackdropFilter(ImageFilter.blur)` is constructed only when `blurSigma > 0`. The default zero-blur path is a translucent decorated card; calling every such card a real frosted filter would be inaccurate.

| Material | Current implementation |
|---|---|
| Ordinary `GlassSurface` | Default sigma 0, radius 22; no backdrop filter. Default fill alpha .78 light/.88 dark. |
| Strong fill token | `glassFillStrong` requests alpha .80 light/.88 dark; the light blurred-surface ceiling still applies when used inside a blurred `GlassSurface`. |
| `.chrome` | Sigma 16, default radius 22; independently scrolling content can pass behind. |
| `.overlay` | Sigma 20, default radius 28; transient surface over live content. |
| Blur-positive default fill | `glassFloatingFill`: alpha .32 light/.88 dark. Any authored light blurred fill is capped at .38 by `GlassSurface`; requested alpha is not necessarily painted alpha. Dark authored alpha is retained. |
| Rim/specular | `glassBorder`: primary alpha .13 light, white .13 dark. Floating light rim mixes surface→white specular at .65, alpha .65; dark uses glassBorder. Specular is white .90 light/.24 dark. The sheen/top-edge painter has its own bounded strengths. |
| Standard shadow | Black alpha .055 light/.10 dark, blur 12, offset(0,3). |
| Lifted shadow | Black alpha .09 light/.18 dark, blur 22, offset(0,6). Blurred light surfaces default to standard shadow; blurred dark surfaces default to lifted. |
| Page atmosphere | `GlassPageAtmosphere`: page-ground color plus bounded secondary/reward radial washes and a quiet flower outline; noninteractive. |
| Home navigation | `GlassNavCluster`: own sigma 26, fill alpha .14 light/.22 dark, geometry preserved independently of default glass tokens. |
| Profile centered dialog | `ProfileGlassTones.dialogFill`: alpha .28 light/.50 dark, sigma 14. Barrier black .14 light/.30 dark. |
| Profile card tones | Ordinary .30 light/.50 dark, prominent .44 light/.62 dark; callers choose whether blur is justified. |

Profile dialogs use a single live, clipped glass pane. Home menu morph similarly paints one changing surface and clips its unscaled content. Gradients on the Settings capsule/switch and on Home banner cards are decorative materials; they do not each instantiate backdrop filters. Home banner images use directional scrims, no per-card blur. Evidence: `lib/widgets/profile_glass_dialog.dart`, `lib/widgets/home_utility_menu_route.dart`, `lib/widgets/settings_liquid_glass_controls.dart`, `lib/widgets/home_story_cards.dart — _BannerSurface`.

## Typography and localization

**Source:** `AppFonts` chooses script-appropriate Google Fonts, not Apple's system font. English uses Baloo 2 display/Nunito body; Hindi uses Baloo 2 display/Noto Sans Devanagari body; Kannada uses Baloo Tamma 2 display/Noto Sans Kannada body. Quote text is Lora italic for English and italic body for Hindi/Kannada. The dyslexia preference selects Atkinson Hyperlegible only for Latin/English body paths; it does not replace Kannada/Devanagari with a font lacking those glyphs. Evidence: `lib/theme/app_theme.dart — AppFonts`.

Material3 text-theme sizes largely come from the chosen font text themes; screen-specific sizes are explicit. Display title weights are 700/600, elevated buttons 16/700 with minimum 48×48, card radius 24, dialog 28 and field 16. Floating headers default to 28/700 with line height 1.1 and two-line ellipsis. Reader sizes are a separate preference axis: base 14/18/24, prose adds 2, scene titles 19/24/30; line spacing 1.35/1.66/2.0, prose adds .15; Kannada prose uses a .86 size multiplier. `_proseStyle` uses Baloo 2 at weight 500 for English without the dyslexia preference, and the script-aware body path otherwise. Evidence: `AppTheme.forLocale`, `lib/services/settings_service.dart — ReaderTextSizeMetrics`, `LineSpacingMetrics`; `lib/screens/story_reader_screen.dart — _ProseText`, `_proseStyle`.

`LanguageService.supported` is en_US, hi_IN, kn_IN. Locale is profile-scoped and translations are composed through GetX maps plus per-story sources. Search metadata IDs stay canonical English while labels/content localize. `LanguageToggleButton` and `showLanguageSheet` guard the parent language lock; the service's general `setLanguage` method itself is not an authorization boundary. Evidence: `lib/services/language_service.dart`, `lib/widgets/language_toggle_button.dart`, `lib/screens/search_tab.dart — _filterStories`.

Long titles have distinct policies. `OneLineTitle` uses `FittedBox.scaleDown`; `FloatingPageHeader` optionally balances story-title glyphs across two lines by measuring real text, searching bounded width/size and retaining a final scale-down/ellipsis guard. This can reduce visual text size under large system scaling. `ProfileWordBoundaryText` wraps whole words and scales an overlong word. These are implemented layout safeguards, not proof of unrestricted Dynamic Type support. Test matrices include `test/story_header_balanced_title_test.dart`, `test/home_story_card_localization_test.dart`, `test/profile_liquid_glass_responsive_test.dart`.

**Offline font limitation:** No font files are declared in the real font section of `pubspec.yaml`, and production source does not turn off Google Fonts runtime fetching. Tests/tools often disable fetching and load fonts explicitly. First-run offline custom-font availability is therefore unverified; do not claim a wholly network-independent typography stack. Narration similarly prefers installed local voices but permits network-required voices as fallback. `AudioPlayerService.playAsset` exists, but no current production call site connects it to the Story Reader; the active reader uses `flutter_tts`. Evidence: `pubspec.yaml`; `lib/services/narration_configuration.dart — voiceSelectionFor`; `lib/services/audio_player_service.dart`; `lib/screens/story_reader_screen.dart — _speakCurrentPage`.

## Layout and responsive composition

| Area | Source behavior and owner |
|---|---|
| Shared widths | `ResponsiveLayout`: tablet 700, desktop 1080; `ResponsiveContent` max 960 by default. Screens also use local measured breakpoints, so these are not universal grid rules. |
| Home navigation | At width≥1080 Home uses `NavigationRail`; narrower uses floating `GlassNavCluster` max 520, height 64, gap 12. Destination indices remain Home 0 / Search 1 / Profile 2. Content has intentional underlap padding, not a new bottom page inset. |
| Floating pages | `FloatingPageOverlay` positions independent chrome at top 8, horizontal 18; `FloatingPageHeader` reserves equal 50 dp side lanes plus 10 dp gaps. `contentInset` adapts to scaled title metrics. Back and action do not share an enclosing glass rectangle. |
| Scroll-edge readability | `FloatingHeaderReadabilityFade` is a noninteractive wash. Settings adds its repaint-only `SettingsScrollUnderProtection`: absent at scroll origin, reaches full strength over 16 dp with a 40 dp feather below a bounded opaque band. |
| Search rail | Measures localized title/description with the current TextScaler; shared rail height fits its tallest card. Cover 99×99, content begins at 134 dp, leaving 17 dp after the cover. Card width adapts to available width/large text, not one fixed phone size. |
| All Stories | Entire local library in a vertically separated list, max 560. Entering View All does not inherit the Search filter; returning preserves Search controller state. |
| Profile | Main content max 900, safe areas, overscroll visual effect disabled to stabilize backdrop sampling. Stat cards stack at large type; at available width<310 they use two cards plus a full-width favorite. |
| My Avatar | Content max 900; collection uses 2/3/4 columns at available widths<520/≥520/≥720, gap 12, measured card width, text-sensitive card height 154–219. A clipped scroll viewport begins below floating chrome. |
| Centered Profile dialogs | Default maxWidth 520, maxHeight 84% of safe available space, safe minimum 22 horizontal / 24 vertical, keyboard bottom inset, scrolling long content. Nested badge/create routes retain individual modal ownership. |
| Prose/comic | Prose book max 820 and text max 580; footer reserved outside page gesture area. Comic fits page aspect ratio with bounded zoom/pan and an independently placed magnifier. Comic normalized safe zones are panel-relative. |

Source: `lib/widgets/responsive_layout.dart`, `lib/widgets/floating_page_header.dart`, `lib/widgets/settings_scroll_under_header.dart`, `lib/widgets/profile_glass_dialog.dart`; `lib/screens/home_screen.dart`, `lib/screens/search_tab.dart`, `lib/screens/profile_tab.dart`, `lib/screens/my_avatar_screen.dart`, `lib/screens/story_reader_screen.dart`, `lib/screens/comic_reader_screen.dart`; `lib/widgets/profile_sections.dart`. Inspected tests exercise representative phone/tablet/landscape dimensions; this does not prove every possible size, keyboard or system text scale.

## Interaction and motion

| System | Implemented mechanics | Source and tests |
|---|---|---|
| Shared press | `SpringPressFeedback`: pressedScale .97 for controls and cards; mass 1, press stiffness 900/damping ratio 1, release 500/.78. There is no larger-card-specific spring override. Uses pointer Listener and optional native statesController; existing child remains activation/focus/semantics owner. `transformHitTests:false` preserves hit bounds. Slop, cancel, lifecycle, loading/disabled and ticker suppression return to rest. | `lib/widgets/spring_press_feedback.dart`; `test/spring_press_feedback_test.dart`. |
| Home button→menu morph | One unbounded spring progress, geometry clamped 0..1; rect lerp real trigger→measured expanded rect, radius 25→28. Opening 320/.9, closing 500/.9, mass 1. Retargets from current progress/velocity. Full-sized contents are clipped, not scaled; opacity `(t-.35)/.65`, focus/semantics only late in reveal. Glass material uses the same curve in reverse. | `lib/widgets/home_utility_menu_route.dart — HomeUtilityMenuRoute`, `HomeUtilityMenuTransition`, `_HomeMenuMorphBox`; `test/home_utility_menu_spring_test.dart`, `test/home_morph_glass_continuity_test.dart`. |
| Home dismissal | Outside tap, Close, Back/Escape return the same pane to the original anchor. Navigation receives one result after dismissal; repeated destinations are guarded. A settled viewport resize may remeasure the trigger; mid-flight interruption does not. Structural synchronous popUntil has a dedicated immediate stack-unwind escape. Reduced motion settles endpoints directly. | Same route; `lib/screens/home_screen.dart — _showHomeMenu`. |
| Floating navigation | Separate destination/press/hint controllers. Selection travel 340 ms easeInOutCubic; drag release spring mass 1/stiffness 600/damping 49, normalized velocity bounded ±8. Mouse-only hover, direct drag selection and independent Search action. Home double-tap Search focuses field; double-tap Profile quick-switches. | `lib/widgets/glass_nav_cluster.dart`; `lib/screens/home_screen.dart — HomeController.changeTab`; `test/glass_nav_cluster_test.dart`, `test/glass_nav_drag_test.dart`. |
| Settings capsule | Controlled selectedIndex; position spring mass 1, stiffness `(2π/.3)²`, damping ratio 1, current velocity handoff. One translated capsule, no preference storage in the component. Arrow/Home/End and RTL handled; keyboard selection jumps directly. Palette material tween 160 ms, foreground chosen against actual blend. | `lib/widgets/settings_liquid_glass_controls.dart — SettingsGlassSegmentedControl`; `test/settings_liquid_glass_controls_test.dart`. |
| Settings switch | Native invisible Switch remains input/focus/checked semantics owner in 60×48. Visual track 52×32 and thumb 26, travel 20; press stretches thumb x 1.09 / y .965. Only owner's value commits; cancellation/rejected save returns to that value. Palette tween 160 ms; no added haptic in the paint component. | Same file — `SettingsLiquidGlassSwitch`; controls/integration tests. |
| Profile dialog | One reversible route spring mass 1, open 380/.94, close 480/.94; centered scale .94→1, radius22→28. Material reveals ahead of content. Back/Escape/barrier use same close; reduced motion/accessibleNavigation uses 120 ms opacity-only with no spatial scale. Keyboard padding 180 ms or immediate when reduced. | `lib/widgets/profile_glass_dialog.dart`; `test/profile_glass_dialog_test.dart`, `test/profile_centered_modal_routes_test.dart`. |
| Readers | PageFlipView curl captures page surfaces and supports a reveal fallback; VerticalFlowView coordinates prose edge handoff and discrete page settling. ReaderPageWheel previews do not update the book/progress until intentional selection settles. Comic turn engines are disabled during zoom/magnifier conflicts. | `lib/widgets/page_flip_view.dart`, `lib/widgets/vertical_flow_view.dart`, `lib/widgets/reader_page_wheel.dart`, `lib/widgets/comic_text_magnifier.dart`; reader regression tests. |

These are Flutter controllers/simulations/render objects, not CSS/Framer Motion implementations. The Home morph deliberately interpolates layout geometry to meet its button-to-menu contract; replacing it with uniform scale for a nominal performance rule would change the design. Performance on Android hardware still needs measurement.

## Haptics: current H1–H3 scope

**Source:** `lib/main.dart` registers `BalnaduHapticService` using `SettingsService.appTouchFeedbackEnabled` and `HapticEventMapping.confirmedActions`. The semantic events are selection/light/confirmation/warning; physical signals are only Flutter `selectionClick` and `lightImpact`. The service double-guards native Android, safely no-ops on Web/other platforms, requires foreground and device-local opt-in (default OFF), drops rather than queues busy/rate-limited requests, catches driver failures and invalidates delayed scopes on OFF/background/disposal. Policy: 120 ms minimum spacing, 500 ms status spacing, 2 second token lifetime, 128 token cap, at most one pending driver Future. Eligibility is not hardware-capability proof.

| Stage | Implemented scope |
|---|---|
| H1 foundation | Central service, injectable driver, guarded dispatch and device-only preference. Preference is deliberately not profile-scoped/exported/restored/cloud-tracked. Changing its own toggle causes no demonstration pulse. |
| H2A accepted activation | Home story/continuation actions, All Stories card owner and Story Detail Read Story/Read Comic. Shared card and press widgets do not globally emit. |
| H2B accepted activation/change | Search story/comic/View All/clear/tag owners; selected Settings appearance/text/spacing/voice and opt-in theme/language/reading-style entry points; About actions and FAQ expansion. Guards preserve disabled, no-change and cancelled behavior. This is an allowlist, not all Settings switches/sliders. |
| H3 verified result | Final legacy/interactive quiz result accepted after existing result callback returns; explicit Settings backup restore completes; existing backup validation/import/restore warning branches. `VerifiedHapticOperation` captures one current owner/scope/token, consumes once and never retries. Acceptance is not a guarantee that all asynchronous preference writes are durably stored. |
| Independent page wheel | `lib/widgets/reader_page_wheel.dart — _WheelStripState.onPageChanged` directly issues Android selectionClick when an intentional highlight changes. It is not governed by App Touch Feedback. Preserve this separate existing behavior. |

Evidence: `lib/services/balnadu_haptic_service.dart`, `lib/services/settings_service.dart`; `lib/utils/request_accepted_haptic.dart`, `lib/utils/verified_haptic_operation.dart`; call sites in Home/Search/Story Detail/Settings/About/Quiz; `docs/H3_EVENT_ALLOWLIST.md`; `test/h1_haptic_settings_test.dart`, `test/h2a_haptic_integration_test.dart`, `test/h2b_settings_haptic_test.dart`, `test/h2b_search_about_haptic_test.dart`, `test/h3_haptic_policy_test.dart`, `test/h3_event_owner_test.dart`.

The old H1 service class comment and pre-integration `docs/BALNADU_HAPTIC_FEEDBACK_PLAN.md` describe earlier rollout states. They do not override current H2/H3 call sites. OS/Material tooltip, text-selection, time-picker and notification feedback remain separate; the app's OFF preference is not a global device vibration switch.

## Component catalog and implementation status

| Component | Responsibility | Status / implementation |
|---|---|---|
| `AppPalette`, `AppColors`, `AppFonts`, `AppTheme` | Family/brightness tokens, script fonts, Material defaults | Implemented: `lib/theme/app_theme.dart`. |
| `GlassSurface`, `GlassPageAtmosphere`, `RoundGlassBackButton` | Shared bounded material/page ground/back affordance | Implemented: `lib/widgets/glass.dart`. |
| `FloatingPageHeader`, `FloatingPageOverlay` | Balanced floating chrome and content inset | Implemented: `lib/widgets/floating_page_header.dart`. |
| `SpringPressFeedback` | Visual pointer-down feedback with native control ownership | Implemented: `lib/widgets/spring_press_feedback.dart`. |
| `HomeUtilityMenuAnchor/Route/Transition` | Stable anchor and reversible one-surface morph | Implemented: `lib/widgets/home_utility_menu_route.dart`. |
| `GlassNavCluster` | Floating destinations, drag lens, Search action | Implemented: `lib/widgets/glass_nav_cluster.dart`. |
| `SettingsGlassSegmentedControl`, `SettingsLiquidGlassSwitch` | Controlled local state indication/native input semantics | Implemented: `lib/widgets/settings_liquid_glass_controls.dart`. |
| `ThemePicker`, `LanguageToggleButton`, `showReadingStyleSelector` | Shared preference presentations, with caller-scoped press/haptic opt-ins | Implemented: `lib/widgets/theme_picker.dart`, `lib/widgets/language_toggle_button.dart`, `lib/widgets/reading_style_selector.dart`. Gallery preview brightness is local; choosing a theme applies immediately. Reader-style changes apply on reader reopen. |
| `ProfileGlassTones`, `ProfileGlassDialog` | Profile materials/centered modal route | Implemented: `lib/widgets/profile_glass_dialog.dart`. |
| `ProfileOverview`, `BadgeShelf`, `ProfileFeatureList` | Profile sections bound to existing progress | Implemented: `lib/widgets/profile_sections.dart`. |
| `StoryImage`, Home story cards, `StoryListCard` | Bundled illustration presentation/discovery | Implemented: `lib/widgets/story_image.dart`, `lib/widgets/home_story_cards.dart`, `lib/widgets/story_list_card.dart`. `StoryImage` also accepts HTTP-prefixed URLs; current catalog uses bundled paths. |
| `PageFlipView`, `VerticalFlowView`, `ReaderPageWheel` | Reader engines and independent command surface | Implemented: matching files under `lib/widgets/`. |
| `ComicTextMagnifier`, target/panel/viewing-area registration | Floating text lens, bounded placement and artwork exclusions | Implemented: `lib/widgets/comic_text_magnifier.dart`, `lib/widgets/comic_magnifier_artwork_zones.dart`. |
| `BalnaduMotionLab`, `LabGlass`, `SpringGlassButton`, `ExpandingReadingPill`, `MagneticSelector` | Five standalone preview experiments, local controls/sample actions | **Development-only:** `lib/main_motion_lab.dart` rejects non-debug builds; normal app does not import it. Lab highContrast material and optional haptics are not production-wide features. |
| `AudioPlayerService.playAsset`, `StoryPage.audioPath` | Asset audio abstraction/model field | Present but not connected to active reader narration. Active prose narration is TTS. |
| Universal reduced transparency/high contrast, complete screen-reader/device certification | Cross-app accessibility behavior | **Not established:** see limitations below. Recommended work, not shipped guarantees. |

## Accessibility: implemented mechanisms and limits

**Source/Test:** Native activation is retained beneath press wrappers and Settings switch paint; text controls retain focus/selection. Settings segments have selected/mutually-exclusive semantics and keyboard/RTL handling. Modal routes have barriers and route scopes; Home hides clipped menu semantics/focus until content is visible. The page wheel exposes increment/decrement and committed-page semantics. The magnifier handle is 48 dp, labeled/toggled with semantic activation, while comic overlays retain text semantics. Core springs, Home morph, Profile routes, page-turn engines, wheel, switch/segments and magnifier check system reduced-motion signals (some also accessibleNavigation). Evidence: their source files and associated tests above.

The following remain limitations or require runtime verification; they are not security vulnerabilities:

- **No universal high-contrast/reduced-transparency implementation.** Current production `GlassSurface` does not branch on highContrast; a similar branch exists only in development `LabGlass`. Authored palette contrast tests are narrower than live-background contrast. Settings' material tween chooses a greater worst-case foreground when unlike track/capsule fills cannot all share 4.5 contrast; its midtheme test checks that compromise and selected-capsule contrast rather than claiming every intermediate background meets AA. Evidence: `lib/widgets/settings_liquid_glass_controls.dart — _SegmentGlassMaterial.foreground`; `test/settings_liquid_glass_controls_test.dart — midtheme labels contrast against the actual live glass fills`.
- **Reduced motion is incomplete across the whole app.** FAQ arrow/crossfade 180 ms, prose atmosphere 600/700 ms and Profile streak celebration 720 ms/fill 700 ms use unconditional animation paths in inspected code. Core controls honoring reduced motion does not certify every decorative effect. Evidence: `lib/screens/about_page.dart — _FaqItemState`; `lib/screens/story_reader_screen.dart — _BookStack`, `_ReaderAtmosphere`; `lib/widgets/profile_sections.dart — _StreakAvatarState`.
- **Large text is bounded in some chrome.** Title fitting/scale-down, ellipsis and fixed comic artwork pockets can prioritize geometry over the full requested visual font size. Translation/text-scale tests exercise representative cases, not all custom scaling or assistive settings.
- **Screen-reader completeness is unverified.** TalkBack traversal, focus return across nested dialogs, localized semantic labels (some source labels remain literal English), dynamic content announcements and real touch targets need physical review. `StoryImage` itself does not attach descriptive semantic labels; not every illustrated scene's `sceneDescription` is automatically announced.
- **Haptic feel and device performance are unverified here.** An Android dispatch test is not proof of hardware intensity, system setting behavior, smoothness, thermal behavior or accessibility acceptance.

## Skill guidance and future design guardrails

The installed project skills are design guidance, not proof of compliance and not app dependencies: `.agents/skills/apple-design/SKILL.md` (interruptibility, source anchoring, velocity, materials, accessibility), `.agents/skills/animate/SKILL.md` and `.agents/skills/animate/RECIPES.md` (purpose, shared tokens, symmetric paths), `.agents/skills/emil-design-eng/SKILL.md` (restraint, responsive press, centered modals), `.agents/skills/animation-performance/SKILL.md` (bounded cost and real-device measurement). They primarily describe web techniques; translate principles to the existing Flutter implementation rather than adding web libraries or replacing approved Flutter contracts.

**Existing:** preserve semantic palette roles, script-specific typography, one shared press system, controlled Settings inputs, centered Profile modal ownership, reversible Home geometry and independent reader/magnifier/wheel behavior. **Recommended:** verify all sixteen palettes over live backgrounds, test extreme text and assistive navigation on representative phones/tablets, close remaining reduced-motion/transparency gaps deliberately, and profile blur/layout animation on physical Android before claiming performance. [Rules.md](Rules.md) labels enforceable/current conventions separately from recommendations; [Phases.md](Phases.md) tracks release verification.

## Living Storybook authentication gateway — 29 October 2026

The authentication route now uses the unchanged gold logo and the approved `assets/stories/bahubali/banner.jpg` panorama at its complete 1200:675 aspect ratio. Welcome pairs the story window with a localized invitation, clear account actions and visible guest continuation; widths at least 700 dp use a two-column composition. Charcoal and warm-paper authentication grounds take quiet accents from the active palette; global theme definitions remain unchanged. Login and Create Account share one bounded glass form pane with Google first, readable labeled fields and the existing validation/autofill services. The reset flow remains a centered keyboard-safe dialog. New copy is localized in English, Hindi and Kannada and avoids the former unsupported safety promise.

Implementation: `lib/widgets/auth/auth_gateway.dart`, `lib/screens/auth/auth_screen.dart`, auth components and reset dialog. `AuthGatewayScope` makes the new shared-widget appearance opt-in, preserving Settings account/change-password visuals. The form has one 16-sigma clipped backdrop filter, no individual field filters, a low-alpha tint and a thin rim. Reset uses a 16-sigma bounded filter with 0.16 surface alpha; high contrast uses opaque fill and no blur. The approved SpringPressFeedback builder retains native button activation, cancellation and focus. No new haptic mapping is introduced.

Welcome has one 280 ms introduction controlled by its route owner; returning from a form does not replay it. Opacity and small translations use the installed skill's strong ease-out curve; content transitions are 240 ms. Reduced motion/accessible navigation remove spatial transitions; controls remain immediately usable. Reset scales only from 0.96 with its fade. No looping scene animation, animated blur or per-frame layout is added.

Actual production Flutter screenshots and captured animation frames are in `.codex-review/premium_auth/package/`, including matched baseline captures from isolated HEAD `15bc94d`. Local review fonts are injected only by the capture harness. Keyboard screenshots exercise Flutter with simulated native insets; they do not show an Android OS keyboard. Physical Android visual/TalkBack/performance acceptance remains pending. Full validation and artifact details are recorded in the review package, not inferred from screenshots.


## Account flow and optional setup polish — 29 October 2026

Authentication grounds now use warm espresso and paper, while retaining the active palette and approved Bahubali artwork. Create/Login have a fixed SafeArea header: Back at left, optically centered Balnadu name and the original logo at right. Only the form scrolls. The account-switch action is a full-width secondary button; the guest action has a story icon and remains explicit. Settings changes are limited to its account card: full-width Google and email alternatives with clearer localized copy. The rest of Settings and global theme definitions are untouched.

After explicit successful Google/email sign-in or creation, an optional centered glass setup dialog offers language, notification permission, existing Family Dashboard and About routes. It uses the existing bounded auth glass, natural-height scrolling, 48 dp targets, script-specific language labels and the existing button spring. No wizard or automatic OS permission request is introduced. Notification permission alone leaves reminder settings/schedules unchanged. Parent language locks are honored; Family Dashboard still uses ParentGateScreen. About/dashboard Back returns to setup; Back/barrier/Start exploring dismiss setup without signing out. Restored sessions and password resets do not request setup.

Review captures render production Flutter widgets with synthetic data. The Settings comparison isolates the production account widget in a review host; it does not claim to render the entire Settings page. The before baseline is HEAD 74ec6b4. Physical Android system prompts, actual keyboard, TalkBack and frame-rate acceptance remain device checks.

## Auth and setup refinement — 29 October 2026

The gateway now shares a fixed centered Balnadu header, unchanged logo artwork and a soft outlined glass Back control across welcome, login and creation. Login compacts spacing and groups secondary actions; its authenticated failure state is a centered glass modal instead of an inline panel. Small screens, keyboards and larger text retain scrolling.

Auth-scoped modal material uses one clipped static 16-sigma blur, a denser translucent light gradient and semantic ink; high contrast removes blur. This deliberately differs from thin page chrome over a dark scrim. Profile/Settings glass and global palette definitions are unchanged. Optional setup uses the plain heading “Let’s get Balnadu ready”, language choices, Reading reminders switch, Family Dashboard/info, Start reading and About. English, Hindi and Kannada copy is maintained.
