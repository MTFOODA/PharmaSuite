# Compact dashboard and complete records — 2026-12-21/22

Continued from `d830bcb` without resetting prior work. The owner's real mobile
screenshot is the layout-change reference; the pharmaceutical glass references
remain the palette/material authority. Captures here are **Flutter widget-test
renders with fictional test repositories**, not live tenant data, Figma captures,
paired browser screenshots, or hardware animation acceptance.

## Implemented behavior

- Real dashboard metrics use two columns below 1000px of available content;
  wide content retains four columns. Compact padding, two-line labels and
  scale-down financial values avoid narrow-card overflow. Native/mobile web
  share the same widget; no user-agent-specific workaround.
- Stock-alert and order previews each contain at most three records. Their
  See more buttons open the corresponding complete authenticated records page.
- Full pages use the protected `workspace_records` RPC, server-side bilingual
  search, filters, total count and 30-row pagination, rather than filtering a
  truncated dashboard snapshot. Search is debounced; stale replies are ignored.
- Orders search receipt/order/product and filter status or training/commercial;
  alerts search product/SKU and filter out-of-stock/low-stock/expiry or data class.
  Existing immutable receipt display is reused.
- All application-owned icon call sites use the shared [dimensional system](../../PHARMA_3D_ICONS.md).

## Visual review and evidence

| Viewport | English light | English dark | Arabic light | Arabic dark |
| --- | --- | --- | --- | --- |
| 390 × 844 | [Dashboard](dashboard-390-en-light.png) | [Dashboard](dashboard-390-en-dark.png) | [Dashboard](dashboard-390-ar-light.png) | [Dashboard](dashboard-390-ar-dark.png) |
| 768 × 1024 | [Dashboard](dashboard-768-en-light.png) | [Dashboard](dashboard-768-en-dark.png) | [Dashboard](dashboard-768-ar-light.png) | [Dashboard](dashboard-768-ar-dark.png) |
| 1440 × 900 | [Dashboard](dashboard-1440-en-light.png) | [Dashboard](dashboard-1440-en-dark.png) | [Dashboard](dashboard-1440-ar-light.png) | [Dashboard](dashboard-1440-ar-dark.png) |

| Changed screen | Visual fidelity / responsive layout | Interaction / motion | Remaining differences |
| --- | --- | --- | --- |
| Dashboard | Two-column phone/tablet metrics, four columns when content permits; 320/390/768/1440 bilingual/theme overflow checks; shared glass and crisp offline 3D images | Preview bounds, both See more routes; existing shared/reduced-motion behavior retained | Live browser/native comparison and hardware motion acceptance pending |
| All orders | Search/filter adapt vertically on phone; glass records and exact EGP; [English](orders-390-en-dark.png), [Arabic](orders-390-ar-dark.png) renders | Search, filter change, paging/stale-response guards; immutable receipt component reused | Direct visual and animation fidelity pending; complete order-processing workflow outside this change |
| All stock alerts | Bilingual product/SKU, quantities/expiry and labelled demo records; [English](alerts-390-en-dark.png), [Arabic](alerts-390-ar-dark.png) renders | Search, filter change, server paging, loading/empty/retry paths | Direct visual and animation fidelity pending |
| Other destinations/dialogs | Shared icon component adopted across existing modules | Existing navigation, permissions and callbacks preserved by regression tests | Existing all-screen visual checklist still applies; no new parity claim |

Reviewed mobile dark/Arabic light renders: both KPI rows fit side by side,
amounts remain readable, and 3D cube/bag/wallet/lab images are present. Dashboard
captures are scrolled to the metric grid deliberately; the heading remains fixed.
Full-page record captures show active training filters and test search text.

## Backend verification

Migration `20261221173659_searchable_workspace_lists.sql` is additive and applied;
14 migrations are synchronized in the combined artifact. No table/schema reset,
Auth change or scenario reseed. Exposed wrapper is invoker-only; private body
derives identity through existing pharmacy-role checks. Anonymous execution denied.

Hosted rollback test `supabase/tests/workspace_lists_development.sql` passed:
65 isolated orders and 65 alerts, 30/30/5 paging, distinct IDs, complete total,
Arabic/status/training filters, invalid parameters and cross-tenant denial.
Final read-only postflight: 14 migrations, zero tables missing RLS, zero exposed
definer bodies, zero anonymous list-function grants, zero persisted fixture products.
Security advisors return the three pre-existing warnings: public.rls_auto_enable
anonymous/authenticated grants and disabled paid leaked-password protection.
No new greencare warning; unrelated function and paid settings were preserved.
Live Data API check with the existing public key returns HTTP401/code42501 for
anonymous `workspace_records`, confirming endpoint availability and execution
denial. No credentials or actual tenant records used in that request.

## Delivery checks

Analysis clean; **159 tests pass, three opt-in live skips**. Focused capture suite:
23 pass; 16 PNGs saved. Web release, Android debug and Windows debug builds pass.
Phone updated in place with install -r and opened (cold start ~2.64s); Windows
window is responsive/titled PharmaSuite. Fresh application startup error logs
are clear. No account data cleared or password reset. These are native startup
checks, not acceptance of all signed-in interactions or motion on hardware.

Existing Worker version `3ff598c6-df14-4ada-a653-58a01d999a8e` published to
https://pharmasuite.mtfooda.workers.dev; 12 HTTP/asset byte checks pass.
Source milestone `8d27038` [remote CI passed](https://github.com/MTFOODA/PharmaSuite/actions/runs/50976948973),
including formatting, analysis, tests, release Web and synchronized SQL artifact.

| Artifact | SHA-256 |
| --- | --- |
| Web main.dart.js | `654321140d7fc431a2b936d16f587e7c24f49c04092ed28facbf9dfe850ff673` |
| Android debug APK | `6bfac2962ccffa772b77cda628be366904f5ccdd4542d545c98e9b57af5259b0` |
| Windows debug EXE | `7b950495154181a51c959c75d2c4c44c402125894a77ef8c1962eb109f820026` |

No unrelated full-device overlays, personal credentials or private account images
are included. iOS compilation requires macOS. Browser/native capture-host limits
from the preceding report remain unresolved; direct Figma parity is pending.
Rechecked native Computer Use on 2026-12-22 after opening Windows: app inventory
fails with `Computer Use native pipe is unavailable ... os error 2`. No alternate
UI injection, security-setting change or fabricated native screenshot was used.
