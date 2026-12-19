# EGP pricing and offers — 2026-12-19 checkpoint

The pricing foundation is applied; production shopping/POS/order integration is
**not complete**. Existing customer checkout and receipts remain isolated preview
behavior. No real sale, payment, reservation or order was added in this batch.

## Distinct values

| Value | Authority / storage |
| --- | --- |
| Community/provider price claim | Raw `global_products.source_claims`, with provider/revision attribution; unverified and never used as an official or selling price. |
| Verified official package price | `product_pricing_reviews.official_price`, EGP, package description, evidence URL and review timestamp; no client review-write grant. |
| Pharmacy purchase cost | Existing pharmacy-owned `products.purchase_cost`; source sync never writes it. |
| Regular selling price | Pharmacy-owned exact `products.selling_price`; `set_pharmacy_price` requires active owner/pharmacist membership and regulatory review. |
| Promotional price | `product_offers.promotional_price`, lower than its genuine regular-price snapshot. |
| Effective price | `quote_pharmacy_prices` computes it using server time and approved valid offers. |

All database financial values use `numeric(12,2)` or precise numeric expressions;
Dart uses integer piastres. Invalid precision, negative values, discounts at or
above the original amount and invalid schedules are rejected. No floating-point
financial calculations were introduced.

## Authorization and regulatory guard

Pricing reviews are separate from staff-entered prices. Unreviewed products
cannot be repriced/promoted by the new mutation RPCs. Medicines require a
fixed-price review; medicine promotions are denied. Publishing a medicine now
requires a reviewed official package price matching its selling price in
addition to existing verification/compliance constraints. These are conservative
defaults, not an assertion that every legal exception is implemented.

Official EDA search results for [Decision 480/2026](https://www.edaegypt.gov.eg/media/rqeezbh5/480-2026-ar.pdf)
describe notified prices and prior-approval exceptions. Full PDF retrieval failed
in this environment. Legal/clinical review of the complete current instrument,
product applicability and documented exceptions remains necessary before
relaxing restrictions. A provider's old price is never a genuine promotional
original price or an official pricing notification.

## Transactions and schedules

`set_pharmacy_price` and `save_product_offer` lock the pharmacy product, derive
the actor from `auth.uid()`, check tenant/role and append immutable audit entries.
Request keys are bound to the actor and payload; conflicting reuse is rejected.
Overlapping enabled offer windows are rejected under the same product lock.
Repricing requires disabling pending/active offers first, preventing a fabricated
strikethrough anchor. Existing offers can be disabled even if review is revoked.

Offer start/end inputs are Cairo wall-clock timestamps, converted by PostgreSQL
with `AT TIME ZONE 'Africa/Cairo'`. Storage uses `timestamptz`. Half-open intervals
include the start and exclude the end. Effective pricing returns to the regular
price at expiry without a scheduler. The server quote exposes only allowed staff
products or eligible published storefront records and does not expose costs or
private offer/audit tables. Privileged implementation bodies are in
`greencare_private`; exposed RPCs are invoker wrappers with narrow grants.

## UI and verification limits

A shared exact-EGP price label shows the genuine original price struck through
only for a valid offer. The local offer editor supports promotional price, fixed
saving, percentage, activation/deactivation and a preview. Its sample product
editor is exposed only on eligible non-medicine management-preview listings.
The sample cart's exact-price model supports offers and immutable unit-price
snapshots, verified independently in tests. Management/customer preview offer
state is not yet connected across experiences. No live discounts are created
through preview controls.

Tests cover decimal precision, deterministic discount rounding, start/expiry,
invalid discounts and immutable sample history. Hosted rolled-back SQL tests
cover RLS/grants, non-member denial, quote privacy, regulatory publication guards,
review evidence and Cairo daylight-saving conversion. Positive authorized-role,
concurrent mutation, overlap and idempotency execution tests need an approved
genuine development Auth identity; they have **not** run.

## Pricing workbench follow-up

The catalog now opens `PricingWorkbench` through an injected
`PricingWorkspaceRepository`. `PricingRepository` reads existing RLS tables with
pharmacy/product filters, separates raw reference claims from reviewed evidence
and package descriptions, and loads the latest 50 audit entries. It invokes the
existing protected mutation RPCs; no new schema, grants or review-write path.
Positive authenticated integration acceptance remains pending even though the
production adapter and presentation are implemented and contract-tested.

The workbench supports regular-price updates, applying a reviewed fixed official
price, fixed/percentage/promotional-price inputs, optional Cairo schedules,
editing, cancelling and history. Failed mutation retries retain their
payload-bound request ID. UTC schedules are displayed explicitly and require
confirming Cairo wall-clock bounds on replacement; the UI does not guess Cairo
offsets from device time. Enabled offers are not labelled currently active.

`PreviewPricingRepository` is separately injected and uses no database identity.
It preserves management edits across routes until preview exit. Undated enabled
sample offers render genuine sample originals crossed out; dated sample offers
remain scheduling demonstrations, not timezone-verified live offers. This state
is not yet shared with customer cart, storefront or POS.

Remaining: genuine authorized editor/RPC acceptance, verified price evidence
provisioning, full Cairo display/edit ergonomics, cross-experience offer state,
cart repricing notifications, server checkout/POS, immutable real order-line
snapshots/receipts/reports and their integration tests.
