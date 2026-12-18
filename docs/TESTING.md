# Testing

No application tests or builds have been run because the application does not
yet exist. Verified on 2026-12-18: `flutter --version`, `flutter doctor -v`,
`docker version`, and Git repository inspection. Doctor reported the setup
issues documented in `ENVIRONMENT_SETUP.md`.

When implemented, run targeted Flutter formatting, analysis, unit and widget
tests; backend lint and pytest; isolated PostgreSQL migrations/integration tests;
and supported platform builds. Critical tests must cover tenant and role
isolation, token verification, FEFO and expiry, simultaneous purchase of the
last unit, idempotency, refunds, delivery boundaries, webhook signatures,
payment amount mismatch, Arabic RTL and accessible responsive layouts.

Use a separate test database and fictional records only. Run Android/Web builds
when their tools are installed, Windows on a suitable Windows runner and iOS on
macOS. Record exact commands and results; do not infer device or build success.
