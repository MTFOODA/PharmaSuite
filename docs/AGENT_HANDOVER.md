# Agent handover

## Current checkpoint

- Phases: PH03 authentication and authorization; PH08 backend CI.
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
- Migration status: revision `20261218_01` is still the Alembic head; this
  subtask made no schema changes. The test suite applied it to a disposable
  PostgreSQL 17 database and removed the container after testing. No existing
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

PH08-T001A started from clean `main` at
`b600219d6bb3f4dc5485c1465cce79295c18d392` and passed GitHub run
`50322746304` at `17e6e08255052e2f34493b55f5736005723f78d3`. Use
`git log -1` for the latest checkpoint. Next, continue PH03-T001 with real
Supabase email authentication and session handling using the official Flutter
SDK; add a task checkpoint and tests first. The public Supabase client key,
allowed redirects and a controlled test account are needed for live
verification. Do not infer platform or release readiness.

PH03-T001B started from clean `main` at
`2296d992564296792ec5ce8f5d83d15fadfea393`. It has no schema changes; see
`git log -1` for the resulting checkpoint. Continue PH03-T001 with real
Supabase registration/login and session handling where independently testable.
Public Supabase configuration and live credentials are still required for
end-to-end verification; do not treat profile provisioning as account creation.

PH03-T001A started from `main` at
`2e99fe62aadd3688f85bdf6677214a19cb7f2122`; use `git log -1` and
`git status --short --branch` to identify the resulting checkpoint and any
subsequent work. Next, continue PH03-T001 with an independently testable
authentication workflow or proceed with an independent foundation task while
live Supabase and OAuth configuration remain unavailable. Before implementing
each task, record its plan/status here and in the status table. For backend
verification run `backend\.venv\Scripts\python -m pytest backend\tests -q`;
see `TESTING.md` for the additional disposable PostgreSQL cases.

Verify the actual project's signing algorithm and a real access token without
exposing credentials. Define the session-revocation policy before production.
Design and test business schema incrementally and keep the generated SQL
artifact synchronized. Future write endpoints must authorize within the same
properly locked transaction; the current read-only guard does not do so.
Audit remaining reference states before implementing each product screen.
The Compose user is a development superuser and must be replaced with
least-privilege production roles.
