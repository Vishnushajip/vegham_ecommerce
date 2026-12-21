# Architecture Overview

## System Architecture

```mermaid
flowchart LR
  Web["Flutter Web (WASM)\nAdmin & Shop Owner"] --> Hosting["Firebase Hosting\nSame-Origin Gateway"]
  Mobile["Flutter Android\nShop Owner & Admin"] --> Hosting
  Hosting -->|"/api/v1/*"| Functions["NestJS Cloud Function\n(asia-south1)"]
  Hosting -->|"SPA fallback"| Web
  Functions --> Auth["Firebase Auth\n(JWT ID Tokens)"]
  Functions --> Firestore["Cloud Firestore\n(deny-by-default rules)"]
  Functions --> Storage["Firebase Storage\n(deny-by-default rules)"]
```

## Frontend MVVM Data Flow

```mermaid
flowchart TD
  View["View (Widget)"] --> VM["Riverpod Notifier / AsyncNotifier (ViewModel)"]
  VM --> Repo["Repository"]
  Repo --> Api["Centralized Dio ApiClient"]
  Api --> Proxy["/api/v1/* Reverse Proxy"]
```

## Key Design Decisions

1. **Single Flutter App for Both Roles**: Admin Panel and Shop Owner Portal share the same codebase, centralized design system (`AppColors`, `AppFonts`, `AppTheme`), reusable widgets (`core/widgets/`), and services (`services/`). Role-based routing via `GoRouter` isolates `/admin` and `/shop`.
2. **All Business Data Through NestJS**: `firestore.rules` and `storage.rules` are deny-by-default. All validation, RBAC, ownership enforcement, transactions, and dashboard counter updates execute on the NestJS backend.
3. **Same-Origin API Proxy**: Firebase Hosting rewrites `/api/v1/**` to the `api` Cloud Function before the SPA fallback rewrite, so Flutter Web calls relative `/api/v1/*` URLs without exposing raw Cloud Function endpoints.
4. **Centralized 401 Session Reset**: Any genuine HTTP `401` on a protected endpoint triggers a single deduplicated logout in `SessionService`, clears caches, signs out from Firebase Auth, and resets Riverpod state via `Phoenix.rebirth`.
5. **Cursor-Based Pagination**: Firestore `orderBy(createdAt desc) + orderBy(__name__ desc)` with base64url-encoded cursors (`nextCursor`, `hasMore`) and early prefetch at 80% scroll extent.
6. **Dashboard Performance**: Summary counters live in `dashboard_stats/summary` and are incremented atomically inside Firestore transactions alongside every shop/product mutation, backed by a 15s backend TTL cache.
