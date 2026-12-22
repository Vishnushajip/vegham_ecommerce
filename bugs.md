# Vegham Delivery — QA Audit, Security Checklist & Bug Tracker

This document tracks every bug, responsiveness issue, UI/UX flaw, and security verification finding discovered during manual QA testing (Chrome/Playwright) and full codebase review across both the **Admin Panel** and **Shop Owner Portal**.

---

## Status Summary

| ID | Area | Severity | Issue | Status |
|---|---|---|---|---|
| BUG-001 | Routing | High | Direct navigation to `/admin/login` loses original route during splash and redirects to `/login` | Fixed & Verified |
| BUG-002 | Mobile Dropdown | High | `AppDropdown` on mobile throws a runtime `TypeError` when tapping **Clear** | Fixed & Verified |
| BUG-003 | Admin Dashboard (Mobile) | High | KPI cards stack 1-per-row on mobile (`< 480px`) instead of a 2-column grid | Fixed & Verified |
| BUG-004 | Admin Dashboard (Tablet) | Medium | 5th KPI card (`Total Products`) is orphaned alone on row 3 at tablet widths | Fixed & Verified |
| BUG-005 | Admin & Shop Header | High | Sign Out button is placed in the left sidebar / rail / raw app bar icon instead of a top-right Profile Avatar menu | Fixed & Verified |
| BUG-006 | Admin & Shop (Mobile) | Medium | Manual Refresh button is shown on mobile instead of relying on pull-to-refresh | Fixed & Verified |
| BUG-007 | Admin Sidebar & Nav Icons | Medium | Navigation and shop icons use basic monochrome Material icons instead of flat icon style visuals | Fixed & Verified |
| BUG-008 | Admin Shop Management | High | Approved shop cards (mobile & desktop grid) omit the `Active`/`Inactive` status badge | Fixed & Verified |
| BUG-009 | Admin Shop Management | Medium | Search input placeholder `"Search shop, owner, pho..."` is truncated on desktop | Fixed & Verified |
| BUG-010 | Admin Shop Management | Medium | Mobile filter card stacks all dropdowns full-width vertically, consuming ~45% of screen height | Fixed & Verified |
| BUG-011 | Admin Shop Cards | Medium | Action buttons wrap awkwardly leaving `Deactivate` orphaned on its own row | Fixed & Verified |
| BUG-012 | Shop Owner Products | High | Out-of-stock products with `Qty: 0` still display an enabled **"Mark Available"** button that cannot succeed | Fixed & Verified |
| BUG-013 | Admin & Shop Products | Low | Prices and quantities display unnecessary trailing `.0` (`₹165.0`, `Qty: 35.0`) | Fixed & Verified |
| BUG-014 | Admin & Shop Products | Low | Product card grids have uneven row heights due to variable description line counts | Fixed & Verified |
| BUG-015 | Admin Shop Products | Medium | AppBar title/subtitle lacks `maxLines: 1` and `ellipsis`, risking clipping on narrow phones | Fixed & Verified |
| BUG-016 | Forms / Dialogs | Medium | Fixed `SizedBox(width: 280)` inputs inside dialog `Wrap` can crowd or overflow on `320px` screens | Fixed & Verified |
| BUG-017 | Visual Polish / UX | Medium | Authenticated screens (Dashboard, Shell, Shops, Products) feel basic compared to the modern Login screen | Fixed & Verified |
| BUG-018 | Backend CORS | High | `/api/v1/security/handshake` mounted before NestJS CORS middleware omitted `Access-Control-Allow-Origin` for local dev origins | Fixed & Verified |
| BUG-019 | Admin Shell Transition | Low | `AnimatedSwitcher` centered `Shop Management` vertically while loading shops | Fixed & Verified |
| BUG-020 | Dashboard KPI Badges | Low | KPI badge labels (`100% Live`, `All Zones`, `Declined`) truncated on narrow desktop/mobile cards | Fixed & Verified |

---

## Detailed Findings

### BUG-001 — Direct `/admin/login` Redirect Loses Original URL
- **File:** `frontend/lib/core/routing/app_router.dart`
- **Observed:** Navigating directly to `https://vegham-904ee.web.app/admin/login` redirects to `/splash` while initializing, discarding the original URI. Once initialization finishes, `location` is `/splash`, so GoRouter redirects to `/login` instead of `/admin/login`.
- **Fix:** Preserve the initial intended route before redirecting to `/splash` and restore it after initialization completes when unauthenticated.

### BUG-002 — `AppDropdown` Mobile Clear Button `TypeError`
- **File:** `frontend/lib/core/widgets/dropdowns/app_dropdown.dart`
- **Observed:** On mobile, `showModalBottomSheet<T?>` is strongly typed to `T?`, while the Clear button pops `_clearSentinel` (an `Object`). When `T` is `String` or `bool`, tapping **Clear** fails with a runtime type error.
- **Fix:** Change `showModalBottomSheet<T?>` to `showModalBottomSheet<Object?>` and safely handle `_clearSentinel` vs `T`.

### BUG-003 — Dashboard KPI Cards Not in a Grid on Mobile
- **File:** `frontend/lib/features/admin/dashboard/admin_dashboard_view.dart`
- **Observed:** On `390x844` mobile, KPI cards fall into `1` column (`width >= 480 ? 2 : 1`), stacking vertically across more than one full viewport.
- **Fix:** Use a responsive 2-column grid on mobile (`< 680px`), balancing the 5th card (`Total Products`) cleanly across the full width below row 2.

### BUG-004 — Orphaned 5th KPI Card on Tablet
- **File:** `frontend/lib/features/admin/dashboard/admin_dashboard_view.dart`
- **Observed:** On `768x1024` tablet, cards lay out `2 + 2 + 1`, leaving `Total Products` sitting half-width next to empty space.
- **Fix:** Make the 5th card span full width on 2-column layouts and use a crisp balanced grid on wider screens (`3 + 2` stretched or `5` single row on desktop).

### BUG-005 — Sign Out Placed in Left Sidebar / Raw AppBar Icon
- **Files:** `admin_shell.dart`, `shop_products_view.dart`, `shop_status_view.dart`
- **Observed:** Admin Sign Out sits at the bottom of the left sidebar, tablet `NavigationRail`, and mobile AppBar. Shop Owner also has a raw logout icon in the AppBar.
- **Fix:** Add a reusable `AppProfileMenuButton` placed at the **top-right** across Desktop, Tablet, and Mobile (both Admin & Shop Owner). Clicking it opens an anchored modern popover/menu displaying avatar, display name, username/email, role badge, and **Sign Out**. Remove Sign Out from the left sidebar and navigation rail.

### BUG-006 — Manual Refresh Button on Mobile
- **Files:** `admin_dashboard_view.dart`, `shop_products_view.dart`
- **Observed:** Mobile screens display a prominent manual Refresh button even though pull-to-refresh (`AppRefreshIndicator`) is already enabled.
- **Fix:** Hide the Refresh button on mobile (`< 600px`) and rely on pull-to-refresh with smooth scroll physics. Keep a subtle refresh icon button on desktop/tablet.

### BUG-007 — Basic Sidebar / Navigation Icons
- **Files:** `admin_shell.dart`, new `app_flat_icon.dart`
- **Observed:** Sidebar, rail, and bottom nav use plain monochrome Material icons.
- **Fix:** Introduce a reusable `AppFlatIcon` widget rendering crisp Flaticon PNG URLs (`cdn-icons-png.flaticon.com`) with graceful local Material icon fallback so icons stay sharp, modern, and resilient offline or under restrictive networks.

### BUG-008 — Missing Active/Inactive Status Badge on Shop Cards
- **File:** `frontend/lib/features/admin/shops/views/admin_shops_view.dart`
- **Observed:** In Desktop Table view, approved shops show both `Approved` and `Active`/`Inactive` badges. In Grid and Mobile card views, only `Approved` is shown, hiding whether the shop is paused.
- **Fix:** Render both the approval status badge and the `Active`/`Inactive` badge consistently across all shop cards.

### BUG-009 — Truncated Search Placeholder in Shop Management
- **File:** `frontend/lib/features/admin/shops/views/admin_shops_view.dart`
- **Observed:** `"Search shop, owner, pho..."` truncates inside the `260px` desktop search box.
- **Fix:** Increase desktop search width to `340px` so the full placeholder is readable.

### BUG-010 — Oversized Filter Card on Mobile
- **Files:** `admin_shops_view.dart`, `shop_products_view.dart`
- **Observed:** Every filter dropdown stacks full-width vertically on mobile, consuming ~45% of the viewport before any content appears.
- **Fix:** Arrange secondary dropdowns cleanly in compact 2-column rows on mobile and add a quick **Clear Filters** action when any filter is active.

### BUG-011 — Orphaned Action Button on Shop Cards
- **File:** `frontend/lib/features/admin/shops/views/admin_shops_view.dart`
- **Observed:** On `Malabar Fresh Mart`, `Products`, `Edit`, and `Reject` sit on row 1 while `Deactivate` wraps alone onto row 2.
- **Fix:** Organize card actions cleanly with a subtle divider: primary CTA row (`Products`, `Edit`) paired with tidy status/action controls so nothing looks orphaned at any width.

### BUG-012 — Zero-Quantity Product Shows Misleading "Mark Available" Button
- **File:** `frontend/lib/features/shop/products/views/shop_products_view.dart`
- **Observed:** `Organic Turmeric & Chili Pack` has `Qty: 0`, yet shows an active **"Mark Available"** button. The backend enforces `qty === 0 => isAvailable: false`, so tapping it does nothing meaningful.
- **Fix:** When `availableQuantity <= 0`, show a clear **"Restock to Enable"** state button that opens the Edit Product dialog directly (or disables availability toggling with a helpful message).

### BUG-013 — Trailing `.0` on Whole Prices & Quantities
- **Files:** `admin_shop_products_view.dart`, `shop_products_view.dart`, `domain_models.dart`
- **Observed:** Prices render as `₹165.0` / `₹190.0` and quantities as `Qty: 35.0`.
- **Fix:** Add clean number formatting helpers (`₹165`, `₹165.50`, `Qty: 35`, `Qty: 1.5`).

### BUG-014 — Uneven Product Card Heights
- **Files:** `admin_shop_products_view.dart`, `shop_products_view.dart`
- **Observed:** Cards with 1-line descriptions are noticeably shorter than neighboring cards with 2-line descriptions.
- **Fix:** Reserve consistent 2-line description height so rows align horizontally across laptop and desktop grids.

### BUG-015 — AppBar Text Overflow Risk on Narrow Mobile
- **File:** `frontend/lib/features/admin/shops/views/admin_shop_products_view.dart`
- **Observed:** Long shop names and addresses in the AppBar `Column` lacked `maxLines: 1` and `overflow: TextOverflow.ellipsis`.
- **Fix:** Constrain both lines to `maxLines: 1` with `TextOverflow.ellipsis`.

### BUG-016 — Dialog Form Width Constraints on Small Phones (`320px`)
- **Files:** `shop_form_dialog.dart`, `product_form_dialog.dart`, `shop_registration_view.dart`
- **Observed:** Fixed `SizedBox(width: 280)` inputs inside dialog `Wrap` exceed narrow modal inner widths (~240px on 320px screens).
- **Fix:** Use `LayoutBuilder` to switch cleanly between full-width stacked fields on narrow screens and balanced 2-column rows on wider viewports.

### BUG-017 — Modern UI Polish, Animations & Optimistic Feedback
- **Files:** `admin_shell.dart`, `admin_dashboard_view.dart`, `admin_shops_view.dart`, `shop_products_view.dart`
- **Observed:** Authenticated views use flat bordered cards and lack the elevated polish, soft shadows, hover states, ambient accents, and cohesive header bar seen on the Login screen.
- **Fix:** Introduce a unified modern top header bar on Desktop/Tablet/Mobile, elevated KPI cards with subtle hover lift and animated numeric counters, crisp accent strips, smooth fade/slide transitions, consistent optimistic UI with custom `AppSnackbar` floating messenger notifications, and clean responsive spacing across 320px–1920px.

---

## Security Audit Checklist

| Control | Status | Details |
|---|---|---|
| JWT Signature & Revocation Verification | PASS | NestJS `FirebaseAuthGuard` verifies Firebase ID tokens via `admin.auth().verifyIdToken(token, true)` (checks signature, issuer, audience, expiry, revocation, and Firestore user status). |
| Role-Based Access Control (RBAC) | PASS | `RolesGuard` enforces `ADMIN` vs `SHOP_OWNER` server-side; public registration cannot assign `ADMIN`. |
| Ownership Isolation (Anti-IDOR) | PASS | Shop and product services verify owner/shop ownership server-side. |
| Auto-Logout on Unauthorized (`401`) | PASS | Centralized `SessionService.handleUnauthorized()` cancels/clears cache, signs out Firebase Auth, and resets Riverpod via `Phoenix.rebirth` — deduplicated against simultaneous `401` responses. |
| Same-Origin Reverse Proxy | PASS | Firebase Hosting rewrites `/api/v1/**` directly to the Cloud Function (`asia-south1`) before the SPA fallback rewrite. |
| Payload, Response & JWT Encryption | PASS | End-to-end **X25519 + HKDF-SHA256 + AES-256-GCM** envelope encryption on requests, responses, and `X-Auth-Token` (JWT header), with timestamp skew checks and nonce replay protection. Verified live at `/api/v1/security/handshake` (`ENFORCE_ENCRYPTION=true` by default). |
| Security Headers & Rate Limiting | PASS | `helmet`, `cors` strict allowlist, `express-rate-limit` (global, auth, upload), payload size caps, deny-by-default `firestore.rules` & `storage.rules`. |
| Automated Backend Tests | PASS | `npm run lint` (`tsc --noEmit`) passed; Jest `16/16` tests passed (`payload-encryption.spec.ts` + `backend.spec.ts`). |
| Architectural Notes | NOTE | (1) Replay nonce cache is in-memory per Cloud Function instance — for multi-instance production scale, move nonce tracking to Redis/Memorystore. (2) Browser logs a single Skwasm single-threaded warning because COOP/COEP headers are omitted to avoid blocking cross-origin Firebase/CDN assets. |

---

## Fixes Applied & Verification

All **20 issues** (`BUG-001` through `BUG-020`) have been resolved and verified:

- **Backend:**
  - `npm run lint` (`tsc --noEmit`): **Passed**
  - `npm test` (Jest): **2/2 suites, 16/16 tests passed**
  - CORS header fix on `/api/v1/security/handshake` verified for allowlisted & local dev origins.
- **Frontend:**
  - `flutter analyze`: **0 errors, 0 warnings** (info-level Flutter 3.47+ `material.dart` deprecation hints only)
  - `flutter test`: **29/29 tests passed** (charts, validators, domain models, reusable widgets, responsive auth QA across 320px–1920px)
  - `flutter build web --wasm --release`: **Succeeded** (`√ Built build\web`)
- **Manual Chrome Visual QA (Playwright MCP):**
  - Verified `/admin/login` preserves route across splash initialization.
  - Verified **Admin Dashboard** at Desktop (`1440x900`), Tablet (`768x1024`), and Mobile (`390x844`): 5-column desktop row, balanced tablet layout, 2-column mobile grid (+ full-width `Total Products`), zero truncated badges, pull-to-refresh on mobile (Refresh icon hidden on mobile), flat Flaticon icons, animated numeric counters, hover lift cards.
  - Verified **Top-Right Profile Menu** popover displaying name, email, role badge, zone/portal tag, and **Sign Out** (removed from left sidebar, rail, and raw AppBar icons).
  - Verified **Admin Shop Management** at Desktop & Mobile: top-aligned transitions, full search placeholder, compact 2-column mobile filters, `Approved` + `Active` badges on all cards, balanced single-row action bar.
  - Verified **Shop Owner Portal** (`irfan.malabar@gmail.com`) at Desktop & Mobile: top-right Profile Menu, compact 2-column mobile filters, clean `₹165` / `Qty: 35` formatting, uniform card heights, and **`+ Restock`** action for 0-quantity out-of-stock products.
  - Console errors during verified runs: **0 errors**.

> Note: The fixes are built and verified locally in `frontend/build/web` and `backend/src`. Run `firebase deploy` when ready to publish the updated frontend and backend CORS fix to `https://vegham-904ee.web.app`.
