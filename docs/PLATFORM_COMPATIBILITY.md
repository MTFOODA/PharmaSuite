# Platform compatibility

| Target | Current implementation | Required verification |
| --- | --- | --- |
| Android | Scaffold; debug and unsigned release builds passed | SDK tools/licenses, release signing, camera and device tests |
| iOS | Scaffold only | macOS build/signing setup, camera and device tests |
| Windows | Scaffold; build failed without C++ toolchain | Install C++ workload, build, HID and OAuth callback tests |
| Web | Scaffold; build passed | Browser camera, SPA routing and OAuth tests |

Check official package documentation before selecting each dependency. A
package must not prevent compilation on any required target; unavailable
hardware capabilities need an explicit fallback rather than simulated success.
