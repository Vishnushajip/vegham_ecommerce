# Vegham Delivery — Final QA Test Report

Date: 2026-12-21  
Environment: Live Firebase project **`vegham-904ee`** (`https://vegham-904ee.web.app`, Cloud Function `api` in `asia-south1`, Cloud Firestore `(default)`, Firebase Auth, Firebase Storage `vegham-904ee.firebasestorage.app`), Playwright Chromium (WASM), and Flutter/Jest automated suites.

## 1. Infrastructure Provisioned (100% Complete via Terminal)
- Cloud Firestore `(default)` database created, deny-by-default `firestore.rules` and 10 composite indexes deployed.
- Firebase Authentication initialized and **Email/Password** sign-in provider enabled.
- Firebase Storage default bucket (`vegham-904ee.firebasestorage.app`, `ASIA-SOUTH1`) created and deny-by-default `storage.rules` deployed.
- NestJS Cloud Function `api` (`asia-south1`, Node 22 Gen 2) deployed with Artifact Registry cleanup policy configured.
- Firebase Hosting deployed with Flutter **WebAssembly** release build (`main.dart.wasm`, 2.74 MB).
- Synthetic demo data seeded: 8 categories, 1 admin, 4 shop owners, 4 shops (2 active approved, 1 pending, 1 rejected), 25 products, and `dashboard_stats/summary`.

## 2. End-to-End Real-Data QA (30/30 PASSED)
All tests executed against the live API using **real Firebase Auth JWT tokens**:
- Categories seeded (`8`) — **PASS**
- Real Firebase JWT sign-in (Admin + 3 Shop Owners) — **PASS**
- Admin `/auth/me` returns `role=ADMIN` — **PASS**
- Admin `/dashboard` returns accurate counts (`totalShops=4, activeShops=2, pendingShops=1, rejectedShops=1, totalProducts=25`) — **PASS**
- RBAC: Shop owner blocked from `/dashboard` (`403`) and `/shops` (`403`) — **PASS**
- Cursor-based pagination on `/shops` (`limit=2`, page 1 `hasMore=true` → page 2 returns remaining 2) — **PASS**
- Filters: `categoryId=groceries`, `deliveryZone=Zone 2`, `approvalStatus=PENDING` — **PASS**
- Pending shop owner blocked from adding product (`403 SHOP_PENDING_APPROVAL`) — **PASS**
- IDOR: Owner 1 blocked from Owner 2 shop (`403`) and products (`403`) — **PASS**
- Product validation rejects `offerPrice > sellingPrice` (`400`) — **PASS**
- Owner 1 creates product (`201`) → Dashboard auto-updates to `totalProducts=26` — **PASS**
- Owner 1 edits product (`offerPrice=179`) — **PASS**
- Owner 1 marks product out of stock (`isAvailable=false`) — **PASS**
- IDOR: Owner 2 blocked from deleting Owner 1 product (`403`) — **PASS**
- Owner 1 deletes product (`200`) → Dashboard auto-updates back to `totalProducts=25` — **PASS**
- Zero-quantity product cannot be marked available (`409 OUT_OF_STOCK`) — **PASS**
- Real PNG uploaded to Firebase Storage (`201`) and downloaded via `/uploads/file` proxy (`200 image/png`) — **PASS**
- Non-image fake upload rejected (`400 INVALID_FILE_TYPE`) — **PASS**
- Admin approves pending shop → Dashboard auto-updates (`activeShops=3, pendingShops=0`) — **PASS**
- Admin deactivates and reactivates approved shop — **PASS**

*(After QA completed, `shop-dairyhub-03` was restored to `PENDING` so the demo dataset remains balanced.)*

## 3. Security & CORS Verification
- Missing/malformed JWT on protected endpoints → `401 Unauthorized` JSON
- Path traversal on `/uploads/file?path=../../etc/passwd` → `400 INVALID_FILE_PATH`
- Direct Firestore REST read of `/shops` → `403 PERMISSION_DENIED`
- **DEF-01 Fixed**: Disallowed CORS origin (`https://evil.example.com`) initially returned HTTP `500` — changed `callback(new Error(...), false)` to `callback(null, false)` in `backend/src/bootstrap.ts`, redeployed, and retested (`200 OK` with no `Access-Control-Allow-Origin` header).
- Allowed CORS origin (`https://vegham-904ee.web.app`) → `200 OK` with `Access-Control-Allow-Origin: https://vegham-904ee.web.app`.

## 4. Automated & Browser QA
- Backend Jest: **10/10 PASSED**
- Frontend `flutter analyze --no-fatal-infos`: **0 errors, 0 warnings**
- Frontend `flutter test`: **22/22 PASSED** (validators, models, reusable widgets, responsive `LoginView` & `RegisterOwnerView` at `320`, `390`, `768`, `1024`, `1280`, `1920px`, empty-form validation)
- Playwright Chromium WASM: `skwasm.wasm` & `main.dart.wasm` HTTP `200`, Google Fonts (`Inter`) HTTP `200`, `0 console errors`.

## 5. Additional E2E & Polish Pass (Completed Overnight)
- **Additional Live E2E API Checks (8/8 PASSED — Total 38/38)**:
  - Admin creates shop (`201`), edits shop name & zone (`200`), rejects shop with reason (`200`)
  - Admin search by keyword finds created shop
  - Audit logs record sensitive admin actions (`8` entries verified)
  - Admin views products for `FreshMart Express` with cursor pagination (`limit=10`, page 1 `hasMore=true` → page 2 returns remaining 3)
  - Temporary QA shop deleted and `/dashboard/recompute` verified clean (`4` shops, `2` active, `1` pending, `1` rejected, `25` products)
- **Live Playwright Walkthrough & Visual Fixes**:
  - Logged into `https://vegham-904ee.web.app/#/login` as `admin@vegham.demo`, verified live Admin Dashboard metrics and Shop Management table.
  - Polished `Shop Management` filter dropdown widths and `DataTable` spacing so all columns/action buttons fit cleanly at `1280px`.
  - Adjusted `Dashboard` metric grid breakpoint so all 5 cards align in a single row at `>= 960px`.
  - Fixed `firebase.json` cache headers (`main.dart.wasm` and `main.dart.mjs` now use `no-cache, must-revalidate` instead of `immutable` so redeploys never serve stale WASM bundles).
- **Android Release APK Built**: `frontend/build/app/outputs/flutter-apk/app-release.apk` (`52.2 MB`).
