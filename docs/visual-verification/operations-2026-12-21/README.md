# Operational screens — 2026-12-21

These 24 images are font-loaded Flutter widget renders using a clearly fictional
test repository. They are **not** browser screenshots, seeded pharmacy records or
evidence of exact Figma animation parity. The deployed runtime uses Supabase;
these local test fixtures are never injected into production.

Structure reference: the supplied Figma site. Material/palette reference: the
owner's attached pharmaceutical Light/Dark images. Existing
[17-screen before/after evidence](../glass-2026-12-20/README.md) remains available.
This batch replaces the real account runtime's former summary with a connected
dashboard/POS/orders/reports/alerts/settings experience using the same glass system.

| Screen | Desktop 1440×900 | Tablet 768×1024 | Mobile 390×844 |
| --- | --- | --- | --- |
| Dashboard light EN | [Render](dashboard-1440-en-light.png) | [Render](dashboard-768-en-light.png) | [Render](dashboard-390-en-light.png) |
| Dashboard dark EN | [Render](dashboard-1440-en-dark.png) | [Render](dashboard-768-en-dark.png) | [Render](dashboard-390-en-dark.png) |
| Dashboard light AR | [Render](dashboard-1440-ar-light.png) | [Render](dashboard-768-ar-light.png) | [Render](dashboard-390-ar-light.png) |
| Dashboard dark AR | [Render](dashboard-1440-ar-dark.png) | [Render](dashboard-768-ar-dark.png) | [Render](dashboard-390-ar-dark.png) |
| POS light EN | [Render](pos-1440-en-light.png) | [Render](pos-768-en-light.png) | [Render](pos-390-en-light.png) |
| POS dark EN | [Render](pos-1440-en-dark.png) | [Render](pos-768-en-dark.png) | [Render](pos-390-en-dark.png) |
| POS light AR | [Render](pos-1440-ar-light.png) | [Render](pos-768-ar-light.png) | [Render](pos-390-ar-light.png) |
| POS dark AR | [Render](pos-1440-ar-dark.png) | [Render](pos-768-ar-dark.png) | [Render](pos-390-ar-dark.png) |

Visual review: representative desktop dark dashboard and mobile Arabic light POS
were inspected for readable glass surfaces, peripheral artwork, spacing, prices
and five-destination mobile navigation. Both themes/languages and all viewports
pass layout tests without exceptions. Additional desktop/mobile settings save/
retry and mobile basket-to-labelled-receipt interactions pass. Unknown response
retries preserve identity; price changes require explicit re-confirmation.

The standalone POS test exposed a missing-section NavigationBar assertion; fixed
by a bounded fallback and using four primary routes plus More in the live shell.
The failing test was rerun successfully and the full 135-test suite passes.
Debug banners are removed from these test captures. Existing functional tests
retain RTL, drawers/highlights, reduced motion and keyboard/native semantics.

Pending: direct same-viewport Figma/live-browser comparison, real screen recordings,
exact duration/easing acceptance and hardware frame profiling. Native pipe and
browser access hosts are unavailable; web tools cannot retrieve the supplied
Figma/app page. Windows executable needs host symlink support; iOS needs macOS.
No universal visual or motion completion is claimed from tests/builds alone.
