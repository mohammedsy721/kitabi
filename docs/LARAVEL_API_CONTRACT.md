# Kitabi (كتابي) — Laravel REST API (Sanctum) Contract

This specification defines the exact HTTP REST API contract consumed by the **Kitabi (كتابي)** Flutter mobile client (`lib/core/network/` and `lib/features/*/data/repositories/remote_*.dart`).

---

## 1. Base URL, Headers & Response Envelopes

- **Default Development Base URL (Android Emulator):** `http://10.0.2.2:8000/api`
- **Localhost / iOS Simulator:** `http://127.0.0.1:8000/api`
- **Production Override:** Pass `--dart-define=KITABI_API_URL=https://api.example.com/api` or configure live at runtime from **Server Settings** (`ServerConfigSheet`).

### Required Request Headers
| Header | Value | Notes |
| --- | --- | --- |
| `Accept` | `application/json` | Required on every request so Laravel returns JSON errors (`401`/`422`). |
| `Content-Type` | `application/json` | Required for `POST`, `PUT`, and `PATCH` JSON bodies. |
| `Authorization` | `Bearer <sanctum_token>` | Injected automatically from `flutter_secure_storage` when signed in. |
| `Accept-Language` | `ar` \| `en` | Synchronized dynamically with the user's selected UI locale. |

### Accepted Response Envelopes
The Flutter client's `extractData` / `extractList` (`lib/core/network/api_response.dart`) gracefully accepts:
- Laravel API Resources: `{ "data": { ... } }` or `{ "data": [ ... ] }`
- Laravel Paginated Collections: `{ "data": [ ... ], "meta": { "current_page": 1, "last_page": 1, "per_page": 15, "total": 20 }, "links": { ... } }`
- Raw JSON objects `{ ... }` or raw arrays `[ ... ]`

### Media & Book Cover URLs (`php artisan storage:link`)
- `cover_url` / `book_cover_url` / `avatar_url` may be `null`, a full `http(s)://...` URL, or a Laravel storage path such as `/storage/books/cover.jpg` or `books/cover.jpg`.
- `AppConfig.resolveMediaUrl(...)` automatically joins relative paths with the active server origin (stripping `/api`), and `null`/empty strings trigger the classic hardcover fallback.

### Standard Error Payloads
- **`422 Unprocessable Entity` (Validation):**
```json
{
  "message": "The phone has already been taken.",
  "errors": {
    "phone": ["The phone has already been taken."],
    "password": ["The password field must be at least 6 characters."]
  }
}
```
- **`401 Unauthorized` (Token Expired / Revoked):**
```json
{
  "message": "Unauthenticated."
}
```
  > On any protected endpoint (excluding `/login`, `/register`, `/forgot-password`, `/reset-password`), a `401` response clears local Sanctum credentials, resets all active Cubit caches, shows a localized session-expired toast, and redirects cleanly to `/login`.

---

## 2. Canonical Enum Values

| Domain | Field | Allowed Values |
| --- | --- | --- |
| User | `role` | `borrower`, `owner` |
| Order | `status` | `preparing`, `sent`, `received` |
| Order Payment | `payment_status` | `unpaid`, `paid` |
| Notification | `type` | `return_reminder`, `new_order`, `order_status_changed` |

---

## 3. Endpoint Reference Table

| Module | Method & Path | Auth | Purpose |
| --- | --- | --- | --- |
| Health | `GET /api/health` | Public | Server liveness & latency check |
| Auth | `POST /api/register` | Public | Register a new `borrower` account |
| Auth | `POST /api/login` | Public | Authenticate by `phone` + `password` |
| Auth | `POST /api/logout` | Sanctum | Revoke current Sanctum token |
| Profile | `GET /api/user` | Sanctum | Fetch authenticated user profile |
| Profile | `PUT /api/profile` | Sanctum | Update `name`, `location`, `payment_info` |
| Categories | `GET /api/categories` | Public/Sanctum | List categories with `books_count` |
| Books | `GET /api/books` | Public/Sanctum | List/search books (`?category_id=&search=`) |
| Books | `GET /api/books/{id}` | Public/Sanctum | Single book details |
| Owner Books | `POST /api/owner/books` | Owner | Create a new book |
| Owner Books | `PUT /api/owner/books/{id}` | Owner | Update existing book details |
| Owner Books | `PATCH /api/owner/books/{id}/stock` | Owner | Adjust `available_quantity` |
| Favorites | `GET /api/favorites` | Borrower | List borrower's saved favorite books |
| Favorites | `POST /api/favorites/{bookId}/toggle` | Borrower | Toggle bookmark state |
| Orders | `POST /api/orders` | Borrower | Create multi-book borrowing order |
| Orders | `GET /api/orders` | Borrower | List borrower's orders |
| Orders | `GET /api/orders/{id}` | Sanctum | Fetch order details |
| Orders | `PATCH /api/orders/{id}/status` | Borrower | Update order status (`received`, etc.) |
| Owner Orders | `GET /api/owner/orders` | Owner | List all orders (`?status=&payment_status=`) |
| Owner Orders | `PATCH /api/owner/orders/{id}/status` | Owner | Update order status + transactional stock deduction |
| Owner Orders | `PATCH /api/owner/orders/{id}/payment-status` | Owner | Toggle `unpaid` / `paid` |
| Notifications | `GET /api/notifications` | Sanctum | List role-scoped alerts & return reminders |
| Notifications | `PATCH /api/notifications/{id}/read` | Sanctum | Mark one notification as read |
| Notifications | `PATCH /api/notifications/read-all` | Sanctum | Mark all user notifications as read |
| Reports | `GET /api/reports/summary` | Sanctum | Role-scoped analytics (`?from=YYYY-MM-DD&to=YYYY-MM-DD`) |

---

## 4. Detailed JSON Payloads

### Health Check

#### `GET /api/health`
Response (`200 OK`):
```json
{
  "status": "ok",
  "service": "kitabi-api",
  "timestamp": "2026-11-28T18:00:00Z"
}
```

---

### Authentication & Profile

#### `POST /api/register`
Request:
```json
{
  "name": "Sara Al-Masri",
  "phone": "0911111111",
  "password": "password123",
  "password_confirmation": "password123",
  "role": "borrower",
  "location": "Damascus - Mezzeh, Al-Jalaa St.",
  "payment_info": "Cash on Delivery / ShamCash 0911111111"
}
```
Response (`201 Created`):
```json
{
  "data": {
    "token": "1|laravel_sanctum_plain_text_token",
    "user": {
      "id": 1,
      "name": "Sara Al-Masri",
      "phone": "0911111111",
      "role": "borrower",
      "location": "Damascus - Mezzeh, Al-Jalaa St.",
      "payment_info": "Cash on Delivery / ShamCash 0911111111",
      "avatar_url": null,
      "created_at": "2026-11-28T10:00:00Z"
    }
  }
}
```

#### `POST /api/login`
Request:
```json
{
  "phone": "0922222222",
  "password": "password123"
}
```
Response (`200 OK`): same `token` + `user` payload shape as `/api/register`. Invalid credentials return `401` or `422`.

#### `POST /api/logout`
Response (`200 OK`):
```json
{
  "message": "Logged out successfully."
}
```

#### `GET /api/user`
Response (`200 OK`):
```json
{
  "data": {
    "id": 1,
    "name": "Sara Al-Masri",
    "phone": "0911111111",
    "role": "borrower",
    "location": "Damascus - Mezzeh, Al-Jalaa St.",
    "payment_info": "Cash on Delivery",
    "avatar_url": "/storage/avatars/sara.jpg",
    "created_at": "2026-11-28T10:00:00Z"
  }
}
```

#### `PUT /api/profile`
Request:
```json
{
  "name": "Sara Al-Masri",
  "location": "Damascus - Malki",
  "payment_info": "Syriatel Cash 0911111111"
}
```
Response (`200 OK`): returns updated `User` resource inside `{ "data": { ... } }`.

---

### Catalog & Library Owner Books

#### `GET /api/categories`
Response (`200 OK`):
```json
{
  "data": [
    {
      "id": 1,
      "name_ar": "الأدب",
      "name_en": "Literature",
      "icon_key": "book_open",
      "books_count": 3
    },
    {
      "id": 2,
      "name_ar": "البرمجة والتقنية",
      "name_en": "Programming & Tech",
      "icon_key": "code",
      "books_count": 3
    }
  ]
}
```

#### `GET /api/books?category_id={id}&search={query}`
Response (`200 OK`):
```json
{
  "data": [
    {
      "id": 1,
      "title": "Clean Code",
      "author": "Robert C. Martin",
      "category_id": 2,
      "category_name_ar": "البرمجة والتقنية",
      "category_name_en": "Programming & Tech",
      "available_quantity": 4,
      "price": "12.50",
      "description": "A handbook of agile software craftsmanship.",
      "cover_url": "/storage/books/clean_code.jpg",
      "is_favorite": false
    }
  ],
  "meta": {
    "current_page": 1,
    "last_page": 1,
    "per_page": 15,
    "total": 15
  }
}
```
> Note: Nested `category: { id, name_ar, name_en }` objects and Laravel decimal strings (`"12.50"`) are parsed automatically.

#### `GET /api/books/{id}`
Response (`200 OK`): `{ "data": { ...BookObject } }`.

#### `POST /api/owner/books` & `PUT /api/owner/books/{id}`
Request:
```json
{
  "title": "Clean Architecture",
  "author": "Robert C. Martin",
  "category_id": 2,
  "available_quantity": 5,
  "price": 10.0,
  "description": "A craftsman's guide to software structure and design.",
  "cover_url": "/storage/books/clean_architecture.jpg"
}
```
Response (`201 Created` / `200 OK`): `{ "data": { ...BookObject } }`.

#### `PATCH /api/owner/books/{id}/stock`
Request:
```json
{
  "available_quantity": 8
}
```
Response (`200 OK`): `{ "data": { ...BookObject } }`.

---

### Favorites (Borrower)

#### `GET /api/favorites`
Response (`200 OK`): `{ "data": [ ...BookObjects ] }` (or array items containing nested `book` objects).

#### `POST /api/favorites/{bookId}/toggle`
Response (`200 OK`):
```json
{
  "data": {
    "is_favorite": true
  }
}
```

---

### Borrowing Orders & Transactional Stock Deduction

#### `POST /api/orders`
Request (`return_date` is formatted strictly as `YYYY-MM-DD` per book item):
```json
{
  "location": "Damascus - Mezzeh, Al-Jalaa St.",
  "payment_info": "Cash on Delivery",
  "items": [
    {
      "book_id": 1,
      "quantity": 1,
      "return_date": "2026-12-05"
    },
    {
      "book_id": 4,
      "quantity": 2,
      "return_date": "2026-12-10"
    }
  ]
}
```
Response (`201 Created`):
```json
{
  "data": {
    "id": 9,
    "order_number": "KTB-1009",
    "borrower_id": 1,
    "borrower_name": "Sara Al-Masri",
    "borrower_phone": "0911111111",
    "location": "Damascus - Mezzeh, Al-Jalaa St.",
    "payment_info": "Cash on Delivery",
    "status": "preparing",
    "payment_status": "unpaid",
    "stock_deducted": false,
    "total_price": "26.50",
    "created_at": "2026-11-28T18:10:00Z",
    "items": [
      {
        "id": 19,
        "book_id": 1,
        "book_title": "Clean Code",
        "book_author": "Robert C. Martin",
        "book_cover_url": "/storage/books/clean_code.jpg",
        "quantity": 1,
        "unit_price": "12.50",
        "return_date": "2026-12-05"
      }
    ]
  }
}
```
> **Server Side Effect:** Creating an order should also emit a `new_order` notification record targeting the Library Owner.

#### `GET /api/orders`, `GET /api/orders/{id}`, `GET /api/owner/orders`
- `GET /api/orders`: returns orders belonging to the authenticated borrower.
- `GET /api/owner/orders?status=preparing|sent|received&payment_status=unpaid|paid`: returns all orders for the Library Owner.
- `GET /api/orders/{id}`: returns single order object `{ "data": { ...OrderObject } }`.

#### `PATCH /api/owner/orders/{id}/status` & `PATCH /api/orders/{id}/status`
Request:
```json
{
  "status": "sent"
}
```
**CRITICAL BUSINESS RULE — Atomic Stock Deduction inside DB Transaction:**
> When an order transitions into `"sent"` **and** `stock_deducted` is `false`:
> 1. Execute inside `DB::transaction(...)` with row locks (`lockForUpdate()`).
> 2. Verify each line item has `book.available_quantity >= item.quantity`; otherwise abort with `422 Unprocessable Entity` (`"Insufficient stock..."`).
> 3. Decrement `book.available_quantity` by `item.quantity`.
> 4. Set `order.stock_deducted = true` and `order.status = 'sent'` so duplicate transitions never double-deduct stock.
> 5. Emit an `order_status_changed` notification targeting the Borrower.

#### `PATCH /api/owner/orders/{id}/payment-status`
Request:
```json
{
  "payment_status": "paid"
}
```
Response (`200 OK`): `{ "data": { ...OrderObject } }`.

---

### Notifications

#### `GET /api/notifications`
Response (`200 OK`):
```json
{
  "data": [
    {
      "id": 1,
      "target_role": "borrower",
      "type": "return_reminder",
      "title_ar": "تذكير بموعد إرجاع الطلب #KTB-1002",
      "title_en": "Return Reminder for Order #KTB-1002",
      "body_ar": "موعد إرجاع «Clean Code» خلال يومين.",
      "body_en": "Clean Code is due back in 2 days.",
      "related_order_id": 2,
      "remaining_days": 2,
      "is_read": false,
      "created_at": "2026-11-28T17:30:00Z"
    }
  ]
}
```

#### `PATCH /api/notifications/{id}/read`
Response (`200 OK`): returns updated `Notification` with `"is_read": true`.

#### `PATCH /api/notifications/read-all`
Response (`200 OK`): `{ "message": "All notifications marked as read." }`.

---

### Reports & Analytics

#### `GET /api/reports/summary?from=YYYY-MM-DD&to=YYYY-MM-DD`
Scope automatically by authenticated user role (`owner`: library-wide metrics; `borrower`: scoped to `borrower_id = auth()->id()`).

Response (`200 OK`):
```json
{
  "data": {
    "from_date": "2026-10-30",
    "to_date": "2026-11-28",
    "total_orders_count": 8,
    "total_borrowed_books_count": 15,
    "total_value": "142.50",
    "paid_orders_count": 5,
    "unpaid_orders_count": 3,
    "status_breakdown": {
      "preparing": 2,
      "sent": 3,
      "received": 3
    },
    "time_series": [
      {
        "label": "Nov 22",
        "orders_count": 2,
        "borrowed_books_count": 4
      },
      {
        "label": "Nov 28",
        "orders_count": 3,
        "borrowed_books_count": 5
      }
    ],
    "category_stats": [
      {
        "category_id": 2,
        "name_ar": "البرمجة والتقنية",
        "name_en": "Programming & Tech",
        "borrowed_books_count": 6,
        "orders_count": 4
      }
    ]
  }
}
```
