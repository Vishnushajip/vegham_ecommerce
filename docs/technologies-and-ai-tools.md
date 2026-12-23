# Technologies and AI Tools

## Application stack

### Frontend: one Flutter app for the Admin Panel and the Shop Owner Portal
| Area | Technology |
|---|---|
| Framework | Flutter 3.50.4 (stable), Dart 3.14 |
| Web build | WebAssembly only (`flutter build web --wasm --release`, skwasm renderer) |
| State management | Riverpod 2.6 (`Notifier` / `AsyncNotifier`), MVVM |
| Routing | GoRouter 14.8 with role- and permission-based redirects |
| Networking | Dio 5.8 through one central `ApiClient` (timeouts, retries, deduplication, error mapping) |
| Authentication | Firebase Authentication (`firebase_auth` 7.2) |
| Session reset | `flutter_phoenix` (full state reset on logout or `401`) |
| Device features | `connectivity_plus` (offline and slow-network states), `geolocator` (shop GPS), `image_picker` |
| Payload encryption | `cryptography` 2.9 (X25519, HKDF-SHA256, AES-256-GCM) |
| Design system | `AppColors`, `AppFonts` (Google Fonts **Outfit**), `AppSpacing`, `AppRadius`, shared `App*` widgets |

### Backend: NestJS modular monolith on Cloud Functions
| Area | Technology |
|---|---|
| Runtime | Node.js 22, TypeScript 5.7 |
| Framework | NestJS 11 on Express 5 |
| Hosting | Firebase Cloud Functions Gen 2 HTTPS function `api` (`asia-south1`) |
| Firebase access | Firebase Admin SDK 13 (ID token verification, Firestore, Storage, Auth user management) |
| Security | Helmet 8, `express-rate-limit` 7 (`429` + `Retry-After`), strict CORS allowlist, `class-validator` / `class-transformer` DTO validation, payload size limits |
| Secrets | Google Secret Manager (`API_ENCRYPTION_PRIVATE_KEY`) |
| API docs | `@nestjs/swagger` |
| Tests | Jest 29, Supertest 7, in-memory Firebase fake |

### Firebase platform (project `vegham-904ee`)
- **Authentication**: email/password; employees sign in with a username.
- **Cloud Firestore**: shops, products, users, categories, audit logs, dashboard counters. Deny-by-default rules;
  composite indexes in `firestore.indexes.json`.
- **Cloud Storage**: shop and product images, served through the API. Deny-by-default rules.
- **Hosting**: serves the WASM build. Rewrites `/api/v1/**` to the `api` function before the SPA fallback.
- **Emulator Suite**: Auth, Firestore, Storage, Functions and Hosting for local end-to-end testing.

### Tooling
- Firebase CLI for emulators and deployment.
- GitHub Actions (`.github/workflows/ci.yml`):
  - Backend: lint, build and test.
  - Frontend: analyze, test and a WASM release build.
- `flutter analyze`, `dart format`, ESLint.

## AI tools used

### Claude Code (Anthropic), model Claude Opus 5.5, in the Antigravity IDE extension
Claude Code worked as a coding agent in the repository. It read the code, ran commands and edited files.
The final completion and audit pass used several Claude Code sessions in parallel:
- **Requirements audit and completion.** Checked each assessment requirement against the code and fixed the gaps:
  - Catalog and pricing rules, duplicate-product detection and audit events.
  - A web fix that keeps the Auth emulator connected after a page reload.
  - Password change for every signed-in user.
  - Staff usernames in the shop account menu and layout overflow fixes.
- **UI/UX redesign.** Adaptive shells, a profile menu that holds Settings, a custom dropdown, the splash screen and motion.
- **Product creation loading state.** A separate session worked on product creation getting stuck while loading.

How the tools assisted:
- **Code audit.** Traced each requirement through the views, view models, repositories, controllers, services and rules.
- **Implementation and tests.** Wrote code and Flutter or Jest tests for the gaps it found.
- **Verification.** Ran `flutter analyze`, `dart format`, `flutter test`, `npm run lint`, `npm run build`, `npm test`
  and the WASM release build.
- **Manual QA.** Drove Chrome through the Claude in Chrome extension against the local Firebase emulators,
  with synthetic data, across both roles and several screen widths.
- **Documentation and deployment.** Updated the README and these documents, and ran the documented Firebase deploy commands.

### How AI output was checked
- Automated checks: every change had to pass the analyzers, formatters and test suites listed above.
- Behaviour was confirmed in the running app on the emulators before it counted as done. Problems found
  this way were fixed and checked again, for example the Auth emulator connection lost on reload and a Settings overflow at 320px.
- Authenticated testing ran against the local emulators with synthetic data. The live site was checked without signing in.
- The developer reviews the changes before they are committed and pushed.
