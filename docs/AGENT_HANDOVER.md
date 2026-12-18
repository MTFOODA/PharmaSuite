# Agent handover

## Current checkpoint

- Phases: PH04 catalog and inventory.
- Last verified subtask: PH08-T001A. GitHub Actions run `50322746304`
  succeeded at `17e6e08`: 71 tests passed, with one intentional SQLite
  concurrency skip. It migrated a disposable PostgreSQL database and used
  pinned Node 24 actions. This does not verify platform builds or release.
- Previously verified: PH03-T001B. The authenticated subject can create and
  read only its own profile. Creation is idempotent, commits before success,
  rejects unexpected fields and creates no membership. Concurrent PostgreSQL
  retries and transaction/commit failures were tested. Profile editing and
  Supabase account creation are not implemented.
- Previously verified: PH03-T001A. The authenticated subject can list and
  read only its active pharmacy memberships; a reusable explicit-role guard
  is tested. Role changes and deactivation are observed on the next request.
  The parent task PH03-T001 remains in progress: registration, sign-in,
  session-revocation policy, staff invitations, operational permissions and a
  live-project token test remain.
- Migration status: revision `20261218_02` is the Alembic head. Upgrade,
  downgrade-to-`20261218_01`, and re-upgrade passed in a disposable PostgreSQL
  17 database. The complete backend suite passed 77 tests with one intentional
  SQLite-only concurrency skip. Generated SQL is synchronized. No existing
  database was reset or modified.
- Prototype: both experiences and all primary navigation screens inspected;
  representative forms, desktop/mobile, English/Arabic and light/dark sampled.
  Remaining design verification is recorded in the audit.
- The API exposes liveness, database-readiness, verified identity, self-profile
  provisioning and read-only active membership discovery. Remaining business
  schema, sign-in and operational authorization are not implemented. Backend
  CI has passed remotely. Disposable test
  databases and volumes were created for verification and removed afterwards.
  The latest run passed 71 backend tests with one intentional SQLite-only
  concurrency skip, using SQLite and disposable PostgreSQL; Python compilation
  passed. Earlier Compose persistence
  and unavailable-database 503
  behavior were verified. `flutter analyze` and three widget tests passed;
  web, Android debug and Android release builds passed. The
  release APK is unsigned (`apksigner` verification failed) and must not be
  distributed. Windows build failed because the Visual Studio toolchain is
  incomplete; iOS has not been built.
- Blockers: missing Android SDK command-line tools/licenses and missing Visual
  Studio C++ components; iOS builds require macOS. OAuth/provider credentials,
  legal review and production deployment authorization remain outstanding.

## Next action

PH04-T001 schema work passed. PH04-T001B is active: implement category,
product and barcode APIs with pharmacy role checks inside write transactions.
Keep custom products in draft and reject publishing unverified medicines.
Then implement inventory receiving, FEFO availability, shelves, alerts and
transfers. External catalog integration is blocked until the owner provides
licensed source documentation, authorized access terms and any required
credentials. Do not enable payments or regulated medicine ordering.

Latest verified repository commit before the active schema checkpoint was
`d9d7ee4f2af3092144d139c078f0fe6b3dad249d` on `main`; check `git log -1` and
`git status --short --branch` before resuming. Migration head is
`20261218_02`. Backend validation: `backend\.venv\Scripts\python -m pytest
backend\tests -q -rs`; use a newly created, uniquely named
`greencare_test_` PostgreSQL database for schema and transaction tests. The
latest disposable PostgreSQL run passed 77 tests with one intentional SQLite
concurrency skip. No existing database was reset or modified.

Authentication follow-up is still blocked only for live provider verification:
the owner must provide public client configuration, approved redirect URLs, and
a controlled test account. Google OAuth additionally needs authorized Google
Cloud client IDs and platform configuration. Windows C++ tooling is incomplete,
iOS build verification requires macOS, and no unsigned release is distributable.
