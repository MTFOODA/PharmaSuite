# Agent handover

## Current checkpoint

- Phase: PH02, backend and database foundation.
- Last verified task: PH02-T001. Local Compose starts FastAPI and PostgreSQL;
  health and database connectivity work. The initial Flutter app displays an
  English/Arabic setup-status screen only.
- Active task: none. Next task is PH02-T002, Alembic migrations and schema.
- Prototype: both experiences and all primary navigation screens inspected;
  representative forms, desktop/mobile, English/Arabic and light/dark sampled.
  Remaining design verification is recorded in the audit.
- The API exposes only liveness and database-readiness checks; business schema,
  Alembic migrations and CI are not implemented. An isolated disposable test
  database and volume were created for verification and removed afterwards.
  Four backend tests passed; Compose persistence and unavailable-database 503
  behavior were verified. `flutter analyze` and three widget tests passed;
  web, Android debug and Android release builds passed. The
  release APK is unsigned (`apksigner` verification failed) and must not be
  distributed. Windows build failed because the Visual Studio toolchain is
  incomplete; iOS has not been built.
- Blockers: missing Android SDK command-line tools/licenses and missing Visual
  Studio C++ components; iOS builds require macOS. OAuth/provider credentials,
  legal review and production deployment authorization remain outstanding.

## Next action

Begin Alembic migration infrastructure and schema design, including isolated
migration tests and a synchronized complete SQL artifact. Read `AGENTS.md`,
the status table and current Git status first; audit remaining reference states
before implementing each product screen. The Compose user is a development
superuser and must be replaced with least-privilege production roles.
Use `git log -1` and `git status --short --branch` for current commit/branch;
do not assume this document's recorded initial commit is still HEAD.
