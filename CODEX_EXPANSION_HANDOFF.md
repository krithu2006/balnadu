# Phase 10C.2 expansion handoff

Base commit `2202476` was verified on the fetched `feature/banyan-grove-learning` branch. This checkpoint is on `feature/lanchhana-forest-expansion`. Phase 10C.1G was the last owner-reviewed phone checkpoint.

## Region and record model

`grove_regions.dart` reserves six stable region IDs. `GroveRegion` filters the access-filtered catalog, sorts by canonical sequence, shuffles trail choices deterministically and calculates local wide and compact anchors. Portrait anchors come from each record. `BanyanGroveScreen(regionId: ...)` scopes practice, matching, sequence, assessment and the album to those records. The first region remains the default entry. A shared region selector and region art configuration are future work. The synthetic test exercises six regions, 24 records and eight assessment items per region after teaching. It covers the model and anchor calculations. It does not render 24 playable station fixtures.

Add future records with stable IDs, a region ID, canonical sequence, localized names and sentences, clue copy, mechanism prompts, normalized map and trail anchors, emblem dimensions and a recognition hotspot. Add a corresponding station configuration for every record. A missing station configuration is now explicit. Add one four-station region at a time and use the existing station, travel, matching and album widgets.

## Station, travel and artwork

Station configurations control background plates, water shimmer and water flora, stage flora, perch coordinates, shadow placement and opacity, emblem idle policy and guide copy. `StationMechanic` selects the physical affordance. The existing normalized hotspot controls lens clue detection. The lens draws a magnified second view using the same cached asset. The first four illustrations have static geometry. Celestial emblems omit the ground shadow. Additional category-specific presentation and portrait and landscape perch calibration are pending.

Travel currently pans and zooms the two habitat plates during a dissolve. It has no shared landmark plate. Existing skip and return controls remain available. Travel recall requires that the departing record and its distractor have both been taught. The butterfly scales by vertical depth while retaining its original touch area. Its existing flight controller and foliage layers still drive motion and occlusion. The new hibiscus WebP uses the existing spring-driven flora layer. The other flora types still use their baseline art.

Use alpha-preserving WebP, subdued daylight, visible stems and irregular silhouettes for new vegetation. Preserve the existing animal illustrations unless provenance, accuracy or review requires replacement. Keep text live in Flutter. The bull-reference license remains open.

## Progress, localization and approval

The default region retains its original profile and space-scoped preference key. Later regions use a region-qualified suffix and the existing serialized writer. Existing snapshots need no data rewrite for the first region. Tests should cover resumed profiles, cross-region isolation, workspace changes and corrupted data.

The approval gate remains in access.dart. Only the original candidate IDs are available in a build with both private-review flags. Future content requires qualified Digambara Jain review and explicit owner sign-off. Review English, Kannada and Hindi copy and Hindi oblique ordinals with native speakers. Preserve Ahimsa, accessible tap alternatives, independent final assessment, and Read/Play isolation.

## Remaining work and verification

This is a continuation checkpoint. Remaining work includes a shared-landmark travel pass, additional painted flora, guidance and perch calibration, mechanism edge concealment across varied aspect ratios, reduced guided-practice repetition, matching and album polish, region selection and a full non-animal station render. Run the private review on a physical ARM64 Android phone for offline behavior, reduced motion, TalkBack, portrait and landscape gestures, frame timing, jank, image decode and memory. Schedule child gameplay review only after the owner accepts the phone build. Environmental audio was deferred. Use approved original SFX and existing quiet settings if it is introduced later.
