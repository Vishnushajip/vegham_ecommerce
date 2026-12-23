# Vegham Delivery — Admin Panel & Shop Owner Portal

Single monorepo containing the **Vegham Delivery** practical assessment built with:

- **Frontend (`frontend/`)**: Single Flutter application (Admin Panel Web + Shop Owner Portal Mobile) using **Riverpod**, **MVVM**, **GoRouter**, **Dio**, **Google Fonts (`Outfit`)**, **Flutter Phoenix**, and **WebAssembly (WASM)** for web builds.
- **Backend (`backend/`)**: Modular **NestJS** (TypeScript) API deployed on **Firebase Cloud Functions (Gen 2)** backed by **Cloud Firestore** and **Firebase Storage**.
- **Gateway & Hosting**: **Firebase Hosting** serves the Flutter WASM build and reverse-proxies `/api/v1/*` to the NestJS Cloud Function (same-origin API proxy).

## Folder Structure

```
vegham_ecommerce/
├── AGENTS.md
├── .firebaserc
├── firebase.json
├── firestore.rules
├── firestore.indexes.json
├── storage.rules
├── .github/workflows/ci.yml
├── docs/
│   ├── architecture.md
│   ├── api-documentation.md
│   ├── technologies-and-ai-tools.md
│   ├── demo-recording-script.md
│   ├── verification-report.md
│   ├── qa-test-report.md
│   └── interview-preparation.md
├── backend/
│   └── src/
│       ├── config/
│       ├── common/ (constants, decorators, filters, guards, interceptors, security, types, utils)
│       ├── infrastructure/ (firebase, cache, storage)
│       ├── modules/ (auth, iam, staff, shops, products, categories, customers, orders, dashboard,
│       │             audit, uploads, platform-settings, health)
│       └── scripts/ (seed.ts, seed-demo-data.ts, emulator-guard.ts)
└── frontend/
    └── lib/
        ├── core/ (config, constants, errors, responsive, routing, theme, validators, widgets)
        ├── services/ (api, cache, connectivity, location, session, storage)
        └── features/ (auth, admin, shop, shared)
```

## Implemented Requirements

### Admin Panel (Web-primary, responsive)
- Dashboard with live metrics: Total registered shops, Active shops, Pending approvals, Rejected shops, Total products.
- Automatic dashboard updates via Firestore transactions when shops/products change.
- View, add, edit, approve, reject (with optional reason), activate, and deactivate shops.
- Filter shops by category, delivery zone (Zone 1–6), approval status, and debounced search.
- Cursor-based pagination with early prefetch (80% scroll progress).
- View products listed by each shop.

### Shop Owner Portal (Mobile-primary, responsive)
- Shop registration with owner name, shop name, mobile, email, category, address, delivery zone (Zone 1–6), shop photograph upload, and GPS coordinates capture.
- Automatic pending-approval restriction until approved by admin.
- Product CRUD: add, edit, delete, image upload/replacement, category, selling price, offer price validation, unit (`kg`, `gram`, `litre`, `ml`, `piece`, `pack`, `dozen`), available quantity, description, and available/out-of-stock status.
- Automatic out-of-stock enforcement when quantity is zero.

### Employees, Roles & Accounts
- Shop owners manage employees under **Staff & Roles**: built-in roles (Branch Manager, Cashier, Store Keeper, …)
  or custom roles with a hand-picked set of pages.
- Login provisioning is automatic: a unique username is generated (or chosen), and a temporary password is
  generated server-side and shown once. Owners can change usernames, reset passwords, suspend or delete employees.
- Navigation and routes follow each user's pages; staff can never open Staff & Roles, and the backend re-checks
  page permissions and shop ownership on every request.
- Every signed-in user can change their own password from the account menu (also under Settings). The current
  password is confirmed first, and other signed-in devices are signed out.
- Deactivated shops and disabled accounts are locked out immediately (shop "paused" screen, automatic sign-out on `401`).

### Security & Reliability
- Firebase Authentication signed JWT ID tokens verified server-side via Firebase Admin SDK (`Authorization: Bearer <JWT>`),
  including revocation and disabled-account checks.
- Role-based access control (`ADMIN`, `SHOP_OWNER`, `SHOP_STAFF` with page permissions) enforced in NestJS guards,
  services, and resource ownership checks.
- Application-layer payload encryption on top of TLS (X25519 key agreement, HKDF-SHA256, AES-256-GCM).
- Audit log entries for sensitive actions (shop approvals and status changes, product changes, password changes).
- Centralized `SessionService` auto-logout on genuine HTTP `401` using `Phoenix.rebirth`, deduplicated against simultaneous 401s.
- Deny-by-default `firestore.rules` and `storage.rules` (all business data flows through NestJS).
- Helmet security headers, strict CORS allowlist, configurable rate limiting (HTTP `429`), magic-byte image validation, and integer minor units (paise) for monetary values.

## Local Setup

### Backend
```bash
cd backend
cp .env.example .env
npm ci
npm run build
npm test
npm run start:dev
```

### Seed Synthetic Demo Data
```bash
cd backend
# Local emulators (recommended). The script refuses a partial emulator setup.
FIRESTORE_EMULATOR_HOST=localhost:8080 FIREBASE_AUTH_EMULATOR_HOST=localhost:9099 \
FIREBASE_STORAGE_EMULATOR_HOST=localhost:9199 \
SEED_ADMIN_EMAIL="admin@example.test" SEED_ADMIN_PASSWORD="<strong-password>" \
SEED_OWNER_EMAIL="owner@example.test" SEED_OWNER_PASSWORD="<strong-password>" \
npm run seed

# A live project needs Firebase Admin credentials and an explicit confirmation flag:
# ... npm run seed -- --allow-production
```
Passwords must be 10-64 characters with upper and lower case letters, a number and a symbol.

### Seed Demo Sales Data (customers, purchases, staff roles)
Adds ~24 customers, ~60 days of purchases built from each approved shop's real products, and three
staff logins per shop. It is additive for existing data: it only replaces documents it created earlier
(marked `isDemo`), never products, shops or real users. Requires Firebase Admin credentials
(`GOOGLE_APPLICATION_CREDENTIALS` or `gcloud auth application-default login`).
```bash
cd backend
SEED_STAFF_PASSWORD="<strong-password>" npm run seed:demo -- --allow-production
# one shop only:
SEED_STAFF_PASSWORD="<strong-password>" npm run seed:demo -- --allow-production --shop shop-malabar-fresh-mart
```
Deploy `firestore:indexes` first (`firebase deploy --only firestore:indexes --project vegham-904ee`) so the new
purchase and customer queries are indexed.

### Frontend
```bash
cd frontend
flutter pub get
flutter analyze
flutter test
flutter run -d chrome --wasm
```

### Local End-to-End Run (Firebase Emulators)
```bash
# 1. Backend for the Functions emulator
cd backend && npm ci && npm run build && cd ..

# 2. Web app wired to the Auth emulator (any build mode)
cd frontend && flutter build web --wasm --release --dart-define=EMULATOR_HOST=localhost && cd ..

# 3. Emulators: Auth 9099, Firestore 8080, Storage 9199, Functions 5001, Hosting 5000
firebase emulators:start --only auth,firestore,storage,functions,hosting --project vegham-904ee
```
- firebase-tools 16 needs JDK 25 for the emulators. With an older JDK, run the same command through
  `npx firebase-tools@13 emulators:start ...`.
- The production Content-Security-Policy in `firebase.json` only allows Google endpoints. For a local Hosting
  emulator run, add `http://localhost:9099` to `connect-src` in a local, uncommitted copy.
- Seed the emulators with the command above, then open `http://localhost:5000/login` (shop portal) and
  `http://localhost:5000/admin/login` (admin). The app shows "Running in emulator mode" and stays on the
  emulators across reloads.

### Production Builds
```bash
# 1. Build backend (TypeScript -> dist/)
cd backend
npm run lint
npm test
npm run build
cd ..

# 2. Build Flutter WebAssembly (mandatory for web)
cd frontend
flutter test
flutter build web --wasm --release
cd ..

# 3. Android Release APK (optional mobile build)
cd frontend
flutter build apk --release
cd ..
```

### Firebase Deployment
```bash
# Full deploy (rules, indexes, storage, backend functions, and hosting)
firebase deploy --only firestore:rules,firestore:indexes,storage,functions,hosting --project vegham-904ee

# If a machine hits the default 10s Functions discovery timeout:
# PowerShell: $env:FUNCTIONS_DISCOVERY_TIMEOUT="60"; firebase deploy --only firestore:rules,firestore:indexes,storage,functions,hosting --project vegham-904ee
# Bash/macOS/Linux: FUNCTIONS_DISCOVERY_TIMEOUT=60 firebase deploy --only firestore:rules,firestore:indexes,storage,functions,hosting --project vegham-904ee

# Hosting-only deploy (after rebuilding frontend/build/web or changing firebase.json headers)
firebase deploy --only hosting --project vegham-904ee
```

## Test Login Credentials

Assessment accounts exist for each role. Their passwords are shared privately with reviewers and are never
committed to this repository.

| Role | Sign-in | URL |
| --- | --- | --- |
| Admin | username `admin` (or `admin@vegham.demo`) | `https://vegham-904ee.web.app/admin/login` |
| Approved shop owner (Malabar Fresh Mart) | email `irfan.malabar@gmail.com` | `https://vegham-904ee.web.app/login` |
| Employee (custom role) | username created under Staff & Roles | `https://vegham-904ee.web.app/login` |

### Staff / role-based users (IAM style)
The shop owner creates staff under **Staff & Roles**, picks a username, and chooses exactly which pages
that person can open: Dashboard, Purchases, Products, Customers, Analytics, Profile, Settings.
Staff sign in at `/login` with their **username** (no email needed) and only see their assigned pages.
The owner can edit pages, change the username or password, generate a new password, suspend or delete.
Staff can never open Staff & Roles. Staff change their own password from the account menu.

After `npm run seed:demo`, each shop gets these logins (password = the `SEED_STAFF_PASSWORD` you used;
`<shop>` is the first word of the shop id, e.g. `malabar` for `shop-malabar-fresh-mart`):

| Role | Username | Pages |
| --- | --- | --- |
| Branch Manager | `manager.<shop>` | Dashboard, Purchases, Products, Customers, Analytics |
| Cashier | `cashier.<shop>` | Purchases, Analytics |
| Store Keeper | `stock.<shop>` | Dashboard, Products |

