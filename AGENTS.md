# AGENTS.md — Vegham Delivery Engineering Rules

These are permanent engineering rules for the Vegham Delivery monorepo (`frontend/` and `backend/`). Every change must follow them.

## 1. Architecture & Stack
- **Monorepo Layout**: `vegham_ecommerce/` contains `frontend/` (single Flutter app for both Admin & Shop Owner), `backend/` (NestJS + TypeScript on Firebase Cloud Functions), `docs/`, `.github/workflows/`, and root Firebase configuration files.
- **Frontend**: Flutter + Dart + Riverpod (`Notifier` / `AsyncNotifier`) + MVVM architecture + GoRouter + Dio + Google Fonts + Flutter Phoenix.
- **Frontend Folders**: `lib/core/`, `lib/services/`, `lib/features/` (`auth`, `admin`, `shop`, `shared`). Each feature uses `models/`, `repositories/`, `viewmodels/`, `views/`, `widgets/`.
- **Data Flow**: `View -> Riverpod ViewModel -> Repository -> Centralized ApiClient -> NestJS Backend -> Firestore / Firebase Storage`. Views never call APIs or databases directly.
- **Backend**: NestJS modular monolith in TypeScript using Firebase Admin SDK, Cloud Firestore, Firebase Storage, Cloud Functions (Gen 2 HTTP), Helmet, rate limiting, `class-validator`, `class-transformer`, and Jest/Supertest.
- **Single Application**: Admin Panel (Web-primary) and Shop Owner Portal (Mobile-primary) live inside one Flutter app using role-based routing and adaptive layouts.

## 2. Code Quality & Discipline
- Follow SOLID, DRY, and KISS principles with strict separation of concerns.
- Do not add unnecessary code comments or commented-out code.
- Do not leave TODOs, stubs, placeholder functionality, or hardcoded fake stats in completed workflows.
- Use clear, meaningful class, variable, method, and file names.
- Reuse centralized services, theme tokens, validators, and widgets across all features.
- Never hardcode credentials, secrets, API keys, or private keys in source code or client bundles.
- Never modify unrelated Firebase projects, cloud resources, or billing plans without explicit approval.

## 3. Design System & Mandatory Reusable Widgets
- **Single Color Source**: `AppColors` (`frontend/lib/core/theme/app_colors.dart`). Never hardcode `Color(...)` or hex colors inside feature screens.
- **Single Font Source**: `AppFonts` (`frontend/lib/core/theme/app_fonts.dart`) using Google Fonts (`Outfit`, via `GoogleFonts.outfit`). Never declare `fontFamily` directly inside feature screens.
- **Single Theme & Tokens**: `AppTheme`, `AppSpacing`, `AppRadius`.
- **Single Reusable Widgets** under `frontend/lib/core/widgets/`:
  - `AppButton`, `AppIconButton`
  - `AppTextField`, `AppPasswordField`, `AppSearchField`
  - `AppDropdown` (custom anchored overlay on desktop/tablet, bottom sheet on mobile, searchable, single/multi-select, keyboard accessible)
  - `AppLoading` (single custom Vegham motion-based loading animation with inline, container, full-screen, button, and pagination modes; supports reduced-motion)
  - `AppSkeleton`
  - `AppEmpty`, `AppError`, `AppSuccess`, `AppNoInternet`, `AppSlowInternet`
  - `AppPaginationLoader`
  - `AppCachedImage`, `AppImagePicker`
  - `AppDialog`, `AppConfirmationDialog`, `AppBottomSheet`, `AppSnackbar`
  - `AppResponsiveLayout`, `AppResponsiveGrid`, `AppDataTable`, `AppStatusBadge`, `AppPageHeader`, `AppRefreshIndicator`, `AppFilter`, `AppTooltip`
- **Custom Messenger**: Use a custom animated overlay messenger (`AppMessenger`) tailored for desktop (top-right floating card) and mobile (floating pill) instead of raw `ScaffoldMessenger.showSnackBar`.
- **Optimistic UI**: Every interactive mutation (approve, reject, activate/deactivate, product availability toggle, delete, create, edit) must update UI state and relevant dashboard counters immediately on user action, execute the API call in the background, and automatically roll back with an error message via `AppMessenger` if the backend fails.
- **No Unbounded Desktop Widths**: Every list/grid on desktop (including Admin shop products, Shop products, and Shop Management) must use responsive grid cards or properly proportioned containers inside `AppContentContainer` — never full-width stretched rows.
- Do not use default unstyled `CircularProgressIndicator` or default `DropdownButton` as primary UI components.

## 4. Responsiveness & Component Width Control
- Breakpoints (`AppBreakpoints`):
  - Mobile: `< 600px`
  - Tablet: `600px – 1023px`
  - Desktop: `1024px – 1439px`
  - Large Desktop: `>= 1440px`
- Never allow buttons, inputs, search fields, dropdowns, forms, or dialogs to stretch unboundedly on tablet or desktop:
  - Auth form max width: `440px`
  - Standard desktop form max width: `720px`
  - Desktop search field: `280px – 380px`
  - Desktop dropdown: `240px – 320px`
  - Desktop primary buttons: content-based / constrained width (never full-screen width)
  - Standard desktop dialog max width: `560px`
  - Dashboard content container max width: `1360px`
- Full-width buttons/inputs are allowed on mobile when appropriate.
- Prevent horizontal overflow, `RenderFlex` overflow, text clipping, and overlapping widgets across 320–1920px widths.
- Adaptive navigation: Bottom nav on mobile, Navigation rail on tablet, collapsible Sidebar on desktop.
- Data collections: Structured data tables on desktop, adaptive cards/tables on tablet, readable cards on mobile.

## 5. Flutter WebAssembly (WASM) — Mandatory
- Build Flutter Web using WebAssembly only:
  - Dev: `flutter run -d chrome --wasm`
  - Prod: `flutter build web --wasm --release`
- Never deploy a JS-only Flutter Web build.
- Avoid `dart:html` and `dart:js`; keep all dependencies WASM-compatible.
- Remove default Flutter splash branding and artificial delays for fast startup.

## 6. Networking, Pagination, Caching & Connectivity
- **Centralized API Client**: One Dio-based `ApiClient` for all repositories with timeouts, cancellation, deduplication, safe retries, standard response envelopes, and error mapping.
- **Same-Origin Reverse Proxy**: Flutter Web calls relative `/api/v1/*` routed via Firebase Hosting rewrites to NestJS Cloud Functions. API rewrites must precede the SPA fallback rewrite.
- **Cursor-Based Pagination**: Use Firestore `orderBy` + tie-breaker ID + `startAfter` with opaque `nextCursor` and `hasMore`. Prefetch at ~75–85% scroll progress without blocking UI or duplicating records. Reset pagination on search/filter changes.
- **Caching**: Bounded TTL caching for categories/reference data, image caching, selective Riverpod rebuilds, background refresh, and full cache clearing on logout.
- **Connectivity**: Centralized `ConnectivityService` distinguishing offline, slow-network, and reconnection states. Never auto-logout due to offline or transient network errors.

## 7. Security, Authentication & Authorization
- **JWT Verification**: Firebase Authentication signed ID tokens verified on NestJS via Firebase Admin SDK (`Authorization: Bearer <JWT>`), checking signature, issuer, audience, expiration, subject, and account status.
- **Centralized SessionService & Auto-Logout**: Genuine HTTP `401` on protected endpoints triggers a single deduplicated logout (cancel pending requests, clear caches & secure storage, sign out Firebase Auth, reset Riverpod via `Phoenix.rebirth`, redirect to login with unauthorized message). Never logout on `403`, `429`, `500`, `503`, offline, or invalid login credentials.
- **RBAC**: Roles `ADMIN` and `SHOP_OWNER` enforced in backend guards, services, and resource ownership checks (prevent IDOR / cross-shop access). Public registration never assigns `ADMIN`.
- **Encryption & Headers**: Enforce HTTPS/TLS for all traffic, Helmet security headers, strict CORS allowlists, configurable rate limiting (HTTP `429` with `Retry-After`), DTO validation, payload size limits, and deny-by-default Firestore/Storage security rules.
- **Audit & Integrity**: Store monetary values in integer minor units (paise), enforce valid shop approval/activation state transitions, use Firestore transactions for atomic updates (including dashboard stats), and log sensitive admin actions.

## 8. Testing & Verification
- Test backend logic, guards, RBAC, ownership isolation, pagination, validation, and transactions with Jest/Supertest.
- Test Flutter ViewModels, repositories, validators, session/401 reset, pagination, and responsive widgets with `flutter test`.
- Run `flutter analyze`, `dart format`, `flutter test`, `flutter build web --wasm --release`, `npm run lint`, `npm run build`, and `npm test`.
- Perform manual QA verification across both roles before claiming completion. Never claim untested or unverified work succeeded.
