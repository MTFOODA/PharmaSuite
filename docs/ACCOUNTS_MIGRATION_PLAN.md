# PharmaSuite accounts and operations migration

Owner authorization, 2026-12-19/20: implement real account provisioning, password
and Google sign-in/linking, Android biometric session unlock and deploy to the
existing `pharmasuite` Worker. Final authentication deferral is superseded.

Read-only CLI inspection found the seven existing migrations, 15 RLS tables,
zero pharmacies/memberships and private elevated RPC bodies. Keep them; no reset,
Docker, separate database, paid branch or deletion of unrelated objects.

Add three generated migrations:

- Accounts, platform administrator membership, provisioning requests, immutable
  account audit and login throttling. Passwords remain exclusively in Supabase
  Auth. Provisioning endpoints derive the actor from `/auth/v1/user`; service
  RPCs cannot be called by ordinary users. Owner scope excludes platform admin
  and owner creation. Temporary-password users cannot use management RPCs.
- Pharmacy locations/hierarchy, suppliers, purchases/lines, batches, balances,
  immutable stock ledger, operation request IDs, settings, addresses, favorites,
  carts/lines, orders/immutable price lines/allocations/events, payment attempts,
  receipts, prescription references, catalog reviews and notifications. Composite
  foreign keys enforce tenant boundaries; all tables enable RLS and deny direct
  client writes. Merely creating tables does not complete their UI/workflows.
- Protected supplier/location/storage/receiving/inventory/overview RPCs and a
  storefront projection without purchase costs. Existing pricing RPCs remain.
  Purchasing is atomic, exact EGP and request-idempotent. Expiry uses Cairo dates.

Before applying: build a combined transaction from these files, run the committed
schema/grant checks, and roll it back. Review CLI dry-run and apply only the three
new migrations with recorded history. Re-check tables, grants and advisors.
No schema rollback/reapply, Auth-table SQL writes or fixture identity fabrication.

Auth configuration changes declare only signup=false, manual linking=true,
email confirmations=false and the new app callback URLs. Preserve the existing
Google client ID/secret and nonce checks. Accounts are provisioned through Auth
Admin with email_confirm=true; no public self-registration or confirmation email.
Google consent is still Google's required interactive identity proof.

Bootstrap only the explicitly requested fooda identity using the owner's chosen
password in process memory. Never save it in source, config, artifacts or logs.
Force a change on first login. Do not use a default privileged password in Flutter.

Remaining acceptance must be reported separately: actual hosted mutations and
tenant denial, Google consent/callback, Android hardware biometrics, native builds,
transaction workflows beyond receiving, and all-screen visual parity.

## Execution evidence, 2026-12-20

All three migrations applied after combined-transaction schema/grant checks
passed and rolled back. Hosted history matches all ten files. Postflight: 43 RLS
tables, zero unprotected tables, zero exposed app definer bodies. Positive receiving,
hierarchy/idempotency and tenant/role/provisioning checks passed using three tagged
real Auth identities and rolled-back app fixtures; the identities were removed
and zero test records remain. No paid test branch. Thirteen hosted Auth/login/
initial-change negative checks pass. Google consent, successful password change
on a disposable account and Android hardware unlock remain distinct acceptance
items. The actual owner's password was not changed by tests.
