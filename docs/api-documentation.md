# API Documentation (`/api/v1`)

All protected endpoints require:
```
Authorization: Bearer <FIREBASE_ID_TOKEN>
```

## Standard Envelopes
- Success: `{ "success": true, "data": ..., "message": "Success" }`
- Paginated: `{ "success": true, "data": [...], "pagination": { "nextCursor": "...", "hasMore": true }, "message": "Success" }`
- Error: `{ "success": false, "message": "...", "errorCode": "...", "requestId": "..." }`

## Endpoints

| Method | Path | Auth | Description |
|---|---|---|---|
| GET | `/health` | Public | Lightweight health check |
| GET | `/categories` | Public | List active categories (`?type=SHOP\|PRODUCT`) |
| POST | `/auth/register-owner` | Public + Bearer | Create `SHOP_OWNER` user profile from Firebase token |
| GET | `/auth/me` | Any | Get current user profile & linked shop |
| POST | `/auth/logout` | Any | Revoke Firebase refresh tokens |
| GET | `/dashboard` | ADMIN | Get live dashboard statistics |
| POST | `/dashboard/recompute` | ADMIN | Recompute summary counters from Firestore |
| GET | `/shops` | ADMIN | Paginated shops list (`categoryId`, `deliveryZone`, `approvalStatus`, `search`, `cursor`, `limit`) |
| GET | `/shops/me` | Any | Get current owner's shop |
| GET | `/shops/:id` | Owner/Admin | Get shop details |
| POST | `/shops/register` | SHOP_OWNER | Register shop (defaults to `PENDING`, `isActive: false`) |
| POST | `/shops` | ADMIN | Create shop as admin |
| PATCH | `/shops/:id` | Owner/Admin | Update shop details |
| PATCH | `/shops/:id/approve` | ADMIN | Approve shop and activate |
| PATCH | `/shops/:id/reject` | ADMIN | Reject shop with optional reason |
| PATCH | `/shops/:id/active` | ADMIN | Activate or deactivate approved shop |
| GET | `/products` | Owner/Admin | Paginated products (`shopId`, `categoryId`, `isAvailable`, `search`, `cursor`, `limit`) |
| GET | `/products/:id` | Owner/Admin | Get product details |
| POST | `/products` | Owner/Admin | Create product (approved & active shop required for owners) |
| PATCH | `/products/:id` | Owner/Admin | Update product |
| PATCH | `/products/:id/availability` | Owner/Admin | Toggle available / out-of-stock |
| DELETE | `/products/:id` | Owner/Admin | Soft-delete product & update `totalProducts` |
| POST | `/uploads/image` | Any | Upload validated JPEG/PNG/WebP image (`base64Data`, `folder`) |
| GET | `/uploads/file?path=...` | Public | Stream uploaded image with cache headers |
| GET | `/audit-logs` | ADMIN | List recent admin/owner audit logs |
