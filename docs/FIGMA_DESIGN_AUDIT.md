# Approved design audit

Reference: <https://dairy-cover-39318921.figma.site/>. Inspected on
2026-12-18 in an isolated Edge profile at desktop and 390-pixel mobile widths.
The page's HTML metadata refers to another product, but the rendered application
is GreenCare. Prototype content is demonstration data, not a production source.

## Shared design

- White desktop sidebar, approximately 232 px, with green medical-plus logo,
  grouped navigation, selected mint row, collapse control, and user footer.
  The top bar includes breadcrumbs, global search with keyboard shortcut,
  language, theme, notifications, and experience selection.
- Light mode uses a gray-green canvas, white bordered rounded cards, emerald
  actions, mint banners, restrained shadows, and status chips. Computed body
  font is DM Sans with Noto Sans Arabic fallback. Preserve Arabic shaping and
  use legally available assets/fonts rather than copying platform controls.
- Arabic mirrors the shell: sidebar on the right, right-aligned content and a
  reversed hero. Dark mode uses forest-green surfaces. The prototype's pale
  hero can have poor contrast in dark mode; correct it rather than copy it.
- At 390 px the sidebar is replaced by a compact header and bottom navigation;
  search/filters wrap and products use two columns. Ensure accessibility and
  avoid overflow at smaller widths and increased text scales.

## Management screens inspected

| Screen | Observed structure and interactions |
| --- | --- |
| Dashboard | Welcome/illustration banner, four KPIs, sales-period chart, stock alerts, recent orders and activity; new sale and alert/order links. |
| Point of Sale | Search, product grid, basket, barcode scanner, receipts/returns and payment controls. |
| Orders | Status filter, order list and prescription-review panel. |
| Inventory | Pharmacy/warehouse switch, organization/search filters, inventory rows, scan, add, edit and transfer. |
| Smart Shelves | Search, pharmacy/warehouse switch, A1-C3 position grid, product chips, add-position dialog. |
| Product Catalog | Global-catalog and store-listing panels, search, configure, publish, scan, category and product creation. |
| Stock Alerts | Type/organization filters, search, edit and restock actions. |
| Suppliers | Supplier directory and purchase history, supplier and receive-purchase dialogs. |
| Reports | Sales-period chart, financial/inventory summary and CSV export. |
| Staff | Team list, activity log and member/permissions dialog. |
| Settings | Pharmacy details and preference panels. |

## Customer screens inspected

Shop has a mint hero and illustration, search, scanner, category/sort filters,
chips and product cards. Categories is a card grid; Favorites has an empty
state; Cart has an order summary; My Orders has tracking; Profile has details,
preferences, onboarding and authentication previews. Product-detail and
scanner dialogs, checkout, onboarding, login and registration previews were
opened. The prototype scanner, checkout and authentication explicitly state
that they are simulated; replace these with real, authorized functionality.

Representative management dialogs inspected: barcode, receipts/returns,
custom product, transfer, storage position, category, supplier, purchase and
staff. The prototype accepts days-until-expiry and demo permissions; production
must instead use real batch dates and server-controlled membership. Checkout's
demo distance slider must be replaced with actual server-validated coverage.
Global search and notification dialogs were also inspected.

## Follow-up verification

Detailed field validation, every possible dialog state, keyboard focus,
animations, tablet breakpoints and a screen-by-screen visual comparison remain
to be verified as each feature is implemented. No prototype test establishes
real authentication, payment, inventory consistency, or accessibility.
