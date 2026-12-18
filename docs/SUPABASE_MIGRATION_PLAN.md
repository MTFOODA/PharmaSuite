# Supabase migration plan

## Latest owner decision — supersedes isolated-branch gates below

The existing project is designated for development. Additive migrations after
fresh metadata/grant inspection and non-destructive tests with isolated records
are authorized. No paid branches, infrastructure purchases, schema resets or
destructive downgrade/reapply tests. Test records must be cleaned up through
transaction rollback or by their exact known identifiers only. Do not touch
unrelated data, managed schemas or database roles. Older branch requirements
below remain historical and no longer block this authorized development work.

## Current checkpoint

The owner selected a Supabase-native architecture on 2026-12-18. The first
versioned migration creates only new `greencare` and `greencare_private`
schemas. It does not alter `public`, Auth, Storage, Vault, existing tables,
roles or records. No hosted migration has been applied.

The previously inspected application database had an empty GreenCare `public`
schema, but it contains Supabase-managed services and ordinary tables outside
that schema. A Windows-account EFS archive exists but has not been restore
tested; it is the only known full backup. Do not treat either fact as proof
that hosted DDL is safe.

## Migration review gates

Before any hosted write:

1. Recheck the target project's schemas, object names, extensions, ownership,
   grants, default privileges, RLS policies and migration history using
   read-only queries. Confirm `greencare` and `greencare_private` are absent.
2. Obtain an isolated Supabase branch or separate test project, with no
   production records. Run all SQL migrations, policy tests, RPC tests and
   rollback/reapply checks there.
3. Verify that migrations never alter Supabase-managed schemas or roles, and
   that new tables use tenant-scoped RLS, no unintended API-role writes, and
   narrowly granted RPC execution.
4. Record the existing EFS archive's unverified restore status. The owner has
   explicitly authorized deleting only that archive and checksum after the new
   Supabase configuration is verified, despite there being no alternate full
   backup. Do not delete before end-to-end configuration verification; never
   delete any other backup.
5. Review the exact migration and have the owner authorize applying it to the
   hosted application project. Record observed results and blockers.

The local Supabase CLI configuration validated with CLI 3.7.0. This verifies
the TOML structure only; it is not PostgreSQL connectivity, migration, RLS or
end-to-end configuration verification.

## Initial migration

`supabase/migrations/202612180001_catalog_foundation.sql` establishes:

- profiles linked to Supabase Auth UUIDs and tenant memberships;
- pharmacy-owned, recursive categories and custom products;
- provider provenance, origin classification, licensed-image metadata,
  ingredients, product variants, GTINs and Egyptian-market evidence;
- RLS policies scoped to active memberships and verified storefront products,
  with owner/pharmacist access to unverified global-catalog candidates;
- bounded owner/pharmacist global search by bilingual name, ingredient, brand,
  manufacturer, GTIN, product type and provider;
- RPC-only custom category/product creation and global-product selection;
  selected products require local price inputs, start as drafts, and do not
  create stock or import pharmacy-specific costs;
- publication constraints requiring verification and, for medicines,
  compliance approval.

All external provider tables start empty. This migration does not claim that a
provider has granted access, that medicines are verified, or that a catalog
integration is live.

`database/database_full_migration.sql` is a generated distribution artifact.
Use `scripts/sync_database_migration.ps1` after editing migrations and
`scripts/sync_database_migration.ps1 -Verify` in checks. Individual ordered
files in `supabase/migrations/` remain the migration history.

## Testing blockers

No Supabase isolated branch/test project or publishable client key was present
in the repository. No production SQL has been run. Until isolated credentials
are available, database integration, RLS impersonation, RPC transaction,
concurrency and Flutter-to-Supabase tests must remain explicitly unverified.
