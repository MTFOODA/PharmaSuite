# Complete PharmaSuite pharmacy operations and isolated development scenarios

Base: `main`; head: `development/supabase-runtime`; state: Draft.

The branch moves the app to Flutter/Supabase with admin-provisioned accounts,
initial-password changes, optional Google linking and Android biometric unlock.
It adds the approved pharmaceutical Light/Dark glass system, generated artwork,
refined preserved 3D branding, responsive navigation and accessible motion across
the existing 17 destinations. Real account/customer access preserves identity;
no public registration, anonymous management or privileged frontend credentials.

The authenticated pharmacy workspace now connects dashboard/chart, POS,
orders/immutable receipts, alerts/reports, owner settings, stock transfers,
inventory, shelves, suppliers, receiving and catalog to protected Supabase RPCs.
POS validates current server prices and availability, uses transactional FEFO,
keeps immutable line snapshots and audits stock. Idempotency survives uncertain
response retries in the active session; stale quotes recalculate and require
explicit confirmation. Training revenue stays separate from genuine revenue.
Real medicine dispensing and full customer checkout remain incomplete/gated.

Fifteen additive migrations preserve the existing project and 43 RLS tables.
New endpoints are invoker wrappers over role/tenant-checked private functions.
Synthetic inventory cannot be published, regardless of later verification flags.
No schema reset, RLS weakening, paid infrastructure or DNS change.

Following explicit approval of a real owner mailbox, existing Hussam El-Dine and
new El-Shaab each contain 130 labelled demo products (100 unverified bilingual
pharmaceutical candidates plus 30 synthetic care/supply items), 520 batches and
balances, 260 occupied positions, two locations, three synthetic suppliers and
12 purchase invoices. SKUs, lots, quantities and EGP prices are tenant-specific.
Existing hussam account/password preserved; elshaab is owner of El-Shaab only and
must change its random initial password. The credential is local DPAPI ciphertext,
never source/logs. Seed reruns are idempotent. Community data is not authoritative
Egyptian market/registration/regulated-price evidence, and images are placeholders.

Mobile/mobile-web dashboard metrics now stay two per row; three-item alert/order
previews open complete protected bilingual search/filter pages with server totals
and pagination. Shared PharmaIcon adopts pinned CC0 3dicons assets plus dimensional
precision controls/high-contrast fallback across the existing presentation modules.

Native sessions now persist in OS secure storage while Web keeps SDK browser
storage. Same-pharmacy staff switching verifies the chosen password, checks both
memberships, audits the actor/target and clears prior account UI/biometrics without
signing out other devices. All theme controls switch sun/moon, and Google buttons
use the official mark. Six actual Edge-handler mocked-network tests join CI.

Follow-up fixes durable native login writes, removes mixed Android storage
algorithms, and requests fresh biometrics for every unlock. Saved-session lock
cannot be bypassed by refresh/Google. Windows custom callback activation reuses
the PKCE engine; actual authenticated close/reopen restores the session. Compact
headers stay horizontal and the language action uses a recognizable glyph.

Validation: clean analysis; 189 tests pass / three opt-in live skips; final Web
release, Android debug and Windows debug builds pass. Android updated in place
and opened; responsive native Windows app opened with clear startup error logs.
Hosted rollback tests cover 65-row search/paging/tenant isolation as well as FEFO,
reservations, expiry/quarantine, exact prices, oversell rollback, transfers,
idempotency, tenant isolation and immutable history. Actual scenario bilingual/
SKU searches, ledger reconciliation and new-owner Auth/gating pass. Two competing
DEMO requests produce one committed training sale and one stock rejection. Hussam
has six synthetic orders; El-Shaab has zero while its initial-password gate is active.

Existing Worker deployment, HTTP byte checks and remote CI evidence are in the
handover. Prior 92 before/after widget images plus 24 operational viewport/theme/
language renders are labelled test evidence. Direct browser/Figma comparison,
recordings, hardware performance, Google consent and biometrics remain pending.
iOS requires macOS. Full persistent customer
checkout/favorites and complete order processing remain follow-up work; no all-screen
visual parity or verified national medicine database is claimed.

The connector previously returned 403 creating a PR. Preserve repository
protections; do not force push or merge. Use the available normal comparison:
https://github.com/MTFOODA/PharmaSuite/compare/main...development/supabase-runtime?expand=1
