# Customer-view visual refinement

These are font-loaded **Flutter widget-test renders**, not live browser/native
screenshots, Figma comparisons, visual goldens or a verified pharmacy inventory.
Their fictional care product/prices exist only in the test repository. Runtime
release reads only the existing safe published-product RPC.

| Viewport | English light | English dark | Arabic light | Arabic dark |
| --- | --- | --- | --- | --- |
| 1440 × 900 | [Render](widget-renders/customer-1440-en-light.png) | [Render](widget-renders/customer-1440-en-dark.png) | [Render](widget-renders/customer-1440-ar-light.png) | [Render](widget-renders/customer-1440-ar-dark.png) |
| 768 × 1024 | [Render](widget-renders/customer-768-en-light.png) | [Render](widget-renders/customer-768-en-dark.png) | [Render](widget-renders/customer-768-ar-light.png) | [Render](widget-renders/customer-768-ar-dark.png) |
| 390 × 844 | [Render](widget-renders/customer-390-en-light.png) | [Render](widget-renders/customer-390-en-dark.png) | [Render](widget-renders/customer-390-ar-light.png) | [Render](widget-renders/customer-390-ar-dark.png) |

Automated checks: all 12 layouts have no reported overflow, regular/promotional
EGP labels remain readable, favorite toggles work, dark text/control contrast is
at least 4.5:1 for the checked normal-text pairs. Admin customer-view navigation
and return preserve identity; initial-password gating cannot be bypassed through
the shop route. Search/paging use the safe existing RPC; stale pharmacy responses
are discarded. Full suite: 94 local tests pass, three live skips.

Reviewed desktop dark and mobile Arabic dark renders for surface separation,
typography, padding, brand visibility and product/offer alignment. Captures reset
scroll to show the complete header. Motion is shared provisional 140/240/280ms
easeOutQuart with a smaller route slide and subtle hover; reduced motion respected.
This is not observation of the latest Figma timing or device frame performance.

Direct comparison: **Pending**. Consolidated Computer Use inventory returned no
apps/browsers: browser access host unavailable; Windows native pipe error 2.
The earlier all-17-screen pending matrix remains valid. Checkout, public pharmacy
discovery and persistent customer favorites are incomplete. No new verified
Egyptian product claims were added by this presentation batch.
