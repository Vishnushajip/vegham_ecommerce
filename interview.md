# Vegham Delivery — Complete Interview Preparation Guide

> **Live Web App (WASM)**: https://vegham-904ee.web.app  
> **Same-Origin API Base**: `https://vegham-904ee.web.app/api/v1`  
> **Firebase Project ID**: `vegham-904ee` (`asia-south1`)  
> **Android Release APK**: `frontend/build/app/outputs/flutter-apk/app-release.apk`

---

## 1. Demo Login Credentials (Sample Test Accounts)

| Role | Username / Email | Password | Details |
|---|---|---|---|
| **Admin** | `admin` (or `admin@vegham.demo`) | `admin@123` | Full Admin Panel access (Dashboard, Shop Management, Approvals, Product Inspection) |
| **Shop Owner** | `irfan.malabar@gmail.com` | `Malabar@123` | Owner: *Muhammed Irfan* — **Malabar Fresh Mart**, Kozhikode (Calicut), Kerala (Approved & Active, 10 real products) |

*(Note: Never commit real production passwords to public repositories.)*

---

## 2. Technology Stack

### Frontend (`frontend/`)
- **Framework & Language**: Flutter `3.50.3` / Dart `3.14.3`
- **State Management & Architecture**: **Flutter Riverpod** (`Notifier`, `AsyncNotifier`, `FutureProvider`) + **MVVM** + Feature-First folder structure (`core/`, `services/`, `features/`)
- **Navigation & Route Guards**: **GoRouter** (`appRouterProvider` with role-based redirects for `/login`, `/register`, `/admin`, `/shop`, `/splash`)
- **Networking**: **Dio** (centralized `ApiClient` with JWT interceptor, slow-network detection, `CancelToken` request cancellation, and error mapping)
- **Typography & Design System**: **Google Fonts** (`Plus Jakarta Sans`) centralized in `AppFonts`, colors in `AppColors`, tokens in `AppSpacing` / `AppRadius`, Material 3 theme in `AppTheme`
- **Session Reset**: **Flutter Phoenix** (`Phoenix.rebirth` on logout or genuine HTTP `401`)
- **Auth & Device APIs**: `firebase_core`, `firebase_auth`, `connectivity_plus`, `image_picker`, `geolocator`, `equatable`, `intl`
- **Web Target**: **Flutter WebAssembly (`flutter build web --wasm --release`)** — `skwasm.wasm` + `main.dart.wasm`

### Backend (`backend/`)
- **Framework & Language**: **NestJS 11** + **TypeScript 5.7** (Modular Monolith)
- **Runtime**: **Firebase Cloud Functions (Gen 2 HTTP)** (`api` in `asia-south1`, Node.js 22, 512 MiB)
- **Database**: **Cloud Firestore** (`(default)` database with 10 composite indexes and deny-by-default `firestore.rules`)
- **File Storage**: **Firebase Storage** (`vegham-904ee.firebasestorage.app` with deny-by-default `storage.rules`, served via NestJS magic-byte validated upload & streaming proxy)
- **Authentication**: **Firebase Authentication** (RS256 JWT ID tokens verified server-side via `firebase-admin` SDK; passwords hashed by Firebase Auth using **SCRYPT**)
- **Security & Performance**: `helmet`, `compression`, `express-rate-limit` (HTTP `429`), `class-validator`, `class-transformer`, `TtlCacheService`, Swagger/OpenAPI (`@nestjs/swagger`)
- **Gateway / Hosting**: **Firebase Hosting** serving the WASM build and reverse-proxying `/api/v1/**` to the `api` Cloud Function

### CI/CD (`.github/workflows/ci.yml`)
- **Backend Job**: `npm ci` → `npm run lint` (`tsc --noEmit`) → `npm run build` (`tsc -p tsconfig.build.json`) → `npm test` (`jest --runInBand`)
- **Frontend Job**: `flutter pub get` → `flutter analyze --no-fatal-infos` → `flutter test` → `flutter build web --wasm --release`

---

## 3. Complete Symbol & File Reference

### Frontend Symbols (`frontend/lib/`)

#### Core (`lib/core/`)
- `AppConfig` (`core/config/app_config.dart`): Holds `appName`, `firebaseProjectId`, `apiBaseUrl` (`'/api/v1'` on web, `'https://vegham-904ee.web.app/api/v1'` on mobile), timeouts, `defaultPageSize = 20`, `paginationPrefetchThreshold = 0.80`, `maxUploadBytes = 5 MB`.
- `DefaultFirebaseOptions` (`core/config/firebase_options.dart`): Platform-specific Firebase options (`web`, `android`).
- `AppConstants`, `UserRole`, `ShopApprovalStatus`, `ProductUnitOption` (`core/constants/app_constants.dart`): Zones `Zone 1`–`Zone 6`, units (`kg`, `gram`, `litre`, `ml`, `piece`, `pack`, `dozen`), roles (`ADMIN`, `SHOP_OWNER`), approval states (`PENDING`, `APPROVED`, `REJECTED`).
- `AppColors` (`core/theme/app_colors.dart`): Single color source (Indigo `#4F46E5` primary, Emerald `#10B981` accent, Slate surfaces, semantic success/warning/error/info colors).
- `AppFonts` (`core/theme/app_fonts.dart`): Single typography source using `GoogleFonts.plusJakartaSans` (`displayHeading`, `pageTitle`, `sectionTitle`, `heading`, `subtitle`, `bodyLarge`, `bodyMedium`, `bodySmall`, `label`, `button`, `caption`, `metricValue`).
- `AppTheme` (`core/theme/app_theme.dart`), `AppSpacing`, `AppRadius` (`core/theme/app_tokens.dart`).
- `AppBreakpoints` (`core/responsive/app_breakpoints.dart`): Mobile `<600px`, Tablet `600–1023px`, Desktop `>=1024px`, Large Desktop `>=1440px`; max widths (`authFormMaxWidth = 440`, `formMaxWidth = 720`, `dialogMaxWidth = 560`, `contentMaxWidth = 1360`).
- `appRouterProvider` (`core/routing/app_router.dart`): `GoRouter` with auth & role redirect logic (`/splash`, `/login`, `/register`, `/admin`, `/shop`).
- `AppException` (`core/errors/app_exception.dart`): Typed exception with `message`, `statusCode`, `errorCode`, `isUnauthorized`, `isForbidden`, `isNetworkError`.
- `AppValidators` (`core/validators/app_validators.dart`): `required`, `minLength`, `email`, `usernameOrEmail` (supports `admin` shortcut), `phone`, `password`, `positivePrice`, `offerPrice`, `nonNegativeQuantity`.

#### Reusable Widgets (`lib/core/widgets/`)
- `AppLoading`, `AppLoadingMode`, `AppSkeleton` (`loaders/app_loading.dart`): Custom `CustomPainter` (`_VeghamMotionGraphicPainter`) motion graphic used across full-screen, container, inline, button, and pagination loaders; supports reduced motion.
- `AppButton`, `AppIconButton` (`buttons/app_button.dart`): Variant-based buttons (`primary`, `secondary`, `outlined`, `danger`, `ghost`) with desktop width constraints.
- `AppTextField`, `AppPasswordField`, `AppSearchField` (`inputs/app_text_field.dart`): Composed text inputs + 350ms debounced search.
- `AppDropdown`, `AppDropdownItem` (`dropdowns/app_dropdown.dart`): Custom searchable dropdown (modal bottom sheet on mobile, anchored dialog on tablet/desktop, clearable).
- `AppEmpty`, `AppError`, `AppSuccess`, `AppNoInternet`, `AppSlowInternetBanner`, `AppPaginationLoader`, `AppStatusBadge` (`states/app_states.dart`).
- `AppDialog`, `AppConfirmationDialog`, `AppSnackbar` (`dialogs/app_dialogs.dart`): `AppSnackbar` renders a custom animated `OverlayEntry` toast (top-right on desktop, bottom pill on mobile).
- `AppContentContainer`, `AppPageHeader`, `AppCachedImage`, `AppBrandMark`, `AppRefreshIndicator` (`layouts/app_layout_widgets.dart`).

#### Centralized Services (`lib/services/`)
- `ApiClient`, `PaginatedPayload`, `apiClientProvider` (`api/api_client.dart`): Dio HTTP client with auth token injection, slow-network timing, HTTP `401` interception -> `SessionService.handleUnauthorized()`, and typed error mapping.
- `SessionService`, `sessionServiceProvider`, `rootNavigatorKey` (`session/session_service.dart`): Deduplicated logout & `401` handler using `Phoenix.rebirth`.
- `AppCacheService`, `appCacheServiceProvider` (`cache/app_cache_service.dart`): Bounded TTL cache cleared on logout.
- `ConnectivityNotifier`, `NetworkState`, `connectivityProvider` (`connectivity/connectivity_service.dart`): Offline and slow-network state.
- `LocationService`, `GeoPointResult`, `locationServiceProvider` (`location/location_service.dart`): GPS retrieval with service/permission/timeout handling.
- `ImageUploadService`, `PickedImageData`, `imageUploadServiceProvider` (`storage/image_upload_service.dart`): `ImagePicker` compression + base64 upload to `/uploads/image`.

#### Features (`lib/features/`)
- **Shared**: `AppUser`, `CategoryModel`, `ShopModel`, `ProductModel`, `DashboardStatsModel` (`shared/models/domain_models.dart`), `CategoryRepository`, `categoriesProvider` (`shared/repositories/category_repository.dart`).
- **Auth**: `AuthRepository`, `AuthSessionProfile`, `authRepositoryProvider`; `AuthNotifier`, `AuthState`, `authProvider`; `LoginView`, `RegisterOwnerView`.
- **Admin**:
  - `AdminShell` (`admin/shell/admin_shell.dart`): Adaptive Sidebar (desktop), NavigationRail (tablet), BottomNav (mobile).
  - `AdminDashboardNotifier`, `adminDashboardProvider` (`admin/dashboard/admin_dashboard_viewmodel.dart`): Supports `applyOptimisticDelta()` and `restoreSnapshot()`.
  - `AdminDashboardView` (`admin/dashboard/admin_dashboard_view.dart`).
  - `ShopRepository`, `shopRepositoryProvider`; `AdminShopsNotifier`, `ShopsListState`, `adminShopsProvider` (Optimistic `approve`, `reject`, `setActive`, `upsertOptimistic` with rollback + cursor pagination).
  - `AdminShopsView` (`admin/shops/views/admin_shops_view.dart`): Grid Cards & Table toggle, category/zone/status/search filters.
  - `ShopFormDialog`, `RejectReasonDialog` (`admin/shops/views/shop_form_dialog.dart`).
  - `AdminShopProductsView` (`admin/shops/views/admin_shop_products_view.dart`): 3/2/1-column responsive product grid.
- **Shop Owner**:
  - `ShopOwnerShell` (`shop/shop_owner_shell.dart`): Routes to `ShopRegistrationView`, `ShopStatusView`, or `ShopProductsView`.
  - `ShopRegistrationView` (`shop/registration/shop_registration_view.dart`): Photo upload + GPS capture + Zone 1–6 + category.
  - `ShopStatusView` (`shop/dashboard/shop_status_view.dart`): Displays Pending/Rejected/Inactive state + uploaded shop photo preview.
  - `ProductRepository`, `productRepositoryProvider`; `ProductsNotifier`, `ProductsListState`, `shopProductsProvider` (Optimistic `toggleAvailability`, `deleteProduct`, `upsertOptimistic` + rollback + cursor pagination).
  - `ShopProductsView`, `ProductFormDialog` (`shop/products/views/`).

---

### Backend Symbols (`backend/src/`)

- **Entrypoints**: `createConfiguredExpressApp` (`bootstrap.ts`), `bootstrapLocal` (`main.ts`), `api` Cloud Function (`index.ts`), `AppModule` (`app.module.ts`), `loadAppConfig` (`config/app.config.ts`).
- **Common**:
  - Constants (`common/constants/domain.constants.ts`): `UserRole`, `AccountStatus`, `ShopApprovalStatus`, `DeliveryZone`, `ProductUnit`, `COLLECTIONS`, `DEFAULT_PAGE_LIMIT = 20`, `MAX_PAGE_LIMIT = 50`, `MAX_UPLOAD_BYTES = 5 MB`.
  - Decorators (`common/decorators/auth.decorators.ts`): `@Public()`, `@Roles(...)`, `@CurrentUser()`.
  - Guards: `FirebaseAuthGuard` (`common/guards/firebase-auth.guard.ts`), `RolesGuard` (`common/guards/roles.guard.ts`).
  - Filters & Interceptors: `GlobalExceptionFilter`, `ResponseInterceptor`, `RequestLoggingInterceptor`.
  - Utils (`common/utils/helpers.ts`): `AppException`, `encodeCursor`, `decodeCursor`, `normalizeSearchText`, `toMinorUnits`, `fromMinorUnits`, `clampPageLimit`, `detectImageMimeType`.
- **Infrastructure**: `FirebaseAdminService` (singleton Admin SDK), `TtlCacheService` (bounded TTL cache), `StorageService` (magic-byte validated upload, stream download, delete).
- **Feature Modules**:
  - `HealthModule` / `HealthController` (`GET /api/v1/health`)
  - `CategoriesModule` / `CategoriesService` / `CategoriesController` (`GET /api/v1/categories`, 5-min TTL cache)
  - `DashboardModule` / `DashboardService` / `DashboardController` (`GET /api/v1/dashboard`, `POST /api/v1/dashboard/recompute`, atomic `applyDeltaInTransaction`, 15s TTL cache)
  - `AuthModule` / `AuthService` / `AuthController` (`POST /api/v1/auth/register-owner`, `GET /api/v1/auth/me`, `POST /api/v1/auth/logout`)
  - `ShopsModule` / `ShopsService` / `ShopsController` (`GET /shops`, `GET /shops/me`, `GET /shops/:id`, `POST /shops/register`, `POST /shops`, `PATCH /shops/:id`, `PATCH /shops/:id/approve`, `PATCH /shops/:id/reject`, `PATCH /shops/:id/active`)
  - `ProductsModule` / `ProductsService` / `ProductsController` (`GET /products`, `GET /products/:id`, `POST /products`, `PATCH /products/:id`, `PATCH /products/:id/availability`, `DELETE /products/:id`)
  - `UploadsModule` / `UploadsController` (`POST /uploads/image`, `GET /uploads/file?path=...`)
  - `AuditModule` / `AuditService` / `AuditController` (`GET /api/v1/audit-logs`)

---

## 4. Likely Interview Questions & Model Answers

1. **Why use a single Flutter app for both Admin and Shop Owner instead of two apps?**
   Both roles share the same centralized design system (`AppColors`, `AppFonts`, `AppTheme`), reusable widgets (`AppButton`, `AppTextField`, `AppDropdown`, `AppLoading`, `AppSnackbar`), `ApiClient`, and `SessionService`. `GoRouter` isolates `/admin` and `/shop` via `appRouterProvider` role guards while adaptive breakpoints (`AppBreakpoints`) serve a web-first Sidebar layout to Admins and a mobile-first experience to Shop Owners.

2. **Why Riverpod + MVVM?**
   MVVM separates UI rendering (`View`) from business workflows/state (`Notifier`/`AsyncNotifier` ViewModel) and network/cache access (`Repository`). Riverpod provides compile-safe dependency injection, granular rebuilds (`ref.watch`), easy test overrides (`ProviderScope(overrides: ...)`), and clean disposal (`ref.onDispose`).

3. **Why route all Firestore and Storage operations through NestJS instead of direct Flutter Firebase SDK calls?**
   Direct client access duplicates validation, cross-shop ownership checks, and dashboard counter updates into client code and complex security rules. Routing everything through NestJS keeps `firestore.rules` and `storage.rules` **deny-by-default**, enforces RBAC (`RolesGuard`) and ownership checks in one place, stores money in integer paise (`toMinorUnits`), validates images by magic bytes (`detectImageMimeType`), and updates `dashboard_stats/summary` atomically in Firestore transactions.

4. **How does JWT authentication and automatic 401 logout work?**
   Firebase Auth issues RS256-signed JWT ID tokens. `ApiClient` attaches `Authorization: Bearer <token>` on every protected request. NestJS `FirebaseAuthGuard` calls `verifyIdToken(token, true)` to verify signature, expiration, revocation, and `accountStatus`. If any protected endpoint returns HTTP `401`, `ApiClient` triggers `SessionService.handleUnauthorized()`, which deduplicates concurrent 401s, clears `AppCacheService`, signs out of Firebase Auth, calls `Phoenix.rebirth` to reset all Riverpod state, and displays the unauthorized notice on `/login`. Offline errors, `403`, `429`, and `500` do **not** trigger logout.

5. **How does Optimistic UI work without risking inconsistent data?**
   Mutations (approve, reject, activate/deactivate, product toggle, delete) save a snapshot of the current list and dashboard counters, apply the expected change immediately in Riverpod state for instant feedback, and execute the API call in the background. If the backend returns an error (e.g., `409 OUT_OF_STOCK` or network failure), the `catch` block restores the previous snapshot and displays the server error via `AppSnackbar`.

6. **How are dashboard metrics updated without expensive full collection scans?**
   `dashboard_stats/summary` holds pre-aggregated counters (`totalShops`, `activeShops`, `pendingShops`, `rejectedShops`, `totalProducts`). Every shop registration, approval, rejection, activation toggle, and product create/delete updates the summary doc atomically inside the same Firestore transaction via `FieldValue.increment`, cached for 15 seconds in `TtlCacheService`.

7. **How does cursor-based pagination and prefetching work?**
   Firestore queries order deterministically by `createdAt DESC` and `__name__ DESC`. The backend encodes `(createdAt, id)` into an opaque base64url `nextCursor` and returns `hasMore`. On the frontend, scroll listeners trigger `loadMore()` at 80% of `maxScrollExtent`, deduplicate IDs, and cancel stale search/filter requests via Dio `CancelToken`.

8. **How does the same-origin reverse proxy and TLS encryption work?**
   `firebase.json` rewrites `/api/v1/**` to the `api` Cloud Function before the SPA fallback rewrite. Flutter Web calls relative `/api/v1/*` URLs on `https://vegham-904ee.web.app`, hiding the underlying Cloud Function endpoint. All tokens, payloads, and responses are encrypted in transit via HTTPS/TLS with HSTS, Helmet CSP, strict CORS allowlists, and `express-rate-limit` (`429`).

9. **Why Flutter WebAssembly (WASM) and what did you have to adapt?**
   `flutter build web --wasm --release` compiles Dart to `main.dart.wasm` + `skwasm.wasm` for faster startup and smoother frame rendering. During verification, `flutter_secure_storage_web` failed `dart2wasm` due to legacy `dart:html`/`dart:js` imports, so it was removed (Firebase Auth handles web/mobile session persistence natively), and `firebase.json` was configured with `no-cache, must-revalidate` for `main.dart.wasm` so redeploys never serve stale bundles.
