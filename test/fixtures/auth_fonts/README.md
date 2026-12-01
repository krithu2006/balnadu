# Test-only layout and review fonts

Unmodified Baloo 2, Nunito and Lora font binaries copied from the existing local
Flutter review font fixtures. These families are already used by the app.
Their SIL OFL copyright/license notices are included alongside the binaries,
from the official google/fonts repository's ofl/baloo2, ofl/nunito and ofl/lora
directories. They are test-only files and are not added to production assets.

The account layout fixture maps weight/style aliases to the supplied variable
font file, like the existing review harness. It prevents HTTP font fetches in
layout tests; it is not a production font-loading or typographic fidelity test.
The shared fixture also includes the comic display face Bangers and Baloo Tamma
2 used by the review harness, so review tests work from a clean checkout.

Noto Sans Kannada and Noto Sans Devanagari fixtures also exercise the mixed-script language choices in account setup, independently of HTTP. They are unmodified local review fonts; accompanying OFL files come from the corresponding google/fonts ofl directories. These files are test-only and are not declared as production assets.

- https://github.com/google/fonts/tree/main/ofl/notosanskannada
- https://github.com/google/fonts/tree/main/ofl/notosansdevanagari
- https://github.com/google/fonts/tree/main/ofl/bangers
- https://github.com/google/fonts/tree/main/ofl/balootamma2
