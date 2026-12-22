# Vegham Delivery — Admin Panel & Shop Owner Portal

Single monorepo containing the **Vegham Delivery** practical assessment built with:

- **Frontend (`frontend/`)**: Single Flutter application (Admin Panel Web + Shop Owner Portal Mobile) using **Riverpod**, **MVVM**, **GoRouter**, **Dio**, **Google Fonts (`Inter`)**, **Flutter Phoenix**, and **WebAssembly (WASM)** for web builds.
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
│   └── interview-preparation.md
├── backend/
│   └── src/
│       ├── config/
│       ├── common/ (constants, decorators, filters, guards, interceptors, types, utils)
│       ├── infrastructure/ (firebase, cache, storage)
│       ├── modules/ (auth, users, shops, products, categories, dashboard, audit, uploads, health)
│       └── scripts/seed.ts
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

### Security & Reliability
- Firebase Authentication signed JWT ID tokens verified server-side via Firebase Admin SDK (`Authorization: Bearer <JWT>`).
- Role-based access control (`ADMIN`, `SHOP_OWNER`) enforced in NestJS guards, services, and resource ownership checks.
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
SEED_ADMIN_PASSWORD="<strong-password>" SEED_OWNER_PASSWORD="<strong-password>" npm run seed
```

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

### Admin
- **Username / Email:** `admin` (or `admin@vegham.demo`)
- **Password:** `admin@123`
- **URL:** `https://vegham-904ee.web.app/admin/login`

### Shop Owner (Malabar Fresh Mart — Calicut, Kerala)
- **Email:** `irfan.malabar@gmail.com`
- **Password:** `Malabar@123`
- **URL:** `https://vegham-904ee.web.app/login`

### Staff / role-based users (IAM style)
The shop owner creates staff under **Staff & Roles**, picks a username, and chooses exactly which pages
that person can open: Dashboard, Purchases, Products, Customers, Analytics, Profile, Settings.
Staff sign in at `/login` with their **username** (no email needed) and only see their assigned pages.
The owner can edit pages, change the username or password, generate a new password, suspend or delete.
Staff can never open Staff & Roles.

After `npm run seed:demo`, each shop gets these logins (password = the `SEED_STAFF_PASSWORD` you used;
`<shop>` is the first word of the shop id, e.g. `malabar` for `shop-malabar-fresh-mart`):

| Role | Username | Pages |
| --- | --- | --- |
| Branch Manager | `manager.<shop>` | Dashboard, Purchases, Products, Customers, Analytics |
| Cashier | `cashier.<shop>` | Purchases, Analytics |
| Store Keeper | `stock.<shop>` | Dashboard, Products |

