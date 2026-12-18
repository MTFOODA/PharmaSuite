# Barcode scanners

| Platform | Intended support | Verified |
| --- | --- | --- |
| Android / iOS | Camera, permission handling, manual entry; torch/camera selection where supported | No |
| Windows | USB/Bluetooth keyboard-HID buffer, configurable terminator, manual entry | No |
| Web | Camera in secure supported contexts, keyboard-HID and manual entry | No |

Validate EAN-13, EAN-8, UPC, Code 128 and supported GS1/DataMatrix formats
against the selected package and actual hardware. Never infer batch or expiry
unless present in a supported validated code. Unknown codes must produce
explicit results and role-appropriate actions; simulation is development-only.
