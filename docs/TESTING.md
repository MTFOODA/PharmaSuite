# Testing

Verified on 2026-12-18: `flutter --version`, `flutter doctor -v`, `docker
version`, `flutter pub get`, `flutter gen-l10n`, `flutter analyze` and three
widget tests. `flutter build web`, `flutter build apk --debug` and `flutter
build apk` succeeded. The release APK is unsigned: `apksigner verify` failed,
so it must not be distributed. `flutter build windows` failed because the
Visual Studio toolchain was unavailable. No iOS or physical-device test has
run. Doctor reported the setup issues documented in `ENVIRONMENT_SETUP.md`.

The isolated backend environment passed `python -m pip check`, 22 pytest
cases and `python -m compileall`. A uniquely named temporary Compose project
passed startup, liveness, readiness, PostgreSQL persistence across restart,
special-character password handling and readiness HTTP 503 after database
shutdown. An isolated migration test verified initial upgrade, role, uniqueness
and foreign-key constraints, inactive membership defaults, downgrade,
re-upgrade and fresh installation from generated SQL. Test containers and
volumes were removed. Authentication tests exercised ES256/RS256 signatures,
invalid claims, unavailable key discovery and fail-closed responses using
generated test keys; an unauthenticated Compose request returned 401. No real
Supabase user token was tested. This is not a full security audit,
business-inventory test or production deployment test.

When implemented, run targeted Flutter formatting, analysis, unit and widget
tests; backend lint and pytest; isolated PostgreSQL migrations/integration tests;
and supported platform builds. Critical tests must cover tenant and role
isolation, token verification, FEFO and expiry, simultaneous purchase of the
last unit, idempotency, refunds, delivery boundaries, webhook signatures,
payment amount mismatch, Arabic RTL and accessible responsive layouts.

Use a separate test database and fictional records only. Run Android/Web builds
when their tools are installed, Windows on a suitable Windows runner and iOS on
macOS. Record exact commands and results; do not infer device or build success.
