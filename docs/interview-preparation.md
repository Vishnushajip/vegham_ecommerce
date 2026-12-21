# Interview Preparation Guide — Vegham Delivery

1. **Why a single Flutter app with Riverpod + MVVM?**
   Sharing one codebase for Admin (Web) and Shop Owner (Mobile) reuses the centralized design system (`AppColors`, `AppFonts`, `AppTheme`), reusable widgets (`AppButton`, `AppTextField`, `AppDropdown`, `AppLoading`), API client, and session manager. MVVM keeps UI rendering in Views, business state in Riverpod `Notifier`/`AsyncNotifier` ViewModels, and API calls in Repositories.

2. **Why NestJS instead of direct Firestore access from Flutter?**
   Direct client access pushes complex authorization, cross-shop isolation, state transitions, and atomic dashboard counter maintenance into client code and security rules. NestJS centralizes validation (`class-validator`), RBAC (`RolesGuard`), ownership checks, audit logging, rate limiting, and transactions — allowing `firestore.rules` and `storage.rules` to remain deny-by-default.

3. **How does JWT authentication and automatic 401 logout work?**
   Firebase Authentication issues signed JWT ID tokens. Every protected Dio request attaches `Authorization: Bearer <token>`. NestJS verifies the token signature, expiration, and revocation state using Firebase Admin SDK. On a genuine HTTP `401`, `SessionService.handleUnauthorized()` runs a single deduplicated reset: clears TTL caches, signs out of Firebase Auth, invokes `Phoenix.rebirth`, and shows the session-expired notice on the login screen. Offline errors, `403`, `429`, and `500` do **not** trigger logout.

4. **How do dashboard statistics stay accurate without full collection scans?**
   `dashboard_stats/summary` stores pre-aggregated counters (`totalShops`, `activeShops`, `pendingShops`, `rejectedShops`, `totalProducts`). Every shop registration, approval, rejection, activation change, and product create/delete updates the counters atomically inside the same Firestore transaction via `FieldValue.increment`. A 15-second TTL cache avoids redundant reads.

5. **How does cursor-based pagination work?**
   Queries sort deterministically by `createdAt DESC` and `__name__ DESC`. The backend encodes the last document's `(createdAt, id)` as a base64url `nextCursor` and returns `hasMore`. On the frontend, scroll listeners prefetch the next page at 80% of `maxScrollExtent`, deduplicating IDs and cancelling outdated filter/search requests with Dio `CancelToken`.

6. **How is responsiveness handled across desktop, tablet, and mobile?**
   `AppBreakpoints` drives adaptive navigation (Sidebar on desktop, NavigationRail on tablet, BottomNavigationBar on mobile) and strict maximum width constraints so buttons, inputs, search fields, dropdowns, forms, and dialogs never stretch unboundedly on large monitors.

7. **How does Flutter WebAssembly (WASM) work here?**
   Web builds use `flutter build web --wasm --release`. Firebase Hosting serves `.wasm` files with `Content-Type: application/wasm` and long-lived immutable cache headers, while `index.html` uses a lightweight CSS-only Vegham loader dismissed on `flutter-first-frame`.
