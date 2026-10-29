# Account layout test fonts

Unmodified Baloo 2, Nunito and Lora font binaries copied from the existing local
Flutter review font fixtures. These families are already used by the app.
Their SIL OFL copyright/license notices are included alongside the binaries,
from the official google/fonts repository's ofl/baloo2, ofl/nunito and ofl/lora
directories. They are test-only files and are not added to production assets.

The account layout fixture maps weight/style aliases to the supplied variable
font file, like the existing review harness. It prevents HTTP font fetches in
layout tests; it is not a production font-loading or typographic fidelity test.
Actual redesigned UI screenshots use the separate local review font harness.
