# Settings header accessibility

The Settings overlay paints independent title and Back glass lenses over a transparent, pinned clearance and a scrolling body. The clearance supports focus reveal. The lenses previously relied on blur and a low-alpha tint to separate the foreground. At the reported offsets, glyphs from the body could remain visible behind the title. Flutter disableAnimations froze title geometry at the expanded position but did not change the backing, making the interference especially clear in reduced motion.

| Widget-harness condition | Scroll offset | Before: title vertical bounds | Before: Appearance label vertical bounds |
| --- | ---: | ---: | ---: |
| 160% text, 390 × 844 | 341.81 dp | 16.00–54.72 dp | 27.51–57.51 dp |
| Standard text and disableAnimations, 390 × 844 | 267.88 dp | 59.10–94.10 dp | 67.12–86.12 dp |

Phase 1C gives only Settings a palette-matched backing inside the existing title and Back lenses. It follows the first 26 dp of scroll to opaque coverage, before the body reaches the foreground. The tint, rim and shadow still define the lenses. The backed lenses use no backdrop filter. The surrounding viewport stays live and continues to scroll under the header. Settings still uses the same scroll-linked collapse, and either Flutter accessibility signal keeps the title expanded without a collapse. Narrow title lanes scale the single title line down only as needed to avoid ellipsis. Body text continues to respect the requested scale. The fixed 48 × 48 dp Back target, native navigation and focus-reveal clearance are preserved.

The raster regression tests compare interior title and Back pixels at two scroll offsets with stable header geometry while adjacent pixels continue changing. The 320 dp layout matrix checks Kannada, English and Hindi in both appearances at 100%, 160% and 200%. Widget tests also exercise rapid scroll reversals, keyboard focus reveal and Back activation. The review ZIP contains matched production-widget captures and frame replays. Physical Android TalkBack, contrast in real viewing conditions and frame pacing remain unverified.
