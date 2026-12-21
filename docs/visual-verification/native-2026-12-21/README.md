# Native build and launch verification — 2026-12-21

Owner requested Android installation/opening on the connected phone and a native
Windows build/launch. Existing accounts, hosted data and local app data remain
unchanged. No authentication credentials were entered during this device test.

## Android

Physical Android ARM64 device, Android 17/API 37. Current debug APK built with
the existing public Supabase runtime configuration and installed using `adb
install -r` without uninstalling or clearing data. Native `am start -W` reported
successful cold launch (~1.84 seconds); the process stayed alive and PharmaSuite
was observed as the resumed activity. This is launch latency, not a frame-rate
or full workflow benchmark.

The first physical run produced Impeller `Contents::SetInheritedOpacity` /
`CanAcceptOpacity` validation errors. Android glass entrances now use bounded
translation without inherited opacity; Android page transitions retain their
directional slide without fading the glass subtree. Other target platforms keep
their existing fade-through effect. Reduced-motion still removes custom motion;
Impeller remains enabled. After rebuilding/reinstalling/restarting only this app,
the fresh PID error log remained clear of Flutter/AndroidRuntime errors.

Analysis is clean; the full suite passes **136 tests**, three opt-in live skips.
The added structural regression checks Android retains blur/translation without
wrapping glass card contents in inherited Opacity. Twelve focused glass/account
checks also pass.

Actual screen inspection confirmed the login page and background/brand rendered.
Captures also contained an unrelated floating video overlay, so those private
captures are excluded from Git, not presented as clean acceptance screenshots.
Android rejects injected touch events with `INJECT_EVENTS`; no phone security
setting was weakened. Manual language/theme interaction was requested from the
owner and remains pending unless a later result is recorded. No Google consent,
password change, biometric enrollment or protected transaction was tested here.

APK: `frontend/greencare/build/app/outputs/flutter-apk/app-debug.apk`.
This is a development debug build, not a signed production-store distribution.

## Windows preparation and current boundary

The initial build failed on plugin symlink privileges. The reusable
`scripts/prepare_windows_plugins.ps1` prepares only NTFS junctions inside the
ignored `windows/flutter/ephemeral/.plugin_symlinks` folder pointing at existing
package-cache directories. It validates target identity and refuses stale links;
it deletes nothing and changes no Windows Developer Mode/security setting.
Dart recognizes the junctions as links. Re-running the helper is idempotent.

The owner explicitly approved installing missing Visual Studio build components
and confirming Administrator prompts. The signed existing Microsoft installer
added the C++ desktop workload/CMake and then ATL; the latter is required by
`flutter_secure_storage_windows`. ATL installation returned zero. No forced app
closure, automatic reboot, paid software or alternate backend was introduced.

The next native compile exposed `local_auth_windows` 2.0.2's deprecated `/await`
path with MSVC 14.52. A target-scoped CMake definition
`_SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS` is applied only to that
plugin on MSVC >=1950. It does not disable authentication, modify upstream cache
contents or globally suppress compiler warnings. Remove the compatibility shim
when upstream migrates to standard C++20 coroutines.

Final Windows x64 debug build passed (~56 seconds after dependency preparation).
Launched `build/windows/x64/runner/Debug/greencare.exe`; process 48960 remained
alive/responding, acquired a nonzero native window handle and title **PharmaSuite**.
Both redirected startup streams contain zero matched Flutter error/unhandled/
missing-plugin/network-failure entries. The application is left open, as requested.
This establishes build/launch health, not authenticated workflow acceptance.
Native/browser screenshot hosts remain unavailable, so live desktop visual
acceptance is separate from build success/process/window verification.

## Build identities

| Artifact | SHA-256 |
| --- | --- |
| Android debug APK | `18eab8d70cb3aaeb07ce6615213902e729ebf1310e139fe64e8f6ddabd343366` |
| Windows debug executable | `7b950495154181a51c959c75d2c4c44c402125894a77ef8c1962eb109f820026` |

Windows needs the accompanying DLLs and `data` directory in the build bundle;
do not distribute the EXE alone. Android was installed without clearing existing
data and left running. No hosted SQL/Auth/RLS change or credential test in this batch.

References: [Microsoft component IDs](https://learn.microsoft.com/en-us/visualstudio/install/workload-component-id-vs-community?view=visualstudio),
[upstream MSVC coroutine compatibility](https://github.com/flutter/flutter/issues/185597),
[Flutter Impeller](https://docs.flutter.dev/perf/impeller).
