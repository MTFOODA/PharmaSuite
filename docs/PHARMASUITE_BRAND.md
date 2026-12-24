# PharmaSuite brand asset

## Active refinement, 2026-12-20

The app and icon generator now consume
`frontend/greencare/assets/brand/pharmasuite-emblem-3d-v2.png` (1280px source).
The original v1 asset below is preserved. Built-in image generation **edit** mode
used the v1 image as its only reference. V2 broadens the forms, reduces small
reflections and tightens padding to make the mark more legible in headers/icons.
The Flutter widget decodes for the actual display density instead of leaving
the whole large source in memory at every small size. Raster assets still have
finite resolution; hardware/browser clarity acceptance remains pending.

Exact editing prompt:

> Refine this exact PharmaSuite brand emblem for crisp application rendering. Preserve its identity: an emerald green three-dimensional capital P formed like a rounded capsule, with a clear white pharmacy plus in its upper bowl. Produce a cleaner professional version, same recognizable silhouette and emerald palette, with restrained shallow 3D bevels and soft studio reflections, broad simple forms and sharply defined clean antialiased edges. Remove the noisy bright-green fringes, smeared contours and tiny glossy details that become muddy at 32–64px. The white plus must remain clear at small sizes. Center the emblem upright, front-facing with subtle depth, taking about 88% of image height with equal safe padding. No wording, no letters beyond the P symbol, no added symbols, no colored background, no app-device mockup, no external cast shadow. Truly transparent background with clean alpha edges. Render at the highest available quality/resolution; legibility at mobile and desktop app-header sizes is the priority.

## Original asset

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
