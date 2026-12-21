# Platform compatibility

| Target | Current implementation | Required verification |
| --- | --- | --- |
| Android | Current debug APK built, updated in place and cold-launched on physical Android 17/ARM64; fresh startup error log clear after Impeller-safe motion change | Manual language/theme/device workflow acceptance, release signing, camera/biometrics/OAuth |
| iOS | Scaffold only | macOS build/signing setup, camera and device tests |
| Windows | Current native x64 debug build passes; PharmaSuite window launched and remains responsive; no startup errors | Direct visual/hardware interaction, HID and OAuth callback tests; production packaging/signing |
| Web | Scaffold; build passed | Browser camera, SPA routing and OAuth tests |

Check official package documentation before selecting each dependency. A
package must not prevent compilation on any required target; unavailable
hardware capabilities need an explicit fallback rather than simulated success.

2026-12-21 native build notes: owner-approved C++/CMake/ATL components were added
to the existing Visual Studio 2026 installation. Local plugin junctions avoid
requiring a Windows Developer Mode change; run `scripts/prepare_windows_plugins.ps1`
from repository root when links are missing. Target-scoped MSVC 14.5x compatibility
definition is documented in the [native report](visual-verification/native-2026-12-21/README.md).
