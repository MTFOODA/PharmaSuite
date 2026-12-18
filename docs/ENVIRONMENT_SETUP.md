# Environment setup

## Inspected host

Windows with Flutter 3.47.7 / Dart 3.13.5, Python 3.11, Docker client and
server 29.9.2, and Git are available. `flutter doctor -v` reported missing
Android SDK command-line tools and unknown license acceptance, missing Visual
Studio Desktop development with C++ components, and no detected Chrome.
Edge is available. iOS builds require a macOS host.

Install the missing SDK components through the official Android/Visual Studio
installers, then run `flutter doctor -v`; accept Android licenses interactively
only after reviewing them. The initial web and Android debug builds succeeded
despite the Android doctor warning. A Windows build could not find a suitable
Visual Studio toolchain.

The generated Android/iOS identifiers use `com.example` and must be replaced
with owner-controlled identifiers before OAuth or release. Android release
signing is deliberately not configured; do not distribute unsigned or
debug-signed packages as production releases.

## Planned configuration

The Flutter app will require an environment-specific public Supabase URL and
public client key plus HTTPS API base URL. The backend will require a private
PostgreSQL connection and trusted Supabase issuer/audience/key configuration.
OAuth and provider credentials belong in secure server or platform
configuration, never in source control. Example variable files will be added
with their implementations and must contain no real secrets.

The intended local PostgreSQL database is `pharmacy_suite_db`, with a separate
`pharmacy_suite_test_db`. Docker Compose, migrations and seed commands are not
available yet; never point tests at a real or production database.
