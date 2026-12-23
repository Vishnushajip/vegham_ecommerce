# API Documentation (`/api/v1`)

All protected endpoints require:
```
Authorization: Bearer <FIREBASE_ID_TOKEN>
```

## Transport Encryption
On top of HTTPS, request and response bodies are encrypted at the application layer:
1. The client fetches the server's public key from `GET /security/handshake`.
2. Each request derives a key with X25519 + HKDF-SHA256 and encrypts the body with AES-256-GCM.
   Replayed or stale requests (outside the allowed clock skew) are rejected.
3. Requests that are not encrypted are rejected with `400 ENCRYPTION_REQUIRED`.

These paths are exempt: `/security/handshake`, `/health`, `/uploads/file`, `/docs`.
The Flutter `ApiClient` handles encryption automatically, so repositories never deal with it.

## Standard Envelopes
- Success: `{ "success": true, "data": ..., "message": "Success" }`
- Paginated: `{ "success": true, "data": [...], "pagination": { "nextCursor": "...", "hasMore": true }, "message": "Success" }`
- Error: `{ "success": false, "message": "...", "errorCode": "...", "requestId": "..." }`

## Access Model
- `ADMIN` users act on the platform. A route lists the platform permission it needs, such as `shops.approve`.
- `SHOP_OWNER` users have every shop permission for their own shop only.
- Shop employees (`SHOP_STAFF`) have only the pages and permissions of their role. They always stay inside
  their employer's shop: a request for another shop's data returns `403`.
- A disabled account or revoked session returns `401`, and the app signs out once.
  A forbidden action returns `403`; the app shows an error and keeps the session.

## Endpoints

### Public and session
| Method | Path | Access | Description |
|---|---|---|---|
| GET | `/health` | Public | Lightweight health check |
| GET | `/security/handshake` | Public | Server public key for payload encryption |
| GET | `/categories` | Public | List active categories (`?type=SHOP\|PRODUCT`) |
| POST | `/auth/register-owner` | Public + Bearer | Create the `SHOP_OWNER` profile for a new Firebase account |
| GET | `/auth/me` | Signed in | Current profile, role, page permissions and linked shop |
| PATCH | `/auth/me` | Signed in | Update own name and mobile number |
| PATCH | `/auth/me/preferences` | Signed in | Update own UI preferences |
| POST | `/auth/change-password` | Signed in | Set a new password (`{ newPassword }`, 10–64 chars with upper, lower, digit and symbol). Requires a sign-in within the last 5 minutes (`403 RECENT_SIGN_IN_REQUIRED`), then revokes other sessions |
| POST | `/auth/session` | Signed in | Record a sign-in |
| POST | `/auth/logout` | Signed in | Revoke Firebase refresh tokens |

### Dashboard, shops and audit
| Method | Path | Access | Description |
|---|---|---|---|
| GET | `/dashboard` | `dashboard.view` | Live dashboard statistics |
| POST | `/dashboard/recompute` | `dashboard.manage` | Recompute summary counters from Firestore |
| GET | `/shops` | `shops.view` | Paginated shops (`categoryId`, `deliveryZone`, `approvalStatus`, `search`, `cursor`, `limit`) |
| GET | `/shops/me` | Shop member | Current user's shop |
| GET | `/shops/:id` | Admin or shop member | Shop details |
| POST | `/shops/register` | `SHOP_OWNER` | Register a shop (starts `PENDING`, inactive) |
| POST | `/shops` | `shops.create` | Create a shop as admin |
| PATCH | `/shops/:id` | `shops.edit` / own shop `settings.edit` | Update shop details |
| PATCH | `/shops/:id/approve` | `shops.approve` | Approve and activate |
| PATCH | `/shops/:id/reject` | `shops.reject` | Reject with an optional reason |
| PATCH | `/shops/:id/active` | `shops.activate` / `shops.deactivate` | Activate or deactivate an approved shop |
| GET | `/audit-logs` | `audit.view` | Recent audit log entries (a shop sees only its own) |

### Products and uploads
| Method | Path | Access | Description |
|---|---|---|---|
| GET | `/products` | `products.view` | Paginated products (`shopId`, `categoryId`, `isAvailable`, `search`, `cursor`, `limit`) |
| GET | `/products/:id` | `products.view` | Product details |
| POST | `/products` | `products.create` | Create a product. The shop must be approved and active. A duplicate name returns `409 DUPLICATE_PRODUCT` |
| PATCH | `/products/:id` | `products.edit` | Update a product |
| PATCH | `/products/:id/availability` | `products.edit` | Mark available or out of stock. Zero quantity cannot be available (`409 OUT_OF_STOCK`) |
| DELETE | `/products/:id` | `products.delete` | Soft-delete a product and update counters |
| POST | `/uploads/image` | Signed in, with upload rights | Upload a validated JPEG, PNG or WebP image (`base64Data`, `folder`) |
| GET | `/uploads/file?path=...` | Public | Stream an uploaded image with cache headers |

### Customers and orders
| Method | Path | Access | Description |
|---|---|---|---|
| GET | `/customers` | `customers.view` | Shop customers |
| GET | `/customers/:customerId` | `customers.view` | Customer details |
| GET | `/orders` | `orders.view` or `customers.view` | Shop purchases |
| GET | `/orders/analytics` | `analytics.view` or `dashboard.view` | Sales analytics |

### Shop employees (used by the shop portal's Staff & Roles page)
Shop owners manage their own shop. Admins can manage any shop (`shops.view` / `shops.edit`). Employees cannot call these.

| Method | Path | Access | Description |
|---|---|---|---|
| GET | `/staff` | `employees.view` | List the shop's employees |
| POST | `/staff` | `employees.create` | Create an employee. A unique username and a temporary password are generated server-side; the password is returned once |
| PATCH | `/staff/:uid` | `employees.edit` | Change role, pages, username, name or status |
| POST | `/staff/:uid/reset-password` | `employees.manage` | Generate a new temporary password |
| DELETE | `/staff/:uid` | `employees.delete` | Delete an employee and their sign-in account |

### Identity and access management (API only)
These endpoints manage custom roles and members for both the platform and shop scopes.
The web app does not call them yet.

| Method | Path | Description |
|---|---|---|
| GET | `/iam/catalog` | Permission catalog for the caller's scope |
| GET / POST | `/iam/roles` | List or create roles |
| GET / PATCH | `/iam/roles/:id` | Read or edit a role |
| GET | `/iam/roles/:id/members` | Members holding a role |
| POST | `/iam/roles/:id/duplicate` | Copy a role |
| POST | `/iam/roles/:id/delete` | Delete a role. A role still held by members needs `reassignToRoleId` (otherwise `409 ROLE_IN_USE`) |
| GET / POST | `/iam/members` | List or create members (accounts get a generated username and temporary password) |
| GET / PATCH / DELETE | `/iam/members/:uid` | Read, edit (role, status) or delete a member |
| POST | `/iam/members/:uid/reset-password` | Issue a new temporary password, which must be changed at next sign-in |
| POST | `/iam/members/:uid/revoke-sessions` | Sign the member out everywhere |

### Platform settings
| Method | Path | Access | Description |
|---|---|---|---|
| GET | `/platform-settings` | `settings.view` | Platform settings |
| GET | `/platform-settings/support` | Signed in | Support contact details |
| PATCH | `/platform-settings` | `settings.edit` | Update platform settings |
