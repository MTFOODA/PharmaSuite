# Approved glass redesign: before and after

Owner references are the two attached 2026-12-20 pharmaceutical Light/Dark images.
The implementation uses matching generated artwork and a shared glass design
system; the PharmaSuite logo and existing workflows remain. Source/palette,
animation research, exact artwork prompts and performance safeguards are in
[the design-system report](../../PHARMA_GLASS_DESIGN.md).

**Evidence type:** font-loaded Flutter widget renders, not screenshots from a
running browser/device, golden acceptance baselines or new live pharmacy data.
They render the existing explicitly labelled development preview/test repositories.
The production account runtime does not receive those fixtures. Images are
decoded before capture; pumpAndSettle alone is insufficient for asset codecs.

[Open the offline interactive comparison](compare.html), or use the pairs below.
Desktop viewport is 1440×900. Both phases contain 34 desktop screen captures plus
12 real-storefront-widget variants (fictional test data) at 1440×900, 768×1024 and
390×844, each English/Arabic and Light/Dark: **92 images total**.

| Screen | Light before / after | Dark before / after | Functional/visual review and remaining work |
| --- | --- | --- | --- |
| Dashboard | [Before](before/dashboard-light.png) / [After](after/dashboard-light.png) | [Before](before/dashboard-dark.png) / [After](after/dashboard-dark.png) | Glass layout/art/text reviewed; real reports/chart values remain unavailable rather than invented |
| POS | [Before](before/pos-light.png) / [After](after/pos-light.png) | [Before](before/pos-dark.png) / [After](after/pos-dark.png) | Basket controls/contrast preserved; real transaction/receipt acceptance incomplete |
| Orders | [Before](before/orders-light.png) / [After](after/orders-light.png) | [Before](before/orders-dark.png) / [After](after/orders-dark.png) | Navigation/filter/detail checks preserved; real processing incomplete |
| Inventory | [Before](before/inventory-light.png) / [After](after/inventory-light.png) | [Before](before/inventory-dark.png) / [After](after/inventory-dark.png) | Search/quantity readability reviewed; full transfers unfinished |
| Smart Shelves | [Before](before/smart-shelves-light.png) / [After](after/smart-shelves-light.png) | [Before](before/smart-shelves-dark.png) / [After](after/smart-shelves-dark.png) | Hierarchy/drawers reviewed, existing 12-variant and reduced-motion checks pass; device timing pending |
| Product Catalog | [Before](before/product-catalog-light.png) / [After](after/product-catalog-light.png) | [Before](before/product-catalog-dark.png) / [After](after/product-catalog-dark.png) | Search/review badges/offers readable; verified data and review transitions remain incomplete |
| Stock Alerts | [Before](before/stock-alerts-light.png) / [After](after/stock-alerts-light.png) | [Before](before/stock-alerts-dark.png) / [After](after/stock-alerts-dark.png) | Glass status surfaces applied; restock workflow unfinished |
| Suppliers | [Before](before/suppliers-light.png) / [After](after/suppliers-light.png) | [Before](before/suppliers-dark.png) / [After](after/suppliers-dark.png) | Forms/receiving preserved; invoice surfaces denser for financial readability |
| Reports | [Before](before/reports-light.png) / [After](after/reports-light.png) | [Before](before/reports-dark.png) / [After](after/reports-dark.png) | Existing unavailable-state UI preserved; no invented report values |
| Staff | [Before](before/staff-light.png) / [After](after/staff-light.png) | [Before](before/staff-dark.png) / [After](after/staff-dark.png) | Shared styling applied; real account provisioning remains separate from preview examples |
| Settings | [Before](before/settings-light.png) / [After](after/settings-light.png) | [Before](before/settings-dark.png) / [After](after/settings-dark.png) | Theme/language controls preserved; persistent business settings incomplete |
| Shop | [Before](before/shop-light.png) / [After](after/shop-light.png) | [Before](before/shop-dark.png) / [After](after/shop-dark.png) | Existing preview styled; real safe storefront has separate responsive counterparts below |
| Categories | [Before](before/categories-light.png) / [After](after/categories-light.png) | [Before](before/categories-dark.png) / [After](after/categories-dark.png) | Navigation/filter checks preserved; production discovery unfinished |
| Favorites | [Before](before/favorites-light.png) / [After](after/favorites-light.png) | [Before](before/favorites-dark.png) / [After](after/favorites-dark.png) | Existing preview/visit favorites stay local; persistent customer workflow unfinished |
| Cart | [Before](before/cart-light.png) / [After](after/cart-light.png) | [Before](before/cart-dark.png) / [After](after/cart-dark.png) | Existing isolated cart tests pass; live checkout/stock/order submission incomplete |
| My Orders | [Before](before/my-orders-light.png) / [After](after/my-orders-light.png) | [Before](before/my-orders-dark.png) / [After](after/my-orders-dark.png) | Existing preview history preserved; live tracking unfinished |
| Profile | [Before](before/profile-light.png) / [After](after/profile-light.png) | [Before](before/profile-dark.png) / [After](after/profile-dark.png) | Existing form preserved; real security/Google/device acceptance tracked separately |

## Responsive counterparts

Use `before/customer-WIDTH-LANGUAGE-THEME.png` and the identical filename in
`after/`. WIDTH is 1440, 768 or 390; LANGUAGE en/ar; THEME light/dark.
Examples: [mobile Arabic dark before](before/customer-390-ar-dark.png) /
[after](after/customer-390-ar-dark.png), [tablet English light before](before/customer-768-en-light.png) /
[after](after/customer-768-en-light.png).

All-screen desktop navigation and twelve storefront/shelves layout variants are
tested for overflow, RTL, interaction and reduced motion. Not every screen has a
complete separate 12-state visual matrix. Shared motion: fade-through pages,
bounded card stagger, hover/press/dialog effects, static reduced-motion skeletons.
Still references cannot verify exact animation timing or intermediate states.

## Per-screen acceptance checklist

Captured means desktop widget evidence in both themes, not exact reference
parity. Shared motion is implemented throughout; live duration, smoothness and
intermediate-state comparisons remain pending for every screen. Only the real
storefront widget has a new full three-size bilingual visual matrix this batch.

| Screen | Visual fidelity | Responsive layout | Animation fidelity | Interactive behavior | Remaining differences |
| --- | --- | --- | --- | --- | --- |
| Dashboard | Glass applied, captured | Desktop captured | Shared motion; live pending | Navigation/new sale checked | Unavailable reporting panels; exact composition pending |
| POS | Glass applied, captured | Desktop captured | Shared motion; live pending | Existing basket checks pass | Live transaction/receipt unfinished |
| Orders | Glass applied, captured | Desktop captured | Shared motion; live pending | Existing filters/details preserved | Live processing unfinished |
| Inventory | Glass applied, captured | Desktop captured | Shared motion; live pending | Search/quantity checks pass | Full device matrix pending |
| Smart Shelves | Glass applied, captured | Existing responsive tests pass | Drawer/reduced-motion tests; live pending | Hierarchy/drawer checks pass | Hardware timing/highlight comparison pending |
| Product Catalog | Glass applied, captured | Desktop captured | Shared motion; live pending | Search/offer checks preserved | Verified catalog/review workflow incomplete |
| Stock Alerts | Glass applied, captured | Desktop captured | Shared motion; live pending | Existing navigation preserved | Restock workflow unfinished |
| Suppliers | Glass applied, captured | Desktop captured | Shared motion; live pending | Forms/receiving preserved | Device visual acceptance pending |
| Reports | Glass applied, captured | Desktop captured | Shared motion; live pending | Existing unavailable state preserved | Real reporting unfinished |
| Staff | Glass applied, captured | Desktop captured | Shared motion; live pending | Provisioning checks remain | Device visual acceptance pending |
| Settings | Glass applied, captured | Desktop captured | Theme transition; live pending | Theme/language checks pass | Persistent business settings incomplete |
| Shop | Glass applied, captured | Three sizes, EN/AR, both themes | Shared motion; live pending | Search/paging/favorites/details checked | Public discovery/live checkout unfinished |
| Categories | Glass applied, captured | Desktop captured | Shared motion; live pending | Existing preview filters checked | Production discovery unfinished |
| Favorites | Glass applied, captured | Storefront matrix; preview desktop | Shared motion; live pending | Visit favorites checked | Persistence unfinished |
| Cart | Glass applied, captured | Desktop captured | Shared motion; live pending | Existing isolated cart checks pass | Live checkout unfinished |
| My Orders | Glass applied, captured | Desktop captured | Shared motion; live pending | Existing preview navigation checked | Live tracking unfinished |
| Profile | Glass applied, captured | Desktop captured | Shared motion; live pending | Form/security tests pass | Google/device acceptance pending |

## Checks and limitations

- Clean analysis; 101 local tests pass, three opt-in live skips.
- Full navigation/form/business regressions remain, including the admin's customer
  view/return without identity change. No SQL/Auth/RLS/data writes in this batch.
- Checked dense financial text and standard text/control contrast pairs; nested
  glass adds only one blur, high contrast removes it, reduced loading is static.
- Fixed actual mobile More-sheet clipping caused by an incorrectly sized inset
  viewport. Mobile is full bleed; desktop/tablet receive their real inner size.
- Reviewed the rendered dashboard against the attached composition/palette,
  plus representative POS, inventory, shelves, catalog and responsive customer
  surfaces. Existing unavailable business panels are not filled with fake values.
- Direct browser/native capture hosts are absent (native pipe error 2; browser
  access host unavailable). Live browser/device visual acceptance and hardware
  frame profiling remain **Pending**. No exact pixel/animation parity claim.
- Web/Android final builds and hosted delivery are recorded in the handover.
  Windows compilation is blocked by plugin symlink/Developer Mode support;
  iOS needs a macOS host. No OS setting or repository protection was bypassed.
