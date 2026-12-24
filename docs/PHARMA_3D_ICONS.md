# PharmaSuite shared semantic icons

## Current owner direction — 2026-12-23

`PharmaIcon` now renders recognizable original outlined glyphs using IconTheme
size, opacity and semantic colors. Decorative 3D pictures and extruded/shader
effects were removed from interface controls; their unused asset directory is no
longer bundled. The PharmaSuite emblem and transparent official Google G remain.
Sun/moon indicates the destination theme; language uses the translation glyph.
No runtime 3D engine or icon animation dependency is needed. This supersedes the
historical implementation below. All new controls must use this shared entry.

[Current captures and acceptance limits](visual-verification/refinement-2026-12-23/README.md).

## Historical dimensional artwork (retained provenance)

2026-12-22 language correction: the runtime language action uses the recognizable
translation glyph through PharmaIcon and a destination-language tooltip. Removed
the explorer image mapping from Icons.language; unmatched controls retain their
meaningful dimensional glyph instead of an unrelated decorative object.

2026-12-22 correction: every theme toggle uses `PharmaThemeIcon` (sun for light
action, moon for dark action). Google provider buttons use `PharmaIcon.google`
with Google's official unmodified mark, an explicit provider-brand exception.
Owner follow-up removes the white wrapper around that transparent PNG in both
themes. Retain the original G artwork; no replacement 3D provider logo is needed.
See [shared device account details](SHARED_DEVICE_ACCOUNTS.md).

Implemented 2026-12-21/22, following the owner's mobile dashboard feedback.
Use `PharmaIcon(Icons.…, size: …, semanticLabel: …)` in every new presentation
widget, including dropdown and segmented-button indicators. Keep native
IconButton/ListTile/button callbacks, tooltips and focus behavior intact.
`lib/app/pharma_icon.dart` is the only application entry point for icon rendering;
the source-coverage test prevents new direct `Icon(...)` calls outside it.
The registry is deliberately final/unmodifiable rather than a const map:
IconData equality cannot be used as const-map keys. The resumed analyzer failure
was fixed there; do not reintroduce the const-key error.

## Source and licensing

Selected **3dicons v1**, Vijay Verma / realvjy: actual rendered Blender artwork,
not a flat glyph font advertised as 3D. The [official site](https://3dicons.co/)
identifies the free collection as CC0, including commercial use. The selected
v1 files come from the [official repository](https://github.com/realvjy/3dicons)
at revision `8884d59e68a7bae0e0e2163af5b6c2ad992c01c8`.
Newer premium collections/editor access were not purchased or bypassed.

31 local transparent PNGs total **2,379,940 bytes**. The full CC0 license and
per-file source URL, byte count and SHA-256 are committed beside them in
`frontend/greencare/assets/icons3d/`. `scripts/vendor_3dicons.mjs` reproduces the
selection from the pinned metadata, checks the CDN origin and PNG signatures,
and records provenance. Do not substitute unaudited remotely loaded images.

Flat font packs such as Icons Plus are useful for glyph coverage but do not
provide the requested rendered 3D appearance. A runtime 3D engine, model viewer,
Rive or Lottie dependency would add unnecessary rendering cost for static icons.
No new Flutter package or platform plugin is needed for these local images.

## Rendering and accessibility

- Shared registry maps navigation, stock, products, people, money, settings,
  theme and other supported concepts to actual pre-rendered 3D assets.
- Precision actions without a matching asset (arrows, close, logout, fingerprint,
  warning/verification controls) retain their recognizable original shape with
  a small extruded edge and top-lit shader. These are dimensional glyphs, **not
  Blender-rendered assets**. Do not map an unrelated picture merely for coverage.
- High-contrast accessibility uses clear original glyphs and semantic colors.
  Native SDK-internal picker/check/radio glyphs are not globally intercepted.
- Size follows IconTheme; optional semantics remain available. Images are
  decorative inside existing labelled controls and inherit disabled opacity.
- Decode size follows device pixel ratio with a 256px cache cap. The artwork is
  offline, cached by Flutter, and has no timer, animation loop or network request.
- Keep the existing PharmaSuite brand emblem unchanged. This icon collection is
  interface artwork, not product evidence or pharmacy branding.

Visual/hardware acceptance remains distinct from asset existence, widget checks
and builds. See the [compact dashboard report](visual-verification/compact-2026-12-21/README.md).
