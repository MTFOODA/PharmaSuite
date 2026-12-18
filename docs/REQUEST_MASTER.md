# GreenCare — Pharmacy Management & E-Commerce System

## 1. Project objective
Act as a senior Flutter architect, backend engineer, database architect, UI/UX engineer, and QA engineer.

Build a complete, production-oriented pharmacy management and e-commerce system from scratch named **GreenCare**.

The application must be implemented using Flutter and support:

- Android
- iOS
- Windows
- Web
The system must provide two fully integrated, role-based experiences:

1. Pharmacy Management Portal.
2. Customer Shopping Application.
Both experiences must use the same secure backend and synchronized database.

## 2. Mandatory Figma design reference
Use the following interactive Figma prototype as the primary visual and UX reference:

[https://dairy-cover-39318921.figma.site/](https://dairy-cover-39318921.figma.site/)

This is the approved design supplied by the project owner.

Before implementing any UI:

- Open the reference.
- Explore both Management and Customer Shop experiences.
- Navigate through every available page.
- Inspect dialogs, forms, menus, cards, tables, filters, buttons, typography, colors, spacing, icons, animations, and interaction states.
- Inspect Arabic, English, light mode, and dark mode.
- Document all identified screens and interactions in `docs/FIGMA_DESIGN_AUDIT.md`.
- Use the detailed screen specifications in this prompt to supplement the prototype.
- Preserve the approved visual identity and layout.
- Do not redesign the application using generic Flutter templates.
- Do not implement the application as a WebView or embed the Figma website.
When assets are unavailable for export, recreate appropriate original equivalents consistent with the approved design.

Do not copy the Figma Make watermark or its platform controls.

Convert all prototype-only functionality into real, persistent application functionality.

## 3. Technical architecture
Use:

- Flutter and Dart, using compatible stable SDK versions.
- Feature-first Clean Architecture.
- `flutter_bloc` for BLoC and Cubit.
- GoRouter for navigation and route guards.
- GetIt for dependency injection.
- Supabase Authentication.
- PostgreSQL database through Supabase.
- Supabase Realtime.
- Supabase Storage.
- Supabase Edge Functions for appropriate server-side integrations.
- Dio for external HTTP APIs.
- Drift for supported local database caching.
- Freezed and JSON serialization where appropriate.
- Flutter localization and ARB translation files.
- Platform-compatible charting, barcode scanning, printing, mapping, and notification packages.
Verify official package documentation and platform compatibility before selecting dependencies. Do not introduce dependencies that prevent compilation on the four required platforms.

### Architecture rules

- Presentation must depend on domain abstractions, not direct database clients.
- Domain logic must be independent from Flutter UI and external SDKs.
- Data sources and repository implementations belong to the data layer.
- Do not place business logic inside widgets.
- Do not use Provider, Riverpod, or GetX as alternative state-management architectures.
- Use Cubit for simple state transitions and BLoC for event-driven or complex workflows.
- Implement immutable state objects and typed failures.
- Avoid circular dependencies and feature coupling.
- Register dependencies centrally.
- Use reusable components instead of duplicating logic or widgets.

## 4. Project structure
Maintain a clean and scalable structure similar to:

```
greencare/
├── android/
├── ios/
├── windows/
├── web/
├── assets/
│   ├── branding/
│   ├── fonts/
│   ├── icons/
│   ├── illustrations/
│   └── images/
├── lib/
│   ├── main.dart
│   ├── bootstrap.dart
│   ├── app/
│   │   ├── app.dart
│   │   ├── configuration/
│   │   ├── dependency_injection/
│   │   ├── routing/
│   │   └── lifecycle/
│   ├── core/
│   │   ├── constants/
│   │   ├── errors/
│   │   ├── network/
│   │   ├── security/
│   │   ├── database/
│   │   ├── services/
│   │   ├── platform/
│   │   ├── localization/
│   │   ├── theme/
│   │   ├── responsive/
│   │   ├── utilities/
│   │   └── widgets/
│   ├── features/
│   │   ├── authentication/
│   │   ├── onboarding/
│   │   ├── dashboard/
│   │   ├── point_of_sale/
│   │   ├── inventory/
│   │   ├── smart_shelves/
│   │   ├── product_catalog/
│   │   ├── categories/
│   │   ├── stock_alerts/
│   │   ├── suppliers/
│   │   ├── purchases/
│   │   ├── orders/
│   │   ├── prescriptions/
│   │   ├── payments/
│   │   ├── delivery/
│   │   ├── reports/
│   │   ├── staff/
│   │   ├── audit_logs/
│   │   ├── notifications/
│   │   ├── customer_shop/
│   │   ├── favorites/
│   │   ├── cart/
│   │   ├── checkout/
│   │   ├── profile/
│   │   └── settings/
│   └── l10n/
├── supabase/
│   ├── migrations/
│   ├── functions/
│   ├── tests/
│   ├── config.toml
│   └── seed.sql
├── test/
├── integration_test/
├── scripts/
├── docs/
├── .github/
│   └── workflows/
├── .env.example
├── README.md
├── AGENTS.md
└── pubspec.yaml
```
Each substantial feature should follow:

```
feature/
├── data/
│   ├── datasources/
│   ├── models/
│   ├── mappers/
│   └── repositories/
├── domain/
│   ├── entities/
│   ├── repositories/
│   └── usecases/
└── presentation/
    ├── bloc/
    ├── cubit/
    ├── pages/
    └── widgets/
```
Do not create meaningless empty folders or unnecessary abstractions. Create each layer according to its actual responsibility.

## 5. GreenCare design system
Reproduce the visual appearance of the approved Figma design.

### Branding

- Application name: GreenCare.
- Management subtitle: Pharmacy Suite.
- Customer subtitle: Online pharmacy.
- Rounded emerald-green logo containing a white medical plus symbol.
- Configurable pharmacy name, logo, address, and branding.
- Consistent original medical illustrations and product image placeholders.

### Visual identity

- Primary emerald green, approximately `#096B4D`.
- Pale mint-green selected states and promotional backgrounds.
- White cards.
- Light gray-green application background.
- Deep green-black primary typography.
- Muted gray-green secondary typography.
- Subtle borders and restrained shadows.
- Rounded rectangular buttons, inputs, cards, and dialogs.
Extract precise design tokens from the reference where possible. Treat the approximate colors in this prompt as fallback values.

Create centralized:

- AppColors
- AppTypography
- AppSpacing
- AppRadius
- AppShadows
- AppBreakpoints
- AppTheme
Use an accessible modern sans-serif English font and an appropriate Arabic font such as Cairo.

Match the reference's clean, compact, professional dashboard aesthetic. Avoid excessive gradients, oversized cards, and unnecessary decorative elements.

### Status colors

- Emerald green: healthy stock, successful actions, delivered.
- Amber: low stock, near expiry, preparing.
- Red: unavailable, expired, cancelled, errors.
- Blue: new orders and informational states.
- Purple: delivery-in-progress and selected informational indicators.
Always include text or icons alongside status colors.

### Desktop and web layout
Preserve the Figma application shell:

- Approximately 232-pixel expanded sidebar.
- Collapsible sidebar.
- Approximately 70-pixel top navigation bar.
- Page breadcrumbs.
- Global search.
- Ctrl/Cmd + K keyboard shortcut.
- Arabic/English language switch.
- Light/dark mode toggle.
- Notification bell with unread indicator.
- Current workspace selector.
- User avatar, name, and role at the bottom of the sidebar.
- Scrollable main content.
- Consistent content padding and alignment.

### Responsive layout
Support:

- Mobile: less than 600 logical pixels.
- Tablet: 600–1023 logical pixels.
- Desktop: 1024 logical pixels and above.
Adapt these breakpoints after testing actual layouts.

For mobile:

- Use bottom navigation for primary destinations.
- Use a drawer or More menu for additional management destinations.
- Convert dense horizontal inventory rows into readable vertical cards.
- Convert multi-column panels into vertically stacked layouts.
- Convert complex desktop dialogs into bottom sheets or full-screen forms when appropriate.
- Make shelf movement usable with touch controls.
- Avoid horizontal overflow.
For tablet:

- Use responsive navigation rail or compact sidebar.
- Use adaptive two-column layouts.
For desktop and web:

- Preserve the sidebar and multi-column arrangements in Figma.
- Support mouse, keyboard, hover, drag-and-drop, keyboard shortcuts, and appropriate focus states.

## 6. Authentication and role-based access control
Replace the Figma login and registration previews with genuine authentication.

Implement:

- Splash screen with session restoration and finite loading states.
- Customer registration.
- Email/password login.
- Email verification.
- Forgot password.
- Password reset.
- Logout.
- Secure session management.
- Protected routes and deep links.
Roles:

1. Owner.
2. Pharmacist.
3. Cashier.
4. Warehouse Employee.
5. Delivery Employee.
6. Customer.
Permissions:

- Owner: complete access to the assigned pharmacy, staff, settings, reports, and operations.
- Pharmacist: inventory management, appropriate dispensing operations, order processing, and authorized prescription review.
- Cashier: POS, authorized sales, receipts, and permitted returns.
- Warehouse Employee: warehouse stock, purchases, transfers, and shelf operations.
- Delivery Employee: assigned delivery orders and relevant status updates only.
- Customer: public storefront and their own profile, favorites, cart, prescriptions, orders, and addresses.
Enforce permissions at the database and API level, not only by hiding UI elements.

Customers must never be able to assign themselves privileged roles.

Use staff invitation and authorization workflows. Do not create arbitrary administrator accounts through public registration.

The Figma Switch Experience control may remain available in isolated demo mode. In production, switching workspaces must never bypass authentication or role permissions.

## 7. Pharmacy Management navigation
Maintain the following exact navigation hierarchy from Figma:

WORKSPACE:

- Dashboard
- Point of Sale
- Orders
INVENTORY:

- Inventory
- Smart Shelves
- Product Catalog
- Stock Alerts
OPERATIONS:

- Suppliers
- Reports
- Staff
- Settings
The selected destination must have a pale mint background, emerald text/icon, and an active-state indicator.

## 8. Management dashboard
Reproduce the Dashboard layout:

### Header

- Dashboard title.
- Subtitle: “Here's what's happening at your pharmacy today.”
- Current date.
- New Sale button opening POS.

### Welcome banner

- Mint-green background.
- “Pharmacy Overview” label.
- Personalized “Welcome back” greeting.
- Pharmacy name and location.
- Medical illustration containing a capsule, healthcare document, shield/checkmark, and subtle decorative medical elements.

### KPI cards
Display four cards in one row on desktop:

1. Today's Sales, formatted in EGP.
2. Transactions.
3. Inventory Units and active SKUs.
4. Pending Orders and awaiting-confirmation count.
Use matching colored icon containers and comparison badges.

### Sales overview

- Smooth emerald-green area chart.
- Daily revenue.
- Last 7 Days and Last 30 Days selector.
- Actual previous-period comparisons.
- Interactive chart data points and tooltips.

### Stock alerts panel

- Low Stock.
- Out of Stock.
- Near Expiry.
- Count badge for every alert category.
- View All action.
- Clicking an alert opens the corresponding filtered alert list.

### Recent orders
Display:

- Order number.
- Customer name.
- Total amount.
- Colored status.
- Clickable order details.
- All Orders button.

### Recent activity
Display actual activity:

- New sales.
- Online orders.
- Stock transfers.
- Purchases.
- Inventory adjustments.
- Expiry checks.
All dashboard figures must be calculated from real records. Never hardcode the prototype's revenue, inventory, transaction counts, or percentages.

## 9. Point of Sale
Reproduce the Figma POS page.

### Desktop arrangement

- Main product grid taking approximately two-thirds of the content width.
- Sale Basket panel on the remaining side.
- Search input.
- Scan Barcode button.
- Receipts & Returns button.
Product cards must contain:

- Product image or appropriate placeholder.
- Category.
- Product name.
- Selling price.
- Availability badge.
- Add to Basket button.
- Prescription-required indicator where applicable.

### POS basket
Implement:

- Add/remove products.
- Increase/decrease quantity.
- Quantity validation against available stock.
- Discount percentage or authorized fixed discount.
- Subtotal.
- Discounts.
- Applicable taxes when configured and verified.
- Final total.
- Payment method.
- Review & Take Payment button.
Supported payment options:

- Cash.
- Card.
- Mobile wallet.
- InstaPay, subject to supported verification.

### POS business logic

- Check stock at final confirmation.
- Allocate valid batches using FEFO.
- Reject expired, quarantined, or ineligible products.
- Require authorized pharmacist review where applicable.
- Record each completed sale.
- Deduct inventory atomically.
- Record payment status.
- Generate unique receipt or invoice numbers.
- Save historical product prices and batch costs.
- Generate PDF receipts and provide printing where supported.
Implement receipt lookup and return workflows. Returns must record the reason, authorized employee, payment refund state, affected stock, and whether the product may legally and safely return to sellable inventory.

Do not blindly restock returned medicines.

## 10. Inventory management
Reproduce the Inventory screen:

- Header with Scan and Add Product buttons.
- Pharmacy/Warehouse segmented control.
- Full-width search field.
- Organization dropdown.
- Clean inventory rows/cards.
Each inventory row must show:

- Product name.
- Category.
- Dosage form or product type.
- SKU or batch reference.
- Expiration date.
- Quantity.
- Minimum stock threshold.
- Selling price.
- Purchase cost.
- Edit action.
- Transfer action.

### Product organization
Support:

- Default ordering.
- A–Z alphabetical sorting.
- Therapeutic classification.
- Product category.
- Dosage form.
- FEFO expiry ordering.
Alphabetical/category sorting is a display and organization mechanism. FEFO must also be enforced independently during stock allocation.

Do not automatically change physical shelf assignments just because a user changes sorting.

### Product information
Support:

- Arabic and English product names.
- Arabic and English descriptions.
- Brand/manufacturer.
- Active ingredients where applicable.
- Strength, dosage form, and package size for verified medicines.
- Category and subcategory.
- Therapeutic classification.
- SKU.
- One or more barcodes/GTINs.
- Product images.
- Selling price.
- Purchase cost per batch.
- Minimum stock threshold per location.
- Batch/lot number.
- Actual expiration date where applicable.
- Pharmacy and warehouse quantities.
- Assigned storage positions.
- Draft/Published status.
- OTC, Prescription Required, Restricted, or Unverified classification.
- Cold-chain or special storage requirements, where applicable and verified.
Use actual batch expiration dates instead of storing only the Figma “Days until expiration” field.

Allow quantities entered during product creation to create initial stock movement records. Editing an existing product must not silently overwrite physical stock quantities. Quantity changes require an auditable stock adjustment.

### Batch-based inventory
A single product may have:

- Multiple batches.
- Different expiration dates.
- Different purchase costs.
- Multiple storage positions.
- Stock in both the pharmacy and the warehouse.
Maintain stock at batch and location level.

Prevent negative quantities and unauthorized modifications.

For non-expiring products, allow expiration date to be null when appropriate.

## 11. Stock transfers and movement history
Implement two-way transfers:

- Warehouse to Pharmacy.
- Pharmacy to Warehouse.
- Between storage positions within the same location.
Transfer form:

- Product.
- Source location.
- Target location.
- Available quantity.
- Required quantity.
- Batch selection or automatic FEFO allocation.
- Destination shelf/position.
- Transfer note.
- Confirmation.
Every movement must create an auditable record including:

- Product and batch.
- Source and target.
- Quantity.
- Movement type.
- Date and time.
- Responsible user.
- Related sale, order, purchase, or adjustment.
- Reason where required.
Support movement types:

- Initial stock.
- Purchase receipt.
- POS sale.
- Online order fulfillment.
- Transfer.
- Customer return.
- Supplier return.
- Damage.
- Expiration.
- Quarantine.
- Stock adjustment.
- Stock disposal.
Transfers must preserve total inventory across locations and execute in a single database transaction.

## 12. Smart Shelves
Implement the Smart Shelves interface exactly as the reference's visual concept.

### Screen layout

- Pharmacy/Warehouse selector.
- Search by product name, ingredient, SKU, or barcode.
- Add Position button.
- Grid of storage positions.
- Three columns on desktop.
- Responsive arrangement on tablet and mobile.
The Figma default layout contains:

- A1, A2, A3
- B1, B2, B3
- C1, C2, C3
Each position is a white rounded card containing product chips.

Product chips display:

- Product name.
- Quantity at that position.
- Color-coded stock condition.
- Selection and drag-and-drop states.
Support multiple products and batches per position.

Display empty positions explicitly.

### Advanced physical layout configuration
Allow owners to create their own hierarchy:

```
Pharmacy / Warehouse
    └── Zone
        └── Cabinet / Rack
            └── Shelf / Drawer
                └── Position / Bin
```
Allow authorized users to:

- Create, rename, reorder, and archive positions.
- Configure cabinets, shelves, drawers, and storage rows.
- Assign readable location codes and labels.
- Move products by drag-and-drop.
- Select a product and use Move Here as a touch-friendly and keyboard-accessible alternative.
- Search and highlight the exact matching storage position.
- Display a human-readable location path for every matching item.
- See quantity and batch details by location.
- Identify unassigned inventory.
Do not allow deletion of an occupied position without a safe reassignment process.

Persist all position and product assignments in PostgreSQL. Never store the entire shelf configuration only in Flutter widget state.

### Example search behavior
When an employee searches or scans a product, show:

- Product name.
- Total available quantity.
- Pharmacy quantity.
- Warehouse quantity.
- Exact physical storage position.
- Available batches and expiry information.
- Highlighted matching shelf cards.
- Authorized quick actions.
Use real stock records as the source of all quantities.

## 13. Barcode scanning
Implement a reusable cross-platform BarcodeScannerService.

### Mobile

- Camera-based scanning.
- Android and iOS camera permissions.
- Live scanner preview.
- Torch and camera selection where supported.
- Duplicate scan protection.
- Manual barcode entry fallback.
- Permission-denied and camera-unavailable states.

### Windows
Support standard USB and Bluetooth scanners that operate in keyboard/HID mode.

Implement:

- Keyboard input buffering.
- Configurable Enter/Tab scan terminator.
- Fast scan detection.
- Manual-entry search field.
- Correct focus management.
- Prevention of duplicate processing.
- Clear unknown-barcode messages.

### Web

- Camera scanning over supported secure browser contexts.
- USB/Bluetooth keyboard-mode scanner integration.
- Manual entry when camera access is unavailable.
Preserve the Figma scanner dialog with:

- Scan/camera area.
- Barcode field.
- Find Item button.
- Appropriate scanning instructions.
Only show Simulate Scan when running in explicit demo or development mode.

Support commonly used formats including EAN-13, EAN-8, UPC, Code 128, and appropriate GS1/DataMatrix formats where supported.

Do not assume that a barcode uniquely identifies every possible batch. Parse lot and expiry information only when encoded in a supported and validated format.

When a barcode is unknown:

- Staff: search the external catalog or create a draft product.
- Customers: show no matching published product and allow another search.

## 14. Global product catalog and external APIs
Reproduce the Figma Product Catalog page:

- New Category button.
- Custom Product button.
- Product search.
- Scan Barcode button.
- Left panel: Global Catalog.
- Right panel: Your Store Listings.
Catalog results must show product name, category, and Configure button.

Stored listings must show product name, price, Edit action, and Publish/Unpublish controls.

### External catalog strategy
Build a modular, provider-independent catalog system.

Create a `CatalogProvider` domain abstraction supporting:

- Search by name.
- Search by active ingredient.
- Lookup by barcode.
- Retrieve product details.
- Paginated search.
- Product source and provenance.
Implement independent data adapters for verified external providers.

Research reliable sources suitable for Egyptian pharmacy products. Evaluate:

- Official Egyptian drug registration information where authorized programmatic access is available.
- Licensed pharmaceutical catalog providers.
- Supplier-provided product catalogs.
- Authorized cosmetics, food, and personal-care barcode databases.
- Other properly licensed product information APIs.
Public foreign drug databases may be useful as supplementary reference sources, but must not be treated as authoritative Egyptian drug registration, local pricing, eligibility, or market availability data.

Do not invent API URLs, assume undocumented endpoints exist, scrape restricted websites, or claim that a single public API contains all Egyptian pharmaceutical and healthcare products.

Create `docs/CATALOG_PROVIDERS.md` documenting:

- Provider names and official API documentation links.
- Authentication requirements.
- Licensing and permitted usage.
- Supported countries and product categories.
- Barcode and Arabic-language coverage.
- Rate limits and cost.
- Fields available.
- Integration status.
- Known data limitations.
Implement real integrations only where the provider offers authorized, documented access.

If suitable credentials or a licensed Egyptian catalog are unavailable, implement a fully functional local catalog, controlled CSV/Excel import, and a clearly identified demo provider. Leave production integrations configurable without representing mock data as live API results.

### Catalog data model
Separate:

1. Global catalog product information.
2. Pharmacy-specific product listings.
Import workflow:

- Find or scan a global product.
- Select Configure.
- Confirm product details.
- Select category and therapeutic classification.
- Enter verified eligibility classification.
- Set selling price and initial inventory.
- Register batches and expiry information.
- Configure minimum stock.
- Assign storage positions.
- Save as draft or publish.
Imported products must not automatically appear in the customer store.

Prevent duplicate imports using appropriate provider IDs, validated barcodes, and conflict-resolution workflows.

Never overwrite pharmacy-owned stock levels or selling prices during external catalog synchronization.

## 15. Categories and custom products
Provide the same initial category structure as Figma:

- Medicines
- Vitamins
- Supplements
- Skincare
- Haircare
- Shampoo
- Lotions
- Oral Care
- Toothpaste
- Diet Sweeteners
- Baby Care
- First Aid
- Medical Devices
- Orthopedic Supports
Support expandable subcategories, including:

- Tablets, capsules, syrups, drops, creams, ointments, and other dosage forms.
- Skin cleansers, moisturizers, and sunscreens.
- Haircare and shampoos.
- Oral hygiene products.
- Different sweetener types.
- Medical supports for knees, wrists, elbows, ankles, and other approved products.
- First-aid equipment and medical devices.
Allow owners to:

- Create custom categories/subcategories.
- Enter Arabic and English titles and descriptions.
- Add or replace category images and icons.
- Reorder categories.
- Configure visibility.
- Archive categories.
- Add custom products.
- Upload product images.
- Enter product barcodes and metadata.
- Assign products to existing categories.
Support individual product variation identifiers and relevant sizes or pack sizes.

When a product source cannot establish verified medicine identity or legal eligibility, save it as an unpublished draft pending authorized verification.

## 16. Smart stock alerts
Preserve the Figma Stock Alerts page:

- Alert Type dropdown.
- Organization dropdown.
- Search field.
- Inventory-style list.
- Edit button.
- Restock action.
Alert types:

- Low Stock.
- Out of Stock.
- Near Expiry.
- Expired.

### Low stock
Allow a configurable minimum stock threshold per product and location.

For example, if the minimum quantity is set to 2, alert when available quantity is 2 or below and greater than zero.

Calculate availability using valid sellable stock minus active reservations.

### Expiry alerts

- Configurable alert period, default 30 days.
- Optional 60/90-day warnings.
- Batch-level expiry tracking.
- Expired stock automatically excluded from sellable inventory.
- Products with different batch expiry dates must not be treated as entirely expired if other valid batches remain.

### Restocking
Provide:

- Current sellable quantity.
- Target quantity.
- Warehouse availability.
- Suggested transfer quantity.
- Supplier purchase action when needed.
Deliver alerts through in-app notifications and properly configured platform notification services.

Generate alerts from actual stock changes and scheduled backend expiry checks. Deduplicate active alerts and resolve them when the corresponding condition is no longer present.

## 17. Suppliers and purchases
Preserve the Figma layout:

- Add Supplier button.
- Receive Purchase button.
- Supplier Directory panel.
- Purchase History panel.
Supplier information:

- Company name.
- Contact person.
- Phone number.
- Email.
- Address.
- Product categories.
- Payment terms.
- Notes.
- Active/Inactive status.
Purchase receiving workflow:

- Select supplier.
- Invoice/reference number.
- Purchase date.
- Products.
- Quantities.
- Unit purchase cost.
- Batch numbers.
- Expiration dates.
- Receiving location.
- Shelf assignment.
- Discounts and configured taxes.
- Invoice attachment.
Posting a purchase must:

- Create the purchase and purchase-line records.
- Create or identify batches.
- Increase receiving-location inventory.
- Create stock movement records.
- Update relevant alerts and reports.
- Prevent duplicate invoice posting.
Never increase inventory twice when a request is retried.

## 18. Customer storefront
Preserve the Customer Shop navigation:

SHOPPING:

- Shop
- Categories
- Favorites
- Cart
- My Orders
- Profile

### Shop home
Reproduce the large mint-green hero banner:

- “YOUR NEIGHBORHOOD PHARMACY”.
- Headline: “Everyday care, delivered.”
- Supporting text reflecting the configured delivery radius.
- Explore Categories button.
- Medical illustration on the opposite side of the content.
Use the Figma layout:

- Full-width search field.
- Scan Barcode button.
- Category selector.
- Sort dropdown.
- Horizontal category chips.
- Featured Essentials section.
- Product count.
- Responsive product grid.
Sorting:

- Featured.
- A–Z.
- Price ascending/descending.
Each product card:

- Product image or appropriate placeholder.
- Favorite heart button.
- Category.
- Localized name.
- EGP selling price.
- Availability badge.
- Add to Basket button.
- Prescription status where applicable.
Only published, verified, customer-visible products belonging to the selected pharmacy may be returned by public storefront queries.

Unavailable products may be displayed with a disabled purchase button, as in Figma.

Never display staff-only information such as purchase costs, supplier details, internal notes, or exact warehouse quantities to customers.

### Categories page

- Responsive grid of bordered category cards.
- Icon.
- Localized category name.
- Number of published products.
- Clicking a category opens the corresponding filtered storefront.

### Product details
Preserve the Figma centered product dialog on desktop and use a dedicated page or sheet on mobile.

Show:

- Product name.
- Product image.
- Price.
- Availability.
- Category.
- Verified product description.
- Active ingredient and dosage form when appropriate.
- Barcode.
- Favorite action.
- Add to Basket or Prescription action.
Display factual and verified product information. Do not generate medical indications, dosage, interaction warnings, or treatment recommendations using AI or unverified catalog data.

## 19. Search
Build reusable global search and product search components.

Support:

- Arabic product names.
- English product names.
- Active ingredients.
- Brand/manufacturer.
- Category.
- SKU.
- Exact barcode matching.
Implement:

- Debounced requests.
- Autocomplete.
- Search result highlighting.
- Pagination.
- Indexed PostgreSQL queries.
- Arabic normalization appropriate for search, without modifying original stored product names.
- Case-insensitive English matching.
- Loading, no-result, and network-error states.
Use Ctrl/Cmd + K to open global search on desktop/web.

Global search results must be role-scoped.

Employees may navigate to inventory, shelves, products, or orders based on permissions. Customers may only search public storefront products and other permitted data.

## 20. Favorites
Implement the Figma Favorites page.

- Favorite heart controls on product cards.
- Immediate UI updates with correct rollback on backend failure.
- Persistent customer-specific wishlist.
- Same product grid as the storefront.
- Appropriate empty-state card.
- Synchronization across authenticated devices.
Unavailable or unpublished products must not become purchasable merely because they were previously favorited.

## 21. Shopping cart
Reproduce the Figma Cart page:

- Cart title.
- Continue Shopping button.
- Order Summary card.
- Product name and price.
- Quantity decrement/increment controls.
- Remove action.
- Subtotal.
- Delivery fee.
- Applicable discounts.
- Total.
- Continue to Checkout button.
Persist carts for authenticated customers.

Prevent:

- Invalid quantities.
- Cart items from different pharmacies unless a future explicitly supported multi-store checkout is implemented.
- Expired or restricted items.
- Purchase of more units than available.
- Ordering unpublished products.
Revalidate all cart prices, quantities, eligibility, and availability on the backend during checkout.

Cart contents are not a guarantee of reserved stock.

## 22. Checkout and delivery coverage
Reproduce the visual structure of the Figma Checkout dialog:

- Order total.
- Delivery Map panel.
- Customer delivery address.
- Current distance versus permitted delivery distance.
- Payment method.
- Confirm Order button.
Replace the prototype's artificial distance slider with actual map/address selection.

### Delivery coverage

- Default radius: 20 km.
- Pharmacy owner can modify the radius from Settings.
- Store verified pharmacy latitude and longitude.
- Allow customers to select and save a delivery point.
- Compute geographic radius eligibility server-side.
- Clearly label whether distance represents straight-line distance or road distance.
- Use road distance when calculating delivery fees or coverage if configured for that policy.
- Support manual address and marker selection when device location is denied.
- Reject orders outside permitted coverage.
- Revalidate coverage before order creation.
The 20-kilometer value is the default configurable coverage limit, not a hardcoded permanent constraint.

Implement configurable delivery fees. Use EGP 35 as a fictional development seed value inspired by the prototype, not a mandatory production delivery fee.

Save:

- Customer name.
- Phone number.
- Governorate.
- City.
- Street.
- Building.
- Floor/apartment.
- Delivery instructions.
- Latitude and longitude.
- Selected delivery address.
Preserve an immutable address snapshot within each order.

## 23. Payment methods
Display the exact conceptual payment choices in Figma:

- Cash on Delivery.
- Debit/Credit Card.
- Mobile Wallet.
- InstaPay.
Implement a backend-controlled `PaymentGateway` abstraction.

### Cash on Delivery

- Create an unpaid/pending collection payment.
- Record payment collection only through an authorized workflow.
- Keep payment state separate from order state.

### Debit/Credit cards and mobile wallets
Evaluate Egyptian payment providers such as Paymob and other licensed providers using their official documentation, merchant requirements, and actual supported payment methods.

Use hosted checkout or an approved provider SDK.

Requirements:

- Server-side payment creation.
- Secure payment sessions.
- Verified webhook signatures.
- Idempotent webhook processing.
- Backend-calculated payment amounts.
- Payment success, failure, cancellation, pending, expiration, and refund states.
- Reconciliation.
Never store raw card numbers, CVVs, card PINs, or wallet authentication secrets.

### InstaPay
Implement direct automated integration only if an officially documented, authorized merchant integration is available.

Otherwise, where permitted:

- Display configured pharmacy payment details.
- Allow entry of a transaction reference.
- Optionally allow private payment evidence upload.
- Create a pending-verification payment.
- Require authorized payment verification.
- Never mark a transfer as paid based solely on a customer-entered reference or screenshot.
Use sandbox/test environments while developing payment integrations.

Never enable unconfigured or unverified online payment methods in production.

## 24. Prescription and product eligibility
Treat prescription handling as a controlled pharmacist workflow, not an automated clinical decision.

Implement:

- Product eligibility classification.
- Private prescription upload for eligible workflows.
- Review queue.
- Pending, approved, rejected, and additional-information-required states.
- Authorized pharmacist review.
- Review notes.
- Reviewer ID and timestamp.
- Association with a specific customer, order, and product lines.
Before enabling medicine ordering in production, verify applicable Egyptian pharmacy, dispensing, online sale, delivery, advertising, and data-protection requirements with authoritative sources and appropriate professional review.

Apply these rules server-side.

Restricted and unverified products must be blocked from customer online ordering. Prescription-based workflows must remain disabled unless the pharmacy has verified that they are legally permitted and properly configured.

Never approve prescriptions automatically.

Store prescription files in private Storage buckets. Enforce short-lived authorized access, strict ownership policies, safe file-type/size validation, audit logging, and appropriate retention rules.

Use fictional documents exclusively for development and demo testing.

## 25. Order management
Reproduce the management Orders page:

- Order Status filter.
- Order list on the left.
- Prescription Review panel on the right.
- Status chips.
- Clickable order details.
Support the Figma order lifecycle:

```
New
    → Confirmed
    → Preparing
    → Out for Delivery
    → Delivered
```
Also:

- Cancelled.
Track prescription review and payment status independently.

Order details must include:

- Order number.
- Customer details limited to authorized viewers.
- Product lines and quantities.
- Prices and discounts.
- Delivery fee.
- Order total.
- Delivery address.
- Payment method/status.
- Prescription review state where relevant.
- Timeline.
- Invoice download.
- Next permitted status action.
- Cancellation action.
Enforce allowed transitions server-side. Staff must not skip required verification or pharmacist review.

Record an immutable order status history.

### Customer My Orders
Reproduce:

- Customer order list.
- Colored statuses.
- Order Tracking panel.
- Delivery progress timeline.
- Invoice download.
Display only orders owned by the authenticated customer.

Do not reproduce the prototype's demo behavior of displaying another customer's orders.

Send notifications when status changes.

## 26. Stock reservation and concurrency
This is a critical business requirement.

POS sales and online orders share pharmacy inventory.

Use PostgreSQL transactions and appropriate row locking to prevent overselling.

Define:

```
Available to sell =
Valid sellable on-hand quantity
- Active reserved quantity
```
Required workflow:

- Validate product availability.
- Reserve eligible batches atomically when a valid online order is accepted or a checkout payment reservation is necessary.
- Use configurable reservation deadlines for pending payments.
- Convert reservations into actual stock deductions at the defined fulfillment event.
- Release unused reservations after allowed cancellation, payment failure, or expiry.
- Prevent duplicate deduction when order status updates or payment webhooks are retried.
- Ensure all stock mutations remain auditable.
Implement consistent and documented inventory semantics for on-hand, reserved, available, expired, quarantined, and dispatched stock.

Never let clients directly manipulate stock balances.

Handle multiple users or devices trying to purchase the last available unit concurrently.

## 27. Reports and analytics
Preserve the Figma Reports page:

- Sales Overview chart.
- Last 7/30 Days selection.
- Financial & Inventory Summary panel.
- Export CSV button.
Show actual:

- Total sales.
- Transaction count.
- Online versus POS sales.
- Cost of goods sold.
- Gross profit.
- Recorded expenses.
- Net operational result based on recorded expenses.
- Inventory valuation at batch acquisition cost.
- Low-stock products.
- Expired units.
- Stock movements.
- Best-selling products.
- Sales by category.
- Sales by payment method.
- Purchase history.
- Returns and refunds.
Implement date-range filters and appropriate reporting time zone handling.

Store monetary values using PostgreSQL exact numeric types or integer minor units. Do not use floating-point arithmetic for financial totals.

Allow authorized users to add and categorize actual expenses.

Support CSV export with appropriate Arabic encoding and PDF report/receipt exports where supported.

Financial reports must reflect real historical price and cost snapshots, not the current product price.

## 28. Staff and audit history
Reproduce the Staff screen:

- Add Team Member button.
- Team Members panel.
- Employee name.
- Role and permission description.
- Edit action.
- Activity Log panel.
Implement:

- Staff invitations.
- Role assignment.
- Permission management.
- Branch/location assignment.
- Active/Inactive status.
- Access revocation.
Audit logs must track significant actions:

- Sales.
- Returns.
- Stock adjustments.
- Transfers.
- Product publishing.
- Price changes.
- Purchases.
- Prescription reviews.
- Order updates.
- Payment verification.
- Staff and permission changes.
- Configuration changes.
Record responsible user, action, resource, timestamp, and relevant safe before/after metadata.

Prevent unauthorized audit-log modification or deletion.

Never include passwords, tokens, raw payment credentials, or prescription contents in audit logs.

## 29. Pharmacy settings
Preserve the Figma two-panel Settings page:

### Pharmacy details

- Pharmacy display name.
- Delivery radius.
- Save Settings button.
Extend it with:

- Arabic and English pharmacy names.
- Logo.
- Contact details.
- Address.
- Map coordinates.
- Opening hours.
- Delivery configuration.
- Delivery fees.
- Payment method availability.
- Stock alert defaults.
- Expiry warning defaults.
- Invoice configuration.

### Preferences

- Arabic/English.
- Light/Dark/System theme.
- Notifications.
- Payment methods configuration.
Store business settings centrally so changes immediately affect relevant customer and staff experiences.

Store individual theme/language preferences per user.

## 30. Customer profile
Preserve the Figma Customer Details and Preferences panels.

Include:

- Name.
- Email.
- Phone number.
- Saved addresses.
- Default address.
- Profile image where appropriate.
- Update profile.
- Change password.
- Language.
- Theme.
- Notification preferences.
- Logout.
- Account/privacy controls.
Use the Figma onboarding concept:

- Welcome to GreenCare.
- Medical illustration.
- “Shop. Check out. Track.”
- Start Shopping button.
Replace Login Preview and Registration Preview with functional, secure authentication pages.

## 31. Database design
Create a normalized PostgreSQL database with UUID primary keys where appropriate, foreign keys, indexes, unique constraints, check constraints, timestamps, and enforceable access policies.

Include entities equivalent to:

### Identity and pharmacy

- profiles
- pharmacies
- branches
- pharmacy_memberships
- roles
- permissions
- role_permissions
- pharmacy_settings
- user_preferences
- customer_addresses

### Catalog

- catalog_providers
- global_products
- global_product_source_records
- categories
- therapeutic_classes
- dosage_forms
- pharmacy_products
- product_barcodes
- product_images
- product_variants

### Inventory

- stock_locations
- storage_positions
- inventory_batches
- inventory_balances
- stock_movements
- stock_transfers
- stock_transfer_items
- stock_reservations
- stock_alerts
- stock_adjustments

### Suppliers

- suppliers
- purchases
- purchase_items
- purchase_attachments

### POS

- sales
- sale_items
- sale_batch_allocations
- sale_returns
- sale_return_items
- receipts

### E-commerce

- favorites
- carts
- cart_items
- orders
- order_items
- order_status_history
- order_batch_allocations
- prescriptions
- prescription_reviews
- delivery_assignments

### Finance and operations

- payments
- payment_events
- refunds
- expenses
- notifications
- notification_preferences
- device_tokens
- audit_logs
Refine this schema to avoid unnecessary duplication while preserving all required relationships and historical records.

Design the system to support one pharmacy and a warehouse initially, with future multi-branch and multi-pharmacy expansion without a complete database rewrite.

All pharmacy-owned data must be properly tenant-scoped.

Deliver:

- Ordered Supabase SQL migrations.
- Reproducible development seed data.
- Database relationship documentation.
- ER diagram.
- RLS policy documentation.
- Database tests.
- A generated and migration-consistent `database_full_migration.sql` or equivalent complete fresh-database installation artifact.
Never drop, reset, or overwrite an existing production database without explicit authorization.

## 32. Backend security and API design
Use Supabase Row Level Security on all applicable exposed tables.

Implement server-side authorization and validation for sensitive operations.

Use database RPC functions or secure Edge Functions for:

- Initial inventory receiving.
- Stock adjustments.
- Stock transfers.
- Purchase posting.
- POS checkout.
- Cart validation.
- Order creation.
- Stock reservations.
- Order status transitions.
- Payment creation.
- Payment webhook processing.
- Payment reconciliation.
- Returns and refunds.
- Prescription review.
- Staff invitations.
- Report generation.
Use transactional database operations for atomic inventory and financial workflows.

Do not expose the Supabase service-role key, payment secrets, catalog API credentials, or private tokens in Flutter applications.

Flutter may use only appropriately public client configuration values.

Use environment-specific configuration:

- Development.
- Staging.
- Production.
Provide `.env.example` without secrets.

Implement:

- Input validation.
- Appropriate rate limiting.
- Idempotency keys.
- Structured error responses.
- Secure file access.
- Network timeout handling.
- Safe retry behavior.
- Logging with sensitive-data redaction.
- Server-verified user and pharmacy identity.
Ensure customer-facing data queries expose only explicitly permitted fields.

## 33. Real-time synchronization
Use Supabase Realtime where appropriate.

Synchronize:

- Stock levels.
- Product publication changes.
- Orders.
- Order statuses.
- Stock alerts.
- Shelf assignments.
- Dashboard statistics.
- Notifications.
Example:

When a cashier sells the final available unit, the inventory page, shelf page, dashboard, and customer storefront must refresh consistently.

When an owner publishes a product, permitted customer devices should receive the updated catalog.

Implement subscription cleanup, reconnection, event deduplication, and authoritative data refresh after reconnect.

Avoid relying exclusively on realtime events for consistency. The database remains the source of truth.

## 34. Offline behavior and error handling
Provide safe read-only caching for suitable non-sensitive data using Drift where supported.

Support:

- Previously loaded catalog data.
- Last synchronized inventory views for authorized staff.
- Clear last-sync timestamps.
- Offline indicators.
- Retry actions.
- Connection restoration.
Do not finalize sales, payments, inventory adjustments, stock transfers, or online orders offline unless a separate, explicitly designed and tested offline transaction protocol is introduced.

For the initial release, require server confirmation for these critical operations.

Never show a successful operation if the backend rejected or did not confirm it.

Do not persist sensitive prescription documents or unnecessary customer information in an unsecured local cache.

## 35. Localization and accessibility
Implement complete Arabic and English localization.

- Use ARB files.
- No hardcoded user-facing strings.
- RTL/LTR support.
- Mirror the sidebar, navigation ordering, dialogs, icons, and layouts appropriately.
- Localized categories and product information.
- Correct Arabic text shaping.
- Localized currency, date, time, and quantity formats.
- Persist preferences per user.
The Figma Arabic storefront uses a right-side sidebar and mirrored hero/content arrangement. Preserve this behavior.

The dark theme must use dark forest-green surfaces while maintaining accessible contrast. Correct any low-contrast text or controls observed in the prototype.

Support:

- Screen readers and semantic labels.
- Keyboard navigation.
- Visible keyboard focus.
- Appropriate touch targets.
- Text scaling.
- Accessible validation errors.
- Reduced-motion preferences where practical.
Implement polished loading skeletons, empty-state cards, toasts, confirmation dialogs, and consistent feedback.

## 36. Documentation and code quality
Maintain professional, readable, strongly typed code.

Add clear Arabic documentation comments using Dart `///` syntax above important new or modified classes, methods, Cubits, BLoCs, repositories, use cases, and business-critical functions.

For TypeScript/JavaScript integration functions, add organized Arabic JSDoc comments where appropriate.

Explain complicated SQL transactions, RLS policies, inventory allocation, and payment reconciliation using meaningful SQL comments.

Keep identifiers and file names in English.

Avoid unnecessary comments that simply repeat obvious code.

Create and maintain:

- `README.md`
- `AGENTS.md`
- `docs/ARCHITECTURE.md`
- `docs/FIGMA_DESIGN_AUDIT.md`
- `docs/IMPLEMENTATION_PLAN.md`
- `docs/IMPLEMENTATION_STATUS.md`
- `docs/DATABASE_SCHEMA.md`
- `docs/SECURITY.md`
- `docs/CATALOG_PROVIDERS.md`
- `docs/PAYMENT_INTEGRATIONS.md`
- `docs/BARCODE_SCANNERS.md`
- `docs/PLATFORM_COMPATIBILITY.md`
- `docs/TESTING.md`
- `docs/DEPLOYMENT.md`
Document any assumptions, external credentials, pending approvals, and integration limitations.

## 37. Development and testing data
Create development-only fictional data inspired by Figma, including:

- GreenCare Pharmacy.
- A pharmacy location and warehouse.
- Example storage positions A1–C3.
- Products across the required categories.
- Healthy stock.
- Low stock.
- Out-of-stock products.
- Near-expiry batches.
- Expired batches.
- Multiple batches of the same product.
- Draft and published listings.
- Fictional suppliers.
- Fictional staff and customer accounts.
- Sample POS sales and online orders.
Include the conceptual sample products from Figma where useful, such as fictional skincare, baby lotion, knee/wrist/elbow supports, toothpaste, shampoo, sweeteners, and medical-device listings.

All sample prices, barcodes, and medicine eligibility classifications must be clearly identified as demonstration data. Do not represent synthetic medicine data as an authoritative production catalog.

Use safe development-only account setup instructions. Never commit real credentials or automatically seed privileged demo accounts into production.

## 38. Mandatory testing
Implement automated tests covering:

### Authentication and security

- Registration and login.
- Session restoration.
- Logout and expired sessions.
- Role-based route guards.
- Customer account isolation.
- Pharmacy tenant isolation.
- Denied privilege escalation.
- RLS policies.
- Private file authorization.

### Inventory

- Receiving stock.
- Multiple batches.
- FEFO allocation.
- Expiry exclusion.
- Reservation calculation.
- Negative stock prevention.
- Two concurrent purchases of the last unit.
- Warehouse/pharmacy transfers.
- Batch and cost preservation.
- Adjustment audit records.
- Duplicate request prevention.

### Smart Shelves

- Creating positions.
- Assigning products.
- Multi-product positions.
- Drag-and-drop and Move Here workflows.
- Exact location highlighting.
- Correct stock totals.
- Safe position archival.

### Catalog and search

- Arabic/English search.
- Exact barcode lookup.
- Unknown barcode behavior.
- Provider failure.
- Duplicate import prevention.
- Draft/publish behavior.
- Custom category and product creation.
- Protection of pharmacy-specific prices and stock.

### POS and orders

- Sale totals and discounts.
- Receipt generation.
- Authorized returns.
- Order status transitions.
- Reservation release.
- No duplicate stock deduction.
- Customer-specific order history.
- Prescription/restricted item blocking.

### Delivery

- Inside-radius addresses.
- Exactly 20 km boundary.
- Outside-radius addresses.
- Changed owner radius.
- Invalid coordinates.
- Server-side fee and eligibility recalculation.

### Payments

- Successful sandbox payment.
- Failed payment.
- Pending payment.
- Invalid webhook signature.
- Duplicate webhook.
- Amount mismatch.
- Refund state.
- InstaPay pending verification.
- Prevention of unauthorized payment confirmation.

### UI and platform behavior

- All management and customer routes.
- Responsive layouts.
- Arabic RTL.
- English LTR.
- Light/dark themes.
- Dialog and form validation.
- Small-screen layouts.
- Barcode HID input.
- Camera permission fallback.
- Offline and reconnect behavior.
- Accessibility and keyboard navigation.
Create unit, widget, integration, golden, and backend tests where appropriate.

Run all applicable tests after significant implementation phases.

## 39. Implementation phases
Do not attempt to place the entire application inside a single large file or implement everything as disconnected UI mockups.

Work incrementally through these phases:

### Phase 1 — Foundation

- Inspect Figma.
- Audit environment.
- Initialize Flutter.
- Configure project structure.
- Dependencies.
- Design system.
- Responsive shell.
- Routing.
- Localization.
- Supabase configuration.
- Initial tests.

### Phase 2 — Database and authentication

- PostgreSQL schema.
- Migrations.
- RLS.
- Seed data.
- Authentication.
- Role permissions.
- Staff and customer profiles.

### Phase 3 — Catalog and inventory

- Categories.
- Product forms.
- External catalog abstractions.
- Verified provider integrations where credentials are available.
- Barcode services.
- Batch inventory.
- Stock movements.
- Transfers.
- Alerts.

### Phase 4 — Smart Shelves

- Storage hierarchy.
- Interactive shelf grids.
- Drag-and-drop.
- Search highlighting.
- Persistent position assignments.

### Phase 5 — Pharmacy operations

- Dashboard.
- POS.
- Receipts.
- Returns.
- Suppliers.
- Purchases.
- Reports.
- Staff.
- Audit logs.
- Settings.

### Phase 6 — Customer shopping

- Onboarding and authentication.
- Storefront.
- Categories.
- Product details.
- Favorites.
- Cart.
- Profile.

### Phase 7 — Orders and delivery

- Checkout.
- Address management.
- Map integration.
- Delivery coverage.
- Stock reservation.
- Order management.
- Order tracking.
- Controlled prescription review.

### Phase 8 — Payments and synchronization

- Cash on Delivery.
- Authorized payment provider sandbox integration.
- InstaPay verification workflow.
- Webhooks.
- Realtime.
- Notifications.

### Phase 9 — Final quality assurance

- Full functional review.
- Security tests.
- Database consistency checks.
- Responsive design verification.
- Figma visual comparison.
- Build verification.
- Documentation.
- Deployment instructions.
Maintain an implementation checklist and save progress in documentation so a later Copilot session can continue without losing project context.

After every phase:

1. Inspect changed files.
2. Format code.
3. Run relevant tests.
4. Run static analysis.
5. Fix regressions.
6. Update implementation documentation.
7. Record verified results and remaining blockers.
Continue to the next phase when practical. Do not stop after creating only a plan or application skeleton.

## 40. Final build verification
Execute appropriate commands:

```
flutter doctor -v
flutter pub get
dart format .
flutter analyze
flutter test
flutter build apk
flutter build web
```
Where the development host supports them, also verify:

```
flutter build windows
flutter build ios --no-codesign
```
Use platform-specific CI runners for builds that cannot run on the current host:

- Linux or appropriate runners for Android/Web.
- Windows runner for Windows desktop.
- macOS runner for iOS.
Run supported integration tests and database migration tests.

Ensure:

- No unresolved compilation errors.
- No unexpected blank screens.
- No infinite splash/loading states.
- No dead navigation routes.
- No unimplemented active buttons.
- No hardcoded production financial statistics.
- No simulated successful payments in production.
- No exposed secrets.
- No stock inconsistencies.
- No unauthorized data access.
Do not claim that a platform build or physical-device test passed unless it was actually executed successfully.

## 41. Final deliverables
At the end of implementation, provide a detailed report containing:

1. Implemented modules and functionality.
2. Project architecture summary.
3. Database tables and relationships.
4. RLS and authorization summary.
5. Figma design comparison.
6. Barcode scanner compatibility matrix.
7. Catalog provider integration status.
8. Payment provider integration status.
9. Android, iOS, Windows, and Web build results.
10. Unit, widget, integration, and backend test results.
11. Development setup instructions.
12. Safe sample-data setup instructions.
13. Required external configuration and credentials.
14. Known limitations and remaining work.
15. Production deployment and compliance prerequisites.
The final application must be a complete, maintainable, security-conscious pharmacy management and customer shopping system, not a static demonstration.

Begin by inspecting the repository and approved design, documenting the implementation plan, and creating the actual Flutter project.

Proceed phase by phase. Prioritize correct inventory, payment, authorization, and database behavior. Keep the approved design consistent across every screen.