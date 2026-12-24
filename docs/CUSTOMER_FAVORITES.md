# Account-persistent pharmacy favorites

Implemented 2026-12-24 in the real customer view, preserving the account used to
enter it. Staff/admin can browse as a customer without changing their identity.
Use the heart to save/remove; Favorites filters the chosen pharmacy, supports
Arabic/English search and server pagination, and survives page/app recreation.

The existing `greencare.favorites` table is reused. Migration
`20261224043348_customer_favorites` adds narrow invoker RPCs over private checked
bodies, no new table or anonymous management grant. Identity is server-derived;
an active account without the initial-password gate is required. Direct writes
remain revoked and existing self-read RLS stays enabled. Ownership is account +
pharmacy + product, so another account cannot read/delete the user's bookmarks.

`set_customer_favorite` accepts an absolute desired boolean (not a server toggle).
Upsert/delete plus a per-account/product transaction lock makes repeated requests
safe. Flutter serializes repeated taps and retains the desired value after an
unknown network response; retry sends that same value. Switching pharmacy or
account cannot apply an older response to the new screen. No password, token or
additional identity is cached for this feature.

The shop and Favorites use a shared safe projection. Existing storefront RPC
signature remains compatible, delegating to that projection. Favorites filtering
happens before pagination; current EGP regular/effective prices, active offers and
available quantities are computed by the existing server foundations. The client
does not retain stale favorite prices. Unpublished/unverified/restricted medicine
and synthetic scenario products are hidden. Removing a previously unpublished
bookmark remains safe and idempotent through the protected API.

Validation: hosted rollback fixture checks save/retry/dedup, 45 records across
two pages, bilingual search, changed prices, account isolation, wrong pharmacy,
unpublished hiding and missing identity. Postflight: 17 migrations, zero leftover
fixtures, missing RLS, unintended direct writes or unsafe new functions. Both new
anonymous RPC calls return 401/42501 through the real Data API. No existing owner,
inventory or real published product was changed; fixtures never commit.

Flutter tests cover persistence across Cubits, ambiguous save retry, repeated
taps, stale pharmacy responses, navigation and all viewport/theme/language cases.
[Widget captures and acceptance limits](visual-verification/favorites-2026-12-24/README.md).
These do not establish live Figma parity. Physical mobile testing is deferred.
Full customer cart/checkout/order processing and authoritative licensed Egyptian
catalog coverage remain independent incomplete workflows.
