# Visual and motion verification

Latest: [2026-12-24 persistent Favorites](favorites-2026-12-24/README.md): twelve
labelled widget captures and real server privacy/paging/current-price checks.
Direct Figma/runtime comparison and physical mobile acceptance remain pending.

Latest: [2026-12-23 semantic icons, interactive chart and settings](refinement-2026-12-23/README.md).
Sixteen widget captures cover dashboard 1440/768/390, both languages/themes,
plus compact orders/alerts. They are fictional regression fixtures, not live
Figma comparisons. Direct visual/motion acceptance remains pending; the owner
deferred physical mobile testing. The newer semantic icon direction supersedes
the dimensional artwork described in older reports below.

Latest account follow-up: [2026-12-22 session and staff-picker report](accounts-2026-12-22/README.md)
contains four labelled fictional-account renders and theme/Google icon checks.
Direct browser/native visual, biometric and Google consent acceptance remain
pending; implementation tests do not establish that acceptance.

Latest: [compact dashboard and complete records, 2026-12-21/22](compact-2026-12-21/README.md)
documents two-column phone KPIs, three-row previews, searchable server-paged lists
and the offline 3D icon system. Captures are labelled widget evidence; direct
browser/Figma and hardware animation acceptance remain pending.

Latest connected runtime evidence: [2026-12-21 operational screens](operations-2026-12-21/README.md)
contains 24 bilingual/theme/viewport dashboard/POS renders plus interaction checks.

The owner's newly attached Light/Dark pharmaceutical glass references supersede
the prior flat palette. Latest [all-screen before/after report and comparison](glass-2026-12-20/README.md)
contains 92 labelled widget renders and the current validation boundaries.

Interactive behavior reference: https://dairy-cover-39318921.figma.site/.
The newly attached pharmaceutical images govern palette/materials/backgrounds;
the Figma site remains the interaction reference. Older measured audits are
fallback evidence only. No screen has live visual acceptance in this batch.

Latest customer/dark/logo refinement: [2026-12-20 renders and checklist](2026-12-20/README.md).
Admin can now open the real safe storefront projection and return to the same
workspace identity. Direct browser/Figma comparison remains pending.

## 2026-12-20 account/branding verification

Rechecked computer/browser surfaces after the PharmaSuite batch: no apps/browsers,
`The browser access host is unavailable` and `Computer Use native pipe is
unavailable ... os error 2`. No paired live captures or recordings were possible.
Direct Figma/Flutter visual and animation fidelity is still **Pending**.
The longer wordmark scales within narrow widths; automated Arabic 320px and
existing 12-variant shelves tests pass. Account login at 390×844 and protected
route behavior are tested. Builds/HTTP checks do not replace visual acceptance.
Staff/account provisioning and storage-name persistence now have live repositories,
superseding older deferred/local-only workflow notes. Stock assignment/transfers
and visual parity remain incomplete.

## 2026-12-19 consolidated attempt

- Browser tool: `The browser access host is unavailable`.
- Windows Computer Use skill initialized; `sky.list_apps()` returned
  `Computer Use native pipe is unavailable ... os error 2`.
- Direct web retrieval of the reference also failed. No access barrier was bypassed.
- Identical-viewport Figma/Flutter screenshots and animation recordings could
  therefore not be captured. **Direct visual and animation verification: Pending.**
- `2026-12-19/widget-renders/` contains optional Flutter widget-test renders,
  generated from the actual presentation widgets with bundled fonts. They are
  not live browser/native screenshots, Figma screenshots, golden baselines or
  evidence of matching the reference. The selected drawer is visible after
  scrolling. They are retained for layout review only.

Required viewport matrix: desktop **1440 × 900**, tablet **768 × 1024**, mobile
**390 × 844**; each English LTR / Arabic RTL and light / dark. Smart Shelves has
automated overflow/interaction coverage across these 12 combinations. Direct
comparison of each combination remains pending for every screen.

### Flutter widget renders (layout evidence only)

| Viewport | English light | English dark | Arabic light | Arabic dark |
| --- | --- | --- | --- | --- |
| 1440 × 900 | [Render](2026-12-19/widget-renders/shelves-1440-en-light.png) | [Render](2026-12-19/widget-renders/shelves-1440-en-dark.png) | [Render](2026-12-19/widget-renders/shelves-1440-ar-light.png) | [Render](2026-12-19/widget-renders/shelves-1440-ar-dark.png) |
| 768 × 1024 | [Render](2026-12-19/widget-renders/shelves-768-en-light.png) | [Render](2026-12-19/widget-renders/shelves-768-en-dark.png) | [Render](2026-12-19/widget-renders/shelves-768-ar-light.png) | [Render](2026-12-19/widget-renders/shelves-768-ar-dark.png) |
| 390 × 844 | [Render](2026-12-19/widget-renders/shelves-390-en-light.png) | [Render](2026-12-19/widget-renders/shelves-390-en-dark.png) | [Render](2026-12-19/widget-renders/shelves-390-ar-light.png) | [Render](2026-12-19/widget-renders/shelves-390-ar-dark.png) |

The 16 focused tests pass, including the 12 matrix cases, inventory-linkage and
hierarchy validation, search reveal/rename and intermediate sidebar frames.
Bundled text fonts and MaterialIcons are explicitly loaded for these renders.
The full suite passes 70 local tests with three opt-in live checks skipped.
No Figma images are present, so none of these links is a paired comparison.
Debug Web and Android builds pass. Windows compilation was attempted but Flutter
requires plugin symlink/Developer Mode support; settings were not changed. iOS
requires a macOS build host. Builds provide no visual or hardware-motion acceptance.
Remote [CI run 50522323994](https://github.com/MTFOODA/Pharmacy-Suite/actions/runs/50522323994)
for code checkpoint `eda84d0` passed, including release Web. Visual acceptance
remains pending despite this successful run.

## Per-screen acceptance checklist

P = Pending direct verification. Automated preview checks do not replace it.

| Screen | Visual fidelity | Responsive layout | Animation fidelity | Interactive behavior | Remaining differences/work |
| --- | --- | --- | --- | --- | --- |
| Dashboard | P | P | P | Local preview navigation tested | Latest composition, motion and data panels unaccepted |
| Point of Sale | P | P | P | Local basket tested | Latest layout; live quote/stock/receipt flow incomplete |
| Orders | P | P | P | Preview filters/details | Latest layout and real order processing incomplete |
| Inventory | P | P | P | Existing filters/repository tests | Latest layout, edit/transfer interactions incomplete |
| Smart Shelves / Drawers | P | 12 automated variants; direct P | P | Hierarchy/reveal/drawer UI tested locally; scoped SQL persistence passed | Latest Figma comparison and inventory assignments/transfers incomplete |
| Product Catalog | P | P | P | Price/offer forms and preview persistence tested | Latest composition, imagery and authorized live acceptance incomplete |
| Stock Alerts | P | P | P | Preview filters | Latest layout and restock workflow incomplete |
| Suppliers | P | P | P | Existing forms/repository tests | Latest layout and live authorized acceptance incomplete |
| Reports | P | P | P | Fictional period selector | Real reporting/export and latest charts incomplete |
| Staff | P | P | P | Real owner provisioning UI; scoped SQL role tests passed | Latest design and real browser flow unaccepted |
| Settings | P | P | P | Local settings/preferences | Real settings persistence and latest design unaccepted |
| Shop | P | P | P | Public references separate from fictional products | Latest imagery/product details and live storefront incomplete |
| Categories | P | P | P | Local/reference filters | Latest category layout and motion unaccepted |
| Favorites | P | P | P | Temporary favorites tested | Latest composition and live persistence incomplete |
| Cart / Checkout | P | P | P | Isolated local checkout tested | Server repricing, stock/order/payment flow incomplete |
| My Orders | P | P | P | Local history | Live tracking/immutable real receipts incomplete |
| Profile | P | P | P | Customer preview plus separate real account-security UI | Latest design unaccepted; Google consent and device biometrics pending |

## Motion implementation versus evidence

`GreenCareMotion` centralizes provisional 120 ms feedback, 220 ms normal motion
and 320 ms expansion with `easeOutCubic`. Dialog reversal uses `easeInCubic`.
Page fades/short directional slides mirror RTL. Drawer expansion, selection
borders, hover/focus surfaces, sidebar width, customer tabs and theme changes
share these settings. Durations/easing are **implementation choices awaiting
observation**, not measured Figma values. No perpetual pulse/timer was added.

Reduced-motion/accessibility navigation disables custom movement; expansion
removes AnimatedSize entirely in that mode. Tests sample sidebar intermediate
frames and drawer selection for layout errors. Hardware smoothness, frame-time
profiling, hover parity, scroll effects and recorded intermediate-state matching
remain pending on Android, iOS, Windows and Web.

When tools recover: open the same screen/state at identical dimensions, capture
both screenshots and short interaction recordings, record differences here,
fix them, then mark individual checklist cells accepted. Never turn P into
accepted merely because analysis, tests or builds succeed.
