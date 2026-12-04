# BALNADU Liquid Glass design standard

The existing production Flutter UI is the authoritative visual reference for every phase. Extend BALNADU's custom Liquid Glass material while retaining the golden wordmark, palettes, typography, navigation, card structure, categories, Storybook and Comic Book choices, approved Jain art and reader experience.

## Material and layout

- Reuse [glass surfaces](../../lib/widgets/glass.dart), the [glass navigation cluster](../../lib/widgets/glass_nav_cluster.dart), [floating headers](../../lib/widgets/floating_page_header.dart) and [Settings controls](../../lib/widgets/settings_liquid_glass_controls.dart). Use shared palette tokens and existing shader paths where their original rendering context supports them.
- Use translucent fill, a restrained edge highlight, adaptive theme tint and continuous rounded contours. Give floating controls and overlays enough depth to separate them from live content.
- Keep text and icons legible against the actual composited background. Preserve full opacity where needed on story text, sacred illustrations and comic artwork. Keep established card layouts and avoid layering glass solely for decoration.
- Use the existing paint-only glass path on repeated tiles. Reserve clipped blur for a bounded floating surface where the backdrop matters. Keep specular edges and palette tint in lightweight fallbacks. Avoid stacked filters, fullscreen effects, unnecessary shader work, offscreen passes and idle animation. Measure on representative affordable Android devices before making performance claims.

## Motion and access

- Reuse [spring press feedback](../../lib/widgets/spring_press_feedback.dart), existing spring parameters and the [preference-aware haptic service](../../lib/services/balnadu_haptic_service.dart). Compression, release and selection respond to user interruption. One accepted action has one haptic owner.
- Keep geometry, stable touch targets, keyboard focus and screen-reader names available. Show selected, locked and answer states with icons or text in addition to colour. Check large text and all three languages in both appearances.
- Honor both `disableAnimations` and `accessibleNavigation`. Keep the same actions and a meaningful static state. Retain approved motion and the Phase 3B lotus completion card.
- Apply this treatment to the existing achievement, avatar, quiz and progress surfaces while keeping their workflows and rule ownership.

## Phase 6 notification surfaces

Use existing-brand floating in-app glass banners with bounded material depth, adaptive tint, readable text, consistent icons, spring presentation and dismissal, and a static reduced-motion treatment. Integrate the notification centre with the current navigation. Continue to use supported Android notification styles on OS-owned surfaces.
