# Continue Flutter/Supabase runtime, pricing and animated storage

Base: `main`

Head: `development/supabase-runtime`

State: Draft

The branch moves the existing Flutter application toward its Supabase runtime,
adds attributed Egyptian community catalog search/synchronization and protected
pharmacy pricing foundations, and expands the 17-route development preview.
Final authentication remains deferred and real identity/RLS requirements remain
enforced. No paid infrastructure, production deployment or main merge is included.

The pricing workbench separates provider claims from reviewed package evidence,
supports permitted regular-price updates, discount previews, Cairo schedules,
offer editing/cancellation and audit history through existing protected RPCs.
The latest presentation batch adds centralized accessible motion, persistent
sidebar collapse and an explicit searchable cabinet/shelf/drawer hierarchy with
local naming/classification and animated product-location reveal. Storage editing
is an injected temporary preview implementation; it does not move real stock.

Validation: clean Flutter analysis, exact CI format check, 70 local tests passed
with three opt-in live checks skipped, and 16 final focused checks passed.
Debug Web and Android builds passed. Windows stopped at the existing plugin
symlink/Developer Mode requirement; iOS needs macOS. The combined SQL artifact
matches all seven existing migrations. No database change in the two latest UI
batches. Remote CI for code checkpoint `eda84d0` passed:
https://github.com/MTFOODA/Pharmacy-Suite/actions/runs/50522323994.

Keep this as a draft: direct latest-Figma comparison and animation acceptance
remain pending because browser/native visual tools are unavailable. Twelve
clearly labelled widget renders and a 17-screen pending checklist are under
`docs/visual-verification/`. The 1,000 community medicine candidates are unverified;
authoritative product/price evidence, pharmacist review transitions, genuine
authorized concurrency acceptance and live checkout/POS/stock/order snapshots
remain incomplete. No full visual parity or verified national catalog is claimed.

Creation through the GitHub connector returned 403 (integration lacks access).
This file preserves the reviewable draft; no access controls were bypassed.

[Open the branch comparison](https://github.com/MTFOODA/Pharmacy-Suite/compare/main...development/supabase-runtime?expand=1)
