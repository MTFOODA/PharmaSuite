# PharmaSuite brand asset

Created using the built-in image generation tool, with a transparent background.
The original output is preserved; the project copy is
`frontend/greencare/assets/brand/pharmasuite-emblem-3d.png`.

Prompt specification: a professional premium 3D pharmacy emblem for PharmaSuite,
an emerald capsule-like loop forming a stylized P, a crisp white medical plus,
polished material, soft studio lighting and restrained shadows, centered and
legible at small app-icon sizes, no lettering, no mockup, transparent background.
No third-party pharmacy logo was supplied or copied.

`PharmaSuiteBrand` combines this raster emblem with independently rendered
Manrope typography for legibility and accessibility. It is used by login,
account home, management navigation, development entry and the customer preview.

`flutter_launcher_icons` 0.14.4 generated Android standard/adaptive icons, iOS
icons, Web/PWA icons/favicon and the Windows ICO. The original alpha image is
retained; the iOS icon has an opaque light background. Reproduce using the
configuration in `frontend/greencare/pubspec.yaml`:

```text
dart run flutter_launcher_icons
```

Internal Dart package IDs, historical class names, schema `greencare` and old
migration names are intentionally retained to preserve compatibility.
