# PharmaSuite pharmaceutical glass design system

## Current interaction refinement — 2026-12-23

Semantic outlined icons replace unrelated decorative pictures globally. Glass
materials, backgrounds, emblem, contrast and shared motion tokens are preserved.
`PharmaSalesChart` renders a smooth non-overshooting curve, gradient fill, dashed
axes and bundled application typography. Mouse/touch/keyboard selection moves
the marker and actual nearest-day amount together in both axes (100ms ease-out).
`PharmaAnimatedNumber` animates presentation from integer source values (650ms
ease-out); financial calculations remain exact server/decimal arithmetic.
Reduced-motion settings make both transitions immediate. No permanent animation
loop or extra animation engine was introduced.

Settings embeds location statistics and the existing add-location form instead
of repeating five sidebar routes. Explicit foreground GPS selection, editable
coordinates and radius/named-area delivery preferences use protected settings RPCs.
Coverage settings do not claim that customer delivery checkout is complete.
See [latest evidence](visual-verification/refinement-2026-12-23/README.md).

Earlier dated implementation notes below describe historical versions.

2026-12-21/22: dashboard metrics now stay two per row on phones/mobile web;
three-row previews navigate to complete searchable, filtered server-paged lists.
All application-owned icons share `PharmaIcon`: local licensed 3dicons artwork
and dimensional precision controls. See [icon system](PHARMA_3D_ICONS.md) and
[compact-screen evidence](visual-verification/compact-2026-12-21/README.md).

2026-12-21: the real account runtime now uses connected dashboard/chart, POS,
orders/receipts, alerts/reports and owner settings through the same shared system.
See [operational verification](visual-verification/operations-2026-12-21/README.md)
and [database scenario provenance](PHARMACY_DEMO_SCENARIOS.md). Earlier unavailable
financial panels in the isolated preview remain historical; the live workspace
uses actual Supabase projections and explicitly separates training revenue.

Owner-approved references: the two Light/Dark pharmacy artwork/dashboard images
attached on 2026-12-20. These supersede the previous flat green/near-black palette.
The existing PharmaSuite emblem, data, permissions and workflows are preserved.

## Implementation and coverage

`lib/app/pharma_design.dart` defines the interpolated `PharmaVisuals` ThemeExtension,
root `PharmaBackground`, `PharmaGlassCard`, `PharmaGlassSidebar`,
`PharmaGlassAppBar`, `PharmaGlassDialog`, `PharmaGlassButton`, `PharmaGlassInput`
and `PharmaGlassTable`. `greencare_theme.dart` binds the extension to ColorScheme,
native card/input/button/dialog/navigation/table themes and bundled typography.
`pharma_motion_tokens.dart` is the shared motion/accessibility authority.

Both real `AccountRuntimeApp` and the existing management/customer preview roots
use the same background, frame and ThemeData. Shared cards, buttons and form
inputs are adopted across all existing presentation modules. Native Material
widgets stay inside the wrappers, retaining focus, semantics, validators,
controllers and business callbacks. Sidebar/top bars are frosted; dialogs blur
their backdrop once; invoice data has a stronger surface for readability.
Existing inventory/table-like views are custom rows/cards rather than DataTable;
the dense glass surface and native DataTableTheme cover those conventions without
rewriting their data flows. No private-data or authorization bypass is introduced.

All seventeen existing preview destinations receive the identity: Dashboard, POS,
Orders, Inventory, Smart Shelves, Product Catalog, Stock Alerts, Suppliers, Reports,
Staff, Settings, Shop, Categories, Favorites, Cart, My Orders and Profile. Real
account login/security, admin provisioning, staff provisioning and the new safe
customer view use the same system. Existing unavailable financial/report features
remain unavailable; no example reference values were invented to fill them.

## Palette and materials

| Role | Light | Dark |
| --- | --- | --- |
| Base atmosphere | pearl/ice blue, soft lavender and mint | slate/graphite blue with emerald illumination |
| Canvas fallback | `#E5EEF5` | `#38576D` |
| Glass fill | `#F9FDFF` at 66% | `#294C60` at 70% |
| Dense financial/dialog fill | `#F5FAFE` at 89% | `#28485D` at 93% |
| Main text | `#142F3B` | `#F2F9FF` |
| Secondary text | `#415E70` | `#D0E0EA` |
| Main action | emerald `#007D63`, white label | same accessible emerald action |

Values live only in the design system/theme. Glass uses subtle pale borders,
18px cards, soft bounded shadows and separate sidebar/input/dense surface roles.
The desktop app frame has 24px insets; tablet uses 8px; mobile remains full bleed
so overlay menus cannot be clipped. The Navigator receives the actual inner
viewport size. High-contrast mode makes glass opaque and removes backdrop blur.
Checked normal text/control contrast pairs meet 4.5:1; this is not a complete
third-party accessibility certification or a guarantee for arbitrary user images.

## Artwork and asset provenance

Generated with the built-in image tool using only the owner's two images as
visual references. No catalog product identity, clinical claim or price is
encoded in this decorative imagery. Artwork is excluded from accessibility
semantics and ignores pointer input. Files:

- `assets/backgrounds/pharma-light.png`, 1536×1024, approximately 1.6 MB.
- `assets/backgrounds/pharma-dark.png`, 1536×1024, approximately 1.8 MB.

Original generated files remain preserved outside the project; project copies
are committed. The exact generation specifications are below. Logo v2 remains
separate and unchanged by this glass batch; see `PHARMASUITE_BRAND.md`.

**Light prompt:**

> Create ONE finished full-bleed LIGHT MODE pharmaceutical application background inspired very closely by the LIGHT half of the first attached reference and the LIGHT dashboard environment in the second reference. Background artwork ONLY: absolutely no user interface, no text, no logo, no labels, no split-screen, no frame or rounded corners. A premium photorealistic 3D still life with large clear glass capsule lower right, translucent white-tablet bottle at the far right edge, clear vial with silver cap at lower left, white round scored tablets along the bottom, a softly focused blister pack clipped at upper left, glass pipette clipped at upper right, delicate translucent molecular models at the side edges. Spacious quiet center for readable dashboard content, at least 65% of the center free of distinct objects. Airy pale slate blue, milky ice blue, pearl white, very soft lavender at upper left and mint/emerald illumination at lower right. Multiple graceful translucent silk/glass ribbons sweep diagonally upward from lower left toward right. Realistic frosted glass, subtle optical reflections, diffuse studio lighting, soft shadows; sophisticated pharmaceutical editorial quality matching the supplied composition. Keep objects at periphery, recognizably visible but subdued under glass UI. Landscape 3:2 aspect ratio at highest available resolution. Opaque background; no transparency.

**Dark prompt:**

> Create ONE finished full-bleed DARK MODE pharmaceutical application background inspired very closely by the DARK half of the first attached reference and the DARK dashboard environment in the second reference. Background artwork ONLY: absolutely no user interface, no text, no logo, no labels, no split-screen, no frame or rounded corners. A premium photorealistic 3D still life with large clear glass capsule lower right, translucent white-tablet bottle at the far right edge, clear vial with silver cap at lower left, white round scored tablets along the bottom, a softly focused blister pack clipped at upper left, glass pipette clipped at upper right, delicate translucent molecular models at the side edges. Spacious quiet center for readable dashboard content, at least 65% of the center free of distinct objects. Rich luminous SLATE BLUE and graphite-blue base, muted steel-blue/lavender light at upper left and sophisticated emerald/teal glow at lower right. It must not be black or uniformly dark green. Multiple graceful translucent silk/glass ribbons sweep diagonally upward from lower left toward right. Realistic frosted glass, cool glass reflections, diffused cinematic studio lighting, soft shadows; premium pharmacy editorial quality matching the supplied composition. Keep objects at periphery, recognizably visible but subdued under glass UI. Landscape 3:2 aspect ratio at highest available resolution. Opaque background; no transparency.

## Animation research and choice

Verified on 2026-12-20 against pub.dev's current package API, avoiding stale cached
version listings. Installed SDK is Flutter 3.47.7 / Dart 3.13.5.

| Candidate | Stable version | Fit and decision |
| --- | --- | --- |
| [animations](https://pub.dev/packages/animations) | **3.0.0** | Flutter-maintained; requires Flutter ≥3.44/Dart ≥3.12. Selected and pinned for fade-through page transitions. |
| [flutter_animate](https://pub.dev/packages/flutter_animate) | 4.5.2 | Broad effects with a shader dependency; current requirements are covered by official transitions and SDK builders, so not added. |
| [Rive](https://pub.dev/packages/rive) | 0.14.11 | Interactive `.riv` scenes/native runtime; no such authored assets are supplied, so not added. |
| [Lottie](https://pub.dev/packages/lottie) | 3.8.2 | Compatible with installed SDK; requires actual animation compositions, absent here, so not added. |

Feedback 140ms, page transitions 280ms, expansion 320ms, theme interpolation
420ms. Cards have bounded staggered content entrances; hover lift is 2px and
button press scales to 98%. Dialogs use the same timing. Skeleton shimmer runs
only while loading; reduced motion makes it static. Background mesh motion is
finite on entry; theme artwork crossfades rather than running an idle loop.
Still references cannot establish exact motion timing; these are design choices.

## Delivery evidence

Implementation milestone: `d6419fb` on `development/supabase-runtime`.
Pushed successfully; [remote CI run 50678876533](https://github.com/MTFOODA/PharmaSuite/actions/runs/50678876533)
passed all steps, including SQL artifact synchronization.
Final analysis is clean; 101 local tests pass, three opt-in live tests skip.
Exact CI formatter checks 82 tracked Dart files with zero changes. Release Web
and Android debug builds pass. The existing Cloudflare Worker is published at
https://pharmasuite.mtfooda.workers.dev, version
`e50e1995-dfba-4b3b-85c0-9258477213cf`. Nine HTTP/asset checks match verified
release bytes, including both backgrounds and the refined emblem. No database,
Auth, RLS, provider, DNS or infrastructure purchase changes in this batch.
Windows build stops at host plugin symlink support; iOS requires macOS. The
gallery records all-screen desktop pairs and the customer responsive matrix;
live browser/device visual and animation acceptance remains pending.

## Performance and accessibility safeguards

- One shared backdrop input for non-overlapping surfaces via BackdropGroup and
  clipped BackdropFilter.grouped. Nested surfaces skip additional blur.
- Desktop/tablet blur 12px; narrow mobile blur 5px. Dense tables skip blur.
- Glass filters remain outside card opacity layers, preventing offscreen-layer
  changes from altering the blur during entrances.
- Artwork uses repaint boundaries, decode widths capped at 1800 physical pixels,
  density-aware cache keys and theme-art prefetching; original assets are finite.
- No constantly animated scene, shader package or new native animation engine.
- Reduced motion/accessibility navigation removes custom movement; hidden skeleton
  tickers stop. High contrast replaces translucent surfaces with solid ones.
- Arabic uses the bundled fallback font, directional alignment and mirrored route
  motion. Keyboard/native button and form semantics remain intact.

See [before/after verification](visual-verification/glass-2026-12-20/README.md)
for actual checks, visual evidence and platform limitations. Hardware frame-time,
first-theme-switch network behavior and full live browser acceptance still need
device testing; no unmeasured FPS or universal visual-parity claim is made.
