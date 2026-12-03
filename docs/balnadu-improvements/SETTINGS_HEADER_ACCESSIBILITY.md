# Settings header accessibility finding

At 390 × 844 logical pixels, the Settings title and scrolling Appearance label are visually clear at the top of the page. After scrolling the Dyslexia-Friendly Font row into the same view used for Phase 1A, the Appearance label passes behind the floating title. The Settings and Appearance text can compete at this offset.

| Widget-harness condition | Scroll offset | Title vertical bounds | Appearance label vertical bounds |
| --- | ---: | ---: | ---: |
| 160% text | 341.81 dp | 16.00–54.72 dp | 27.51–57.51 dp |
| Standard text with Flutter disableAnimations | 267.88 dp | 59.10–94.10 dp | 67.12–86.12 dp |

The overlap is a pre-existing legibility issue in the scroll-under header. The capture reproduces on the Phase 1A checkpoint `3edf7bf`, and the header and viewport code on that checkpoint matches the Phase 0 source `7da4dba`. The overlay paints the title above the scrolling viewport. The normal title compacts as the page scrolls, while `MediaQuery.disableAnimations` holds the expanded centered title in place. Content can still pass behind either surface. The viewport's pinned transparent clearance is designed to keep revealed keyboard and semantic targets below the controls. TalkBack behavior on a physical device remains unverified.

The review ZIP includes matched top and scrolled frames, and measured geometry, before and after Phase 1B. Header layout was left outside the motion pilot. Track legibility separately and preserve the intentional scroll-under behavior when reviewing a fix.
