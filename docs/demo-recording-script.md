# Demo Recording Script (about 5 minutes)

A script for a short narrated screen recording of Vegham Delivery. Record it on the live site with the
assessment accounts (passwords are shared privately). Use a desktop browser window for the admin scenes and
the Android app or a phone-sized browser window for the shop owner scenes.

Before recording:
- Have one shop in **Pending** state with a photo, GPS location and zone. Register it from the shop owner
  portal (`/register`) shortly before recording, or use an existing pending shop.
- Have a product image file ready to upload.
- Close other tabs and turn off notifications.

## 1. Introduction (0:00–0:20)
**Screen:** `https://vegham-904ee.web.app/admin/login`

> "This is Vegham Delivery: one Flutter app, built for WebAssembly, that serves an admin panel and a shop owner
> portal. A NestJS API on Firebase Cloud Functions and Firestore sits behind it."

## 2. Admin sign-in and live dashboard (0:20–0:45)
**Actions:** Sign in as the admin. The dashboard opens.

> "The admin signs in with a username. These counters (total, active, pending and rejected shops, and
> products) come from the database and update right after each change."

## 3. Shop management, filters and search (0:45–1:20)
**Actions:**
1. Open **Shops**.
2. Pick a category in the category dropdown, then pick a delivery zone.
3. Type part of a shop name in search, then clear the filters.

> "Filtering and search happen on the server. Lists use cursor-based pagination: the next page loads as you
> scroll, and it resets when a filter changes."

## 4. Approve a pending shop (1:20–1:50)
**Actions:**
1. Filter by **Pending** and open the pending shop to show its photo, location and zone.
2. Click **Approve** and confirm.
3. Go back to the dashboard.

> "Approval changes the status at once in the UI while the request runs in the background. If the request
> fails, the change is rolled back. The dashboard counters update in the same database transaction."

## 5. Shop owner portal: products (1:50–3:00)
**Screen:** Phone layout, `https://vegham-904ee.web.app/login`

**Actions:**
1. Sign in as the approved shop owner. Show the bottom navigation.
2. Open **Products** and tap **Add product**:
   - Enter a name, category, price, offer price and quantity.
   - Upload the image and save.
3. Edit the product: change the price and the quantity.
4. Toggle it to **Out of stock**, then back to **Available**.
5. Switch to the admin window. Open the shop's products and show the same product, then the dashboard product count.

> "Owners can manage products only after approval. The backend checks that the product belongs to the
> owner's shop, so one shop can never read or change another shop's data. A quantity of zero cannot be
> marked available."

## 6. Employees and roles (3:00–3:40)
**Actions:**
1. As the owner, open **Staff & Roles** and add an employee with a custom set of pages.
2. Show the generated username and the one-time temporary password.
3. Sign in as that employee in a private window. Show that only the assigned pages appear. Typing
   `/shop/staff` in the address bar redirects away.
4. From the account menu, open **Change password**.

> "Usernames and temporary passwords are generated on the server, and passwords are never stored by the app.
> Page permissions are checked in the router and again by the API on every request."

## 7. Responsive layouts (3:40–4:05)
**Actions:**
1. Resize the admin window from desktop width to tablet and phone widths.
2. Show the sidebar turning into a navigation rail and then a bottom bar, and the table turning into cards.

> "Breakpoints follow the design system. Forms, dropdowns and dialogs keep fixed maximum widths on large
> screens, and there is no overflow down to 320 pixels."

## 8. Architecture and security (4:05–4:40)
**Screen:** `docs/architecture.md` or the architecture diagram.

> "Each view talks to a Riverpod view model, which calls a repository and then one central API client. Firebase
> Hosting forwards `/api/v1` to the Cloud Function. Every request carries a Firebase ID token, which the
> backend verifies, along with the role, the page permissions and shop ownership. Bodies are encrypted at the
> application layer on top of HTTPS. A genuine `401` signs the user out once; offline or server errors never do."

## 9. Testing and deployment (4:40–5:00)
**Screen:** A terminal showing the `npm test` and `flutter test` summaries, or the CI run.

> "The backend has Jest and Supertest suites for guards, ownership, pagination and validation. The Flutter
> tests cover view models, validators, session reset and responsive layouts at several widths. The web build is
> a WebAssembly release deployed to Firebase Hosting, and the API runs as a Gen 2 Cloud Function."

## Notes
- Cursor pagination needs more than 20 rows to show a second page. With the demo data, show the backend test
  `pages through plain listings without duplicates or gaps` (`backend/test/catalog-rules.spec.ts`) instead.
- Do not show passwords, ID tokens or the browser's developer tools on screen.
- No recording has been made yet. This script is the deliverable until one is recorded.
