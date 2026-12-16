# BALNADU Liquid Glass design standard

The existing production Flutter UI is the authoritative visual reference for every phase. Extend BALNADU's custom Liquid Glass material while retaining the golden wordmark, palettes, typography, navigation, card structure, categories, Storybook and Comic Book choices, approved Jain art and reader experience.

## Material and layout

- Reuse [glass surfaces](../../lib/widgets/glass.dart), the [glass navigation cluster](../../lib/widgets/glass_nav_cluster.dart), [floating headers](../../lib/widgets/floating_page_header.dart) and [Settings controls](../../lib/widgets/settings_liquid_glass_controls.dart). Use shared palette tokens and existing shader paths where their original rendering context supports them.
- Use translucent fill, a restrained edge highlight, adaptive theme tint and continuous rounded contours. Give floating controls and overlays enough depth to separate them from live content.
- Keep text and icons legible against the actual composited background. Preserve full opacity where needed on story text, sacred illustrations and comic artwork. Keep established card layouts and avoid layering glass solely for decoration.
- Use the existing paint-only glass path on repeated tiles. Reserve clipped blur for a bounded floating surface where the backdrop matters. Keep specular edges and palette tint in lightweight fallbacks. Avoid stacked filters, fullscreen effects, unnecessary shader work, offscreen passes and idle animation. Measure on representative affordable Android devices before making performance claims.

## Motion and access

- Reuse [spring press feedback](../../lib/widgets/spring_press_feedback.dart), existing spring parameters and the [preference-aware haptic service](../../lib/services/balnadu_haptic_service.dart). Compression, release and selection respond to user interruption. One accepted action has one haptic owner.
- Keep geometry, stable touch targets, keyboard focus and screen-reader names available. Show selected, locked and answer states with icons or text in addition to colour. Check large text and all three languages in all light palettes and both Play environments.
- Honor both `disableAnimations` and `accessibleNavigation`. Keep the same actions and a meaningful static state. Retain approved motion and the Phase 3B lotus completion card.
- Apply this treatment to the existing achievement, avatar, quiz and progress surfaces while keeping their workflows and rule ownership.

## Phase 6 notification surfaces

Use existing-brand floating in-app glass banners with bounded material depth, adaptive tint, readable text, consistent icons, spring presentation and dismissal, and a static reduced-motion treatment. Integrate the notification centre with the current navigation. Continue to use supported Android notification styles on OS-owned surfaces.

## Decorative page backgrounds

- Use the existing page atmosphere and palette for sparse lotus petals, botanical vines and temple-inspired geometry. Keep sacred figures, texts and symbols out of repeated ornament.
- Keep patterns static, vector-based and behind content. Start with 4–8% opacity in light themes and 3–7% in dark themes. Judge contrast on the rendered surface. Keep the reading column quiet and exclude the ornament from accessibility semantics and input.
- The Notification Centre pilot uses 7.5% in light themes and 6.5% in dark themes. It reuses the existing glass surfaces and the page atmosphere. The isolated painter caches its reusable paths and adds no filters, shaders or animation.
- Review matched light, dark, large-text, narrow and scrolling captures before extending this treatment. Consider existing empty-state and secondary page backgrounds after review. Keep the Home layout, original artwork and reader surfaces authoritative.
- Phase 7 reuses the approved edge ornament inside the Family Dashboard, parent PIN and recovery surfaces, and profile switcher. Keep the foreground glass backing readable in compact and large-text layouts. The existing header protection applies where a collapsing glass lens overlaps family controls.
- Phase 8A carries the same static ornament into Search, its catalogue, Profile, and Settings. The main strokes use 13% opacity in light palettes and 12% in dark palettes. Inner details are softer. Keep one ornamental treatment per surface, preserve Home's approved art treatment, and leave manuscript and comic artwork clear.
- Let large controls adapt before reducing an accessibility text size. Settings can stack segments, readers can give the title a full-width row and use a compact visible counter with a complete localized semantic label, and the classic quiz can share one scroll area for its question and answers.

## Phase 9A Story Detail

The Bahubali composition guides the shared Story Detail viewport. Allocate remaining safe height after the title, statistics, reading controls and floating navigation. Preserve full text and use natural scrolling for short or accessibility layouts. Use a reviewed bundled portrait where available. Keep landscape art whole on a palette-aware backing when cropping would remove important content. Keep Storybook and Comic Book distinct through localized labels, icons, palette accents and independent resume states.

The static lotus painter varies edge placement, scale and weight by screen. The notification treatment and approved optical header geometry remain the reference for floating chrome. Keep the surrounding area quiet so traditional ornament supports the artwork and controls.

Follow the [BALNADU artwork standard](ARTWORK_STANDARD.md) for story artwork fitted within Liquid Glass surfaces.

## Phase 9C.3 foreground separation

Settings, Family Dashboard and About keep their existing floating geometry.
The lens still samples the underlying page. A graduated translucent tint
under the title and Back icon suppresses lettering at the foreground without
filling the whole lens. Apply the same foreground treatment to the Home
wordmark over passing text while retaining its location and menu motion.
Keep Settings and Family cards on the paint-only path.

### Phase 9C.5: scroll-under visual contract

Settings and Family Dashboard reserve initial header clearance, then allow their content to scroll beneath the fixed title and Back lenses. Their lenses sample the bounded backdrop with blur, a low-opacity theme tint and a small localized readability wash; foreground glyphs retain an opposing halo. The previous Settings test contract required identical pixels within the controls as content moved behind them. That deliberately prevented live background influence. It has been replaced for those cases with checks for changing sampled pixels, stable control geometry, unclipped text and title contrast against the theme surface. The controlled striped-artwork tests separately exercise backdrop sampling across palettes and light/dark modes. This is translucent blur and tint, not optical refraction. Contrast against the theme surface is a baseline, not a guarantee against every possible arbitrary image.

## Floating navigation for Adventure World and future pages

Keep controls fixed in the safe area. Place the scrollable behind them in the same stack. Provide the initial gap inside scrollable content so the first item clears the controls and subsequent items can pass underneath. Keep the entire strip outside the lenses transparent and available for scrolling. Use HomeScrollUnderHeader on Home and FloatingPageOverlay with protectScrollUnder disabled elsewhere. Set underlapOnScroll on FloatingPageScrollView, or place equivalent padding inside a custom scrollable. A fitted game board may use fixed insets while it fits.

Use the shared LiquidNavigationGlass or GlassSurface.chrome on each control with a clipped backdrop filter, restrained theme tint, specular edge and stable text. Keep spring press feedback, one haptic per accepted action and a minimum 48 dp action target. Avoid extra backing layers, permanent clips, opaque protection, full-screen blur and stacked scrims. Verify the same control bounds over contrasting moving images and text in all light palettes and both Play environments.

Apply this contract to new game destinations, collections, achievements and rewards. Preserve approved reader geometry, original Home branding, menu and navigation.

## Phase 10B.3

Home keeps the original gold asset, the Read / Play lens and More in one fixed row. Separate clipped glass surfaces allow underlap without a header strip. Follow horizontal travel continuously, commit once on release, return on cancellation and snap with reduced motion. Keep 48 dp targets and spoken labels when text no longer fits. The bottom navigation remains unchanged.
