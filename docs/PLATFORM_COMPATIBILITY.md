# Platform compatibility

| Target | Current implementation | Required verification |
| --- | --- | --- |
| Android | Not initialized | SDK tools/licenses, build, camera and device tests |
| iOS | Not initialized | macOS build/signing setup, camera and device tests |
| Windows | Not initialized | C++ workload, build, HID and OAuth callback tests |
| Web | Not initialized | Web build, browser camera, RTL, SPA routing and OAuth tests |

Check official package documentation before selecting each dependency. A
package must not prevent compilation on any required target; unavailable
hardware capabilities need an explicit fallback rather than simulated success.
