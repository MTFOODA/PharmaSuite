# Pharmacy development scenarios — 2026-12-21

## Current delivery boundary

Existing pharmacy Hussam El-Dine (`45174c75-9140-4eab-ada8-cd67fbf95f7a`) and
owner `hussam` were located. Neither account nor password is recreated/reset.
The owner explicitly approved `elshaab` creation using a real private mailbox
after an initial fake-email proposal was rejected before execution. Secure
provisioning is complete with one pharmacy-owner membership, no admin rights and
mandatory first-password change. Its existing isolated pharmacy is now
El-Shaab Pharmacy / صيدلية الشعب (`887e0c3b-7d8e-4ee2-8e1b-02fff60b6507`).

Both pharmacies are populated in the hosted development project. Each has 130
products (100 bilingual pharmaceutical candidates + 30 generic care/supply
items), 520 batches/balances, 260 occupied positions, two locations, three
synthetic suppliers and 12 purchase invoices. Hussam has six training orders;
El-Shaab has zero until its owner completes first-password change. Snapshot units
after concurrency testing: Hussam 14,352; El-Shaab 14,410. These are synthetic
development stock figures, not commercial availability or verified prices.

## Implemented runtime integration

- Real pharmacy dashboard, exact revenue summaries and daily chart, distinct
  commercial/training revenue, recent orders/immutable receipt dialog, stock
  alerts, reports and period selection through protected `pharmacy_workspace`.
- POS search/pagination, explicit training switch, bounded basket quantities,
  server-derived active prices, quote-change notification/recalculation,
  idempotent cash sale RPC, FEFO allocations and stock movements. Unknown network
  responses retain the request key and freeze basket editing until retry.
- Genuine POS accepts reviewed/published non-medicine retail products only.
  Real medicine dispensing is intentionally blocked pending verified clinical/
  prescription/regulatory review. Training mode accepts only tagged demo items;
  it creates a labelled synthetic transaction, not a real payment.
- Sales-floor stock only is consumed by POS. Warehouse stock remains independent.
  Reservations, expired/quarantined batches and inactive locations are excluded.
- Inventory shows SKU/demo provenance and zero saleable quantity for expired or
  quarantined batches. Transfer dialog/RPC preserves total quantities and audits
  both sides. Shelves now paginate all balances instead of silently stopping at
  100, and use commercial-name/normalized Arabic-only ordering.
- Persistent owner-only pharmacy settings, Cairo/EGP constants and idempotent
  save; staff/account security and existing location creation remain accessible.
- All new screens reuse the existing shared glass palette, artwork, typography,
  responsive sidebar/bottom navigation, dialogs and reduced-motion transitions.
  Current package listings rechecked: animations 3.0.0, flutter_animate 4.5.2,
  Rive 0.14.11, Lottie 3.8.2. Existing official animations dependency is retained.

## Seed contract

`scripts/seed_pharmacy_scenarios.mjs` reuses 100 distinct bilingual community
catalog candidates distributed across commercial names, filtered for strength
and pharmaceutical forms. Those identities/manufacturers are **unverified**;
no Egyptian market/registration/regulated-price claim is made. It adds 30
explicitly synthetic generic care/supply items in ten tenant category groups
under a labelled training parent. Images use visibly identified placeholders;
no fabricated package photo, licensed manufacturer or barcode is invented.

Each pharmacy gets distinct tenant IDs, SKUs (`PS-DEMO-H-*` / `PS-DEMO-S-*`), EGP
prices/costs, thresholds, lots and quantities. Two locations each contain medicine
and care cabinets, alphabetical trade-name shelves and one physical drawer per
product. Arabic-only names have explicit Arabic letter groups. Care products are
grouped by category then alphabetically. Two expiry cohorts per product/location
give 520 batches/balances and 260 occupied positions per pharmacy. Three visibly
fictional suppliers and 12 purchase invoices reconcile to initial stock. Initial
purchase imports are audited to the existing platform administrator. Five initial
Hussam training sales plus one concurrent-request success consume eligible floor
batches only. The new owner cannot perform these mutations before first password
change. Real storefront publication remains prohibited by a database constraint:
demo items stay unverified/draft, not falsely verified or sold to customers.

Tag: `ps-training-20261221-v1`. Deterministic identities and transactional seed
make reruns skip a complete scenario; partial state raises an error, never
overwrites genuine records. Existing non-demo catalog selections remain protected
by their current uniqueness constraints. Missing authorized sources/real prices
remain missing; community reference data is not promoted by seeding.

## Secure provisioning and modes

The owner account uses existing reserve/find/finish provisioning RPCs and the
Auth Admin API. No direct `auth.users` writes. Public signup/RLS remain unchanged.
The real owner mailbox supplied privately is not committed to this documentation.
A new random password is
stored only as Windows DPAPI ciphertext in ignored `supabase/.temp/`; it is never
printed, committed or sent in command arguments. An existing account is reused
without password change. No admin bootstrap or existing-owner password test is
rerun. The new initial credential was tested once through username login, Auth
`/user` and account context; only that test session was signed out. The initial
password requirement correctly denies workspace/POS RPCs until changed.

Commands require the existing authenticated CLI path in `SUPABASE_CLI_PATH`:

```text
node scripts/seed_pharmacy_scenarios.mjs             # read-only preflight
node scripts/seed_pharmacy_scenarios.mjs --validate  # existing Hussam only, ROLLBACK
node scripts/seed_pharmacy_scenarios.mjs --apply     # approved scenario; idempotent rerun
node scripts/verify_pharmacy_scenarios.mjs           # read-only tenant/ledger checks
node scripts/verify_pharmacy_scenarios.mjs --concurrency # explicit DEMO stock test
```

Creation requires an explicitly approved owner email in
`PHARMASUITE_ELSHAAB_EMAIL`; there is no fake-email fallback. Existing owner
accounts are reused without reset. No password is accepted in source.
The concurrency test uses fixed request keys: it commits one labelled training
sale once, expects the competing stock rejection, and skips repeat consumption.

### Initial password, on the owner's Windows computer only

The ignored local file `supabase/.temp/elshaab-initial-password.dpapi` is bound to
the Windows user who provisioned it. To copy the initial password to the clipboard
without printing it, run the following manually from the repository root:

```powershell
$temporarySecret = (Get-Content -LiteralPath 'supabase/.temp/elshaab-initial-password.dpapi' -Raw).Trim() | ConvertTo-SecureString
Set-Clipboard -Value ([System.Management.Automation.PSCredential]::new('elshaab', $temporarySecret)).GetNetworkCredential().Password
Remove-Variable temporarySecret
```

Sign in as `elshaab`, paste the initial password, then complete the mandatory
old/new password form. Clear the clipboard afterward with `Set-Clipboard -Value ''`.
Optional Google linking belongs to that same account after activation; consent
acceptance still needs the owner. Never paste the credential into chat/CI/Git.

## Actual database verification

Three additive migrations applied after hosted-state/RLS inspection and individual
dry-runs. Existing ten migrations were preserved; no Vault/Storage/public/Auth
configuration or existing genuine inventory was changed. All application tables
remain RLS protected; exposed RPCs are invoker wrappers around private, explicitly
role-checked functions with empty search paths and no anonymous execution.

`supabase/tests/operations_development.sql` passed on the hosted development
project and rolled back: exact totals, reservations, FEFO, quarantine/expiry,
warehouse exclusion, idempotent retry, stale-price rejection, oversell rollback,
transfer conservation, cross-tenant denial and immutable historical snapshots.
Seed validation ran twice within one rollback transaction: 130 products (100
pharmaceutical candidates + 30 synthetic care/supply), 520 batches/balances,
260 occupied positions and five demo orders; rerun did not duplicate them.
Validation preserved pre-existing record counts. The separately approved creation
then used Auth Admin and existing provisioning RPCs; permanent seeding succeeded
without clearing the new-owner gate. The seed's initial owner-level receiving
attempt correctly failed that gate and rolled back all application rows; the
maintenance import records authorized synthetic initial receipts to the admin.
Rerun after population created no duplicate records or accounts.

Hosted two-way tenant denial, bilingual/SKU searches, physical positions and
movement-ledger reconciliation pass for the actual populated scenario. Two real
concurrent database requests against tagged Hussam training stock produced one
committed demo sale and one insufficient-stock rejection; remaining quantity was
exact. The successful row is retained as requested synthetic scenario history.
An additional test confirms demo stock cannot be published even if review flags
were changed later. All 43 application tables have RLS; new RPC anonymous grants
and exposed application definer bodies remain zero.

Security advisors report existing `public.rls_auto_enable` execution grants and
disabled leaked-password protection. These pre-existing unrelated public/Auth
settings were not modified. Extended load testing, device biometrics,
Google consent and full customer checkout remain separate acceptance work.

## Visual acceptance and delivery

Figma is the structure/interaction reference; the attached Light/Dark artwork is
the palette/material reference. Direct browser/native hosts are unavailable
(native pipe error 2; browser access host unavailable), and web retrieval of both
requested app/Figma URLs failed. Exact live reference/animation parity remains
pending. New responsive widget renders use labelled fictional test repositories;
they must not be represented as seeded production data or live screenshots.
Final source analysis is clean; 135 tests pass / three opt-in live skips; final
Web release and Android debug builds pass. 24 new dashboard/POS widget renders
cover all three requested viewports, English/Arabic, Light/Dark. Actual deployment
and CI evidence is recorded in the handover.
Implementation `51ac325` is pushed; remote
[CI run 50840022732](https://github.com/MTFOODA/PharmaSuite/actions/runs/50840022732)
passed every step. Worker version `7e41ba3e-803c-410f-b606-0dff6449aa24` is live;
nine HTTP/asset checks match local release bytes, including operational integration
names in the JS bundle. No private email/password/key/token is included here.
Windows still needs host symlink support; iOS needs macOS. Offline request-key
persistence across a browser/app restart is not yet implemented; unknown outcomes
must be resolved by same-request retry or ledger inspection before another sale.
