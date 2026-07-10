# QC Module — API Guide for Flutter & Next.js

Quality Control (QC) module for the Yosbal backend. A QC user (tenant role `QC`) reviews COMPLETED contracts line-by-line. If any line fails, a **goback** contract (`DB-XXXXXXX`) is created for the same vendor to re-work the rejected lines. The vendor can accept or reject the goback. If rejected, the contract enters **DISPUTED** state for the QC/admin to resolve.

> **Swagger**: `/api/docs` (tag `qc` and `vendor`)  
> **Base URL**: `http://localhost:3000` (dev)  
> **Auth**: `Authorization: Bearer <JWT>` on every request

---

## Table of Contents

1. [Overview & State Machines](#1-overview--state-machines)
2. [Enums](#2-enums)
3. [Data Model (relevant fields)](#3-data-model-relevant-fields)
4. [Tenant-Side Endpoints (QC user — Next.js)](#4-tenant-side-endpoints-qc-user--nextjs)
5. [Vendor-Side Endpoints (Flutter)](#5-vendor-side-endpoints-flutter)
6. [WebSocket Events](#6-websocket-events)
7. [Permissions & Menu Catalog](#7-permissions--menu-catalog)
8. [End-to-End Flow](#8-end-to-end-flow)
9. [Payroll Impact](#9-payroll-impact)

---

## 1. Overview & State Machines

### QC review flow (contract-level)

```
Contract COMPLETED (qcStatus = null)
        │
        ▼
   POST /qc/contracts/:id/review
        │
        ▼
   qcStatus = PENDING  (QC reviewing lines)
        │
        ▼
   POST /qc/contracts/:id/review/finish
        │
        ├── all lines APPROVED ──▶ qcStatus = APPROVED  ✅ (eligible for payroll)
        │
        └── any line REJECTED  ──▶ qcStatus = REJECTED  ❌
                                        │
                                        ▼
                                 POST /qc/contracts/:id/goback
                                        │
                                        ▼
                                 Goback contract DB-XXXXXXX created
                                 gobackStatus = PENDING_APPROVAL
                                        │
                    ┌───────────────────┼───────────────────┐
                    ▼                                       ▼
          Vendor accepts                          Vendor rejects
       gobackStatus = ACCEPTED               gobackStatus = REJECTED
       goback → ACTIVE                        parent.qcStatus = DISPUTED
       (vendor re-works)                              │
                                                    ▼
                                      POST /qc/gobacks/:id/resolve-dispute
                                                    │
                                    ┌───────────────┼───────────────┐
                                    ▼                               ▼
                          APPROVE_ORIGINAL              CANCEL_ORIGINAL
                          qcStatus = APPROVED            qcStatus = REJECTED
                          (override QC)                 goback → CANCELLED
```

### Detail-line QC flow (per service line)

```
Line DELIVERED (qcStatus = null)
        │
        ▼  (startReview sets qcStatus = PENDING on all DELIVERED lines)
   qcStatus = PENDING
        │
        ├── PATCH .../review  (status: APPROVED) ──▶ qcStatus = APPROVED
        │
        └── PATCH .../review  (status: REJECTED) ──▶ qcStatus = REJECTED
                                                       (included in goback)
```

---

## 2. Enums

### `ContractQcStatus` (contract-level QC state)

| Value | Description |
|-------|-------------|
| `PENDING` | QC review in progress |
| `APPROVED` | All lines passed QC — eligible for payroll |
| `REJECTED` | At least one line failed — goback generated |
| `DISPUTED` | Vendor rejected the goback — requires intervention |
| `null` | QC has not started (contract just COMPLETED) |

### `DetailQcStatus` (per-line QC state)

| Value | Description |
|-------|-------------|
| `PENDING` | Line awaiting QC decision |
| `APPROVED` | Line passed QC |
| `REJECTED` | Line failed QC — included in goback |
| `null` | Line not yet reviewed or not DELIVERED |

### `GobackStatus` (goback contract state)

| Value | Description |
|-------|-------------|
| `PENDING_APPROVAL` | Goback sent to vendor, awaiting response |
| `ACCEPTED` | Vendor accepted — goback moved to ACTIVE |
| `REJECTED` | Vendor rejected — parent contract → DISPUTED |
| `null` | Not a goback contract |

---

## 3. Data Model (relevant fields)

### `ContractVendor` — new QC fields

```typescript
{
  // ... existing contract fields (id, number, vendorId, status, total, etc.)

  // QC review
  qcStatus: 'PENDING' | 'APPROVED' | 'REJECTED' | 'DISPUTED' | null;
  qcReviewedAt: string | null;       // ISO datetime
  qcReviewedById: string | null;     // User.id of the QC reviewer
  qcNotes: string | null;            // general QC notes

  // Goback tracking
  isGoback: boolean;                 // true = this contract IS a goback
  parentContractId: string | null;   // original contract (if isGoback=true)
  gobackStatus: 'PENDING_APPROVAL' | 'ACCEPTED' | 'REJECTED' | null;
}
```

### `DetailContract` — new QC fields

```typescript
{
  // ... existing detail fields (id, contractId, productId, quantity, unitPrice, subtotal, status, evidence, etc.)

  qcStatus: 'PENDING' | 'APPROVED' | 'REJECTED' | null;
  qcReviewedAt: string | null;       // ISO datetime
  qcNotes: string | null;            // per-line QC remark
}
```

### Contract response shape (QC endpoints)

```typescript
interface QcContract {
  id: string;
  number: string;
  quoteId: string | null;
  vendorId: string;
  vendor: { id, code, name, taxId, email, phone, address };
  createdById: string;
  createdBy: { id, firstName, lastName, email };
  status: 'DRAFT' | 'PENDING_APPROVAL' | 'ACTIVE' | 'IN_PROGRESS' | 'COMPLETED' | 'CANCELLED' | 'ON_HOLD';
  startDate: string;
  endDate: string | null;
  total: string;
  notes: string | null;
  isPaid: boolean;
  settledAt: string | null;

  // QC fields
  qcStatus: ContractQcStatus | null;
  qcReviewedAt: string | null;
  qcReviewedBy: { id, firstName, lastName, email } | null;
  qcNotes: string | null;

  // Goback fields
  isGoback: boolean;
  parentContract: { id, number } | null;
  gobackChildren: { id, number, gobackStatus, status }[];
  gobackStatus: GobackStatus | null;

  // Detail lines
  details: DetailContractWithProduct[];

  createdAt: string;
  updatedAt: string;
}

interface DetailContractWithProduct {
  id: string;
  contractId: string;
  productId: string;
  product: { id, sku, name, type };
  description: string | null;
  quantity: string;
  unitPrice: string;
  subtotal: string;
  status: 'PENDING' | 'IN_PROGRESS' | 'DELIVERED' | 'CANCELLED';
  evidence: object | null;
  extraServices: object | null;
  isPaid: boolean;
  paidAt: string | null;

  // QC fields
  qcStatus: DetailQcStatus | null;
  qcReviewedAt: string | null;
  qcNotes: string | null;
}
```

### Paginated response

```typescript
interface PaginatedResponse<T> {
  data: T[];
  meta: {
    total: number;
    page: number;
    limit: number;
    totalPages: number;
  };
}
```

---

## 4. Tenant-Side Endpoints (QC user — Next.js)

All routes are prefixed `/qc` and require a **tenant JWT** (subscriber or tenant user) with `@RequirePermissions('qc.*')`. The user must have the `QC` role (or `ADMIN`).

---

### 4.1 List reviewable contracts

```
GET /qc/contracts
```

Returns COMPLETED contracts (non-goback) awaiting or under QC review.

**Query params:**

| Param | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `page` | number | no | 1 | Page number |
| `limit` | number | no | 20 | Items per page (max 100) |
| `sortBy` | string | no | `createdAt` | `number`, `startDate`, `total`, `createdAt`, `updatedAt`, `qcReviewedAt` |
| `order` | `asc` \| `desc` | no | `desc` | Sort direction |
| `search` | string | no | — | Search on contract number |
| `vendorId` | string | no | — | Filter by vendor |
| `qcStatus` | enum | no | — | `PENDING`, `APPROVED`, `REJECTED`, `DISPUTED` |
| `dateFrom` | ISO string | no | — | Start date from |
| `dateTo` | ISO string | no | — | Start date to |

**Response:** `200 OK`

```json
{
  "data": [QcContract],
  "meta": { "total": 15, "page": 1, "limit": 20, "totalPages": 1 }
}
```

**Example (Next.js):**

```typescript
const res = await fetch('/qc/contracts?qcStatus=PENDING&page=1&limit=20', {
  headers: { Authorization: `Bearer ${token}` },
});
const { data, meta } = await res.json();
```

---

### 4.2 Get contract for review

```
GET /qc/contracts/:id
```

Returns a single COMPLETED contract with all detail lines, evidence, QC fields, and goback children. Throws `400` if the contract is not COMPLETED.

**Response:** `200 OK` → `QcContract`

**Example (Next.js):**

```typescript
const res = await fetch(`/qc/contracts/${contractId}`, {
  headers: { Authorization: `Bearer ${token}` },
});
const contract = await res.json();
```

---

### 4.3 Start QC review

```
POST /qc/contracts/:id/review
```

Initiates a QC review on a COMPLETED contract. Sets `qcStatus = PENDING` on the contract and every `DELIVERED` detail line. Creates a `TODO` task assigned to the QC user. **Idempotent** — if already `PENDING`, returns the current state.

**Body:** none

**Preconditions:**
- Contract status must be `COMPLETED`
- `qcStatus` must be `null` (not yet reviewed) or `PENDING` (already started)
- Must have at least 1 `DELIVERED` line

**Response:** `200 OK` → `QcContract` with `qcStatus: "PENDING"`

**Errors:**

| Status | Message |
|--------|---------|
| 404 | Contract not found |
| 400 | Only COMPLETED contracts can be reviewed by QC |
| 400 | Contract already approved by QC |
| 400 | Contract already rejected by QC — generate or resolve the goback |
| 400 | Contract is in dispute — resolve the dispute first |
| 400 | Contract has no DELIVERED lines to review |

**Example (Next.js):**

```typescript
const res = await fetch(`/qc/contracts/${contractId}/review`, {
  method: 'POST',
  headers: { Authorization: `Bearer ${token}` },
});
const contract = await res.json();
```

---

### 4.4 Review a detail line

```
PATCH /qc/contracts/:id/details/:detailId/review
```

Marks a single detail line as `APPROVED` or `REJECTED` with optional notes.

**Body:**

```json
{
  "status": "APPROVED",
  "qcNotes": "Work meets quality standards"
}
```

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `status` | `'APPROVED'` \| `'REJECTED'` | yes | QC decision |
| `qcNotes` | string | no | Reason/remark (max 4000 chars) |

**Preconditions:**
- Contract `qcStatus` must be `PENDING`
- Line `qcStatus` must be `PENDING` (not already reviewed)
- Line `status` must be `DELIVERED`

**Response:** `200 OK` → `QcContract` (full contract with updated line)

**Example (Next.js):**

```typescript
const res = await fetch(`/qc/contracts/${contractId}/details/${detailId}/review`, {
  method: 'PATCH',
  headers: {
    Authorization: `Bearer ${token}`,
    'Content-Type': 'application/json',
  },
  body: JSON.stringify({ status: 'REJECTED', qcNotes: 'Photos show incomplete sealing' }),
});
const contract = await res.json();
```

---

### 4.5 Finish QC review

```
POST /qc/contracts/:id/review/finish
```

Completes the QC review. All `DELIVERED` lines must have been reviewed (no `PENDING` lines remaining).

- If all lines `APPROVED` → `qcStatus = APPROVED`
- If any line `REJECTED` → `qcStatus = REJECTED`

Marks the QC review task as `DONE`. Emits `QC_REVIEW_COMPLETED` WebSocket event.

**Body:** none

**Response:** `200 OK` → `QcContract` with final `qcStatus`

**Errors:**

| Status | Message |
|--------|---------|
| 400 | QC review is not in progress on this contract |
| 400 | Cannot finish review: N line(s) still pending QC review |

**Example (Next.js):**

```typescript
const res = await fetch(`/qc/contracts/${contractId}/review/finish`, {
  method: 'POST',
  headers: { Authorization: `Bearer ${token}` },
});
const contract = await res.json();
// contract.qcStatus === 'APPROVED' or 'REJECTED'
```

---

### 4.6 Generate goback

```
POST /qc/contracts/:id/goback
```

Creates a new goback contract (`DB-XXXXXXX`) from a `REJECTED` contract. Copies only the `REJECTED` detail lines. The goback is created with `status = PENDING_APPROVAL` and `gobackStatus = PENDING_APPROVAL` for the same vendor. Marks the QC review task as `DONE`. Emits `GOBACK_CREATED` WebSocket + push notification to the vendor.

**Body:** none

**Preconditions:**
- Contract `qcStatus` must be `REJECTED`
- No active goback already exists (`PENDING_APPROVAL` or `ACCEPTED`)
- Must have at least 1 `REJECTED` line

**Response:** `200 OK` → `QcContract` (the new goback contract)

**Example (Next.js):**

```typescript
const res = await fetch(`/qc/contracts/${contractId}/goback`, {
  method: 'POST',
  headers: { Authorization: `Bearer ${token}` },
});
const goback = await res.json();
// goback.number === 'DB-0000001'
// goback.isGoback === true
// goback.gobackStatus === 'PENDING_APPROVAL'
// goback.parentContract.id === contractId
```

---

### 4.7 List gobacks

```
GET /qc/gobacks
```

Lists all goback contracts (`isGoback = true`) with filters.

**Query params:**

| Param | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `page` | number | no | 1 | Page number |
| `limit` | number | no | 20 | Items per page (max 100) |
| `sortBy` | string | no | `createdAt` | Same whitelist as contracts |
| `order` | `asc` \| `desc` | no | `desc` | Sort direction |
| `search` | string | no | — | Search on goback number |
| `gobackStatus` | enum | no | — | `PENDING_APPROVAL`, `ACCEPTED`, `REJECTED` |
| `vendorId` | string | no | — | Filter by vendor |
| `parentContractId` | string | no | — | Filter by parent contract |

**Response:** `200 OK` → `PaginatedResponse<QcContract>`

**Example (Next.js):**

```typescript
const res = await fetch('/qc/gobacks?gobackStatus=PENDING_APPROVAL', {
  headers: { Authorization: `Bearer ${token}` },
});
const { data, meta } = await res.json();
```

---

### 4.8 Resolve dispute

```
POST /qc/gobacks/:id/resolve-dispute
```

Resolves a dispute when the vendor has rejected a goback (`gobackStatus = REJECTED`, parent `qcStatus = DISPUTED`). The QC/admin decides how to proceed.

**Body:**

```json
{
  "resolution": "APPROVE_ORIGINAL",
  "qcNotes": "After review, the original work is acceptable"
}
```

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `resolution` | `'APPROVE_ORIGINAL'` \| `'CANCEL_ORIGINAL'` | yes | `APPROVE_ORIGINAL` = override QC, accept original work. `CANCEL_ORIGINAL` = cancel the goback, keep original as REJECTED |
| `qcNotes` | string | no | Resolution notes (max 4000 chars) |

**Response:** `200 OK` → `QcContract` (the parent contract, updated)

**Example (Next.js):**

```typescript
const res = await fetch(`/qc/gobacks/${gobackId}/resolve-dispute`, {
  method: 'POST',
  headers: {
    Authorization: `Bearer ${token}`,
    'Content-Type': 'application/json',
  },
  body: JSON.stringify({ resolution: 'APPROVE_ORIGINAL', qcNotes: 'Vendor disputed correctly' }),
});
const parentContract = await res.json();
```

---

## 5. Vendor-Side Endpoints (Flutter)

All routes are prefixed `/vendor` and require a **vendor JWT** (vendor-auth flow). They use `@Public()` + `VendorJwtAuthGuard` — not the tenant guards. The vendor JWT carries `{ sub, accountType: 'vendor', email }` with no `subscriberId`.

---

### 5.1 List gobacks

```
GET /vendor/tenants/:subscriberId/gobacks
```

Lists goback contracts assigned to the authenticated vendor in one connected company.

**Query params:**

| Param | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `page` | number | no | 1 | |
| `limit` | number | no | 20 | |
| `sortBy` | string | no | `createdAt` | |
| `order` | `asc` \| `desc` | no | `desc` | |
| `search` | string | no | — | Search on goback number |
| `gobackStatus` | enum | no | — | `PENDING_APPROVAL`, `ACCEPTED`, `REJECTED` |

**Response:** `200 OK` → `PaginatedResponse<Contract>`

**Example (Flutter):**

```dart
final res = await dio.get(
  '/vendor/tenants/$subscriberId/gobacks',
  queryParameters: {'gobackStatus': 'PENDING_APPROVAL'},
  options: Options(headers: {'Authorization': 'Bearer $vendorToken'}),
);
final {data, meta} = res.data;
```

---

### 5.2 Accept goback

```
POST /vendor/tenants/:subscriberId/gobacks/:gobackId/accept
```

Vendor accepts the goback. Sets `gobackStatus = ACCEPTED` and moves the goback contract to `ACTIVE` so the vendor can start re-working. Emits `GOBACK_ACCEPTED` WebSocket + push to the subscriber.

**Body:** none

**Response:** `200 OK` → updated goback contract (now `ACTIVE`)

**Example (Flutter):**

```dart
final res = await dio.post(
  '/vendor/tenants/$subscriberId/gobacks/$gobackId/accept',
  options: Options(headers: {'Authorization': 'Bearer $vendorToken'}),
);
```

---

### 5.3 Reject goback

```
POST /vendor/tenants/:subscriberId/gobacks/:gobackId/reject
```

Vendor rejects the goback. Sets `gobackStatus = REJECTED` and the parent contract's `qcStatus = DISPUTED`. Emits `GOBACK_REJECTED` WebSocket + push to the subscriber. The subscriber/QC must then resolve the dispute via `POST /qc/gobacks/:id/resolve-dispute`.

**Body:** none

**Response:** `200 OK` → updated goback contract

**Example (Flutter):**

```dart
final res = await dio.post(
  '/vendor/tenants/$subscriberId/gobacks/$gobackId/reject',
  options: Options(headers: {'Authorization': 'Bearer $vendorToken'}),
);
```

---

## 6. WebSocket Events

Connect to the `/notifications` namespace:

```javascript
// Next.js / browser
const socket = io('/notifications', { auth: { token } });

// Flutter (socket_io_client)
final socket = io(
  '$baseUrl/notifications',
  OptionBuilder().setAuth({'token': token}).enableForceNew(),
);
```

### Events for the vendor (Flutter)

| Event name | Room | Trigger | Payload |
|------------|------|---------|---------|
| `goback` | `vendor:<vendorAccountId>` | QC generates a goback | `{ action: 'CREATED', gobackContractId, gobackContractNumber, parentContractId, parentContractNumber, subscriberId, rejectedLineCount, title, body }` |

### Events for the subscriber (Next.js)

| Event name | Room | Trigger | Payload |
|------------|------|---------|---------|
| `qc` | `subscriber:<subscriberId>` | QC review completed | `{ action: 'REVIEW_COMPLETED', contractId, contractNumber, qcStatus, approvedCount, rejectedCount, title, body }` |
| `qc` | `subscriber:<subscriberId>` | Vendor accepted goback | `{ action: 'ACCEPTED', gobackContractId, gobackContractNumber, parentContractId, parentContractNumber, vendorName, title, body }` |
| `qc` | `subscriber:<subscriberId>` | Vendor rejected goback (dispute) | `{ action: 'REJECTED', gobackContractId, gobackContractNumber, parentContractId, parentContractNumber, vendorName, title, body }` |

### OneSignal Push Notifications

| Recipient | Event | Title | Body |
|-----------|-------|-------|------|
| Vendor (`vendor:<id>`) | Goback created | "Goback generado" | "Se generó el goback DB-0000001 para el contrato C-ABC123 (2 servicio(s) a rehacer)" |
| Subscriber (`subscriber:<id>`) | QC completed (approved) | "QC aprobado" | "El contrato C-ABC123 pasó el control de calidad (3 servicio(s) aprobado(s))" |
| Subscriber (`subscriber:<id>`) | QC completed (rejected) | "QC rechazado" | "El contrato C-ABC123 fue rechazado por QC (1 servicio(s) a rehacer)" |
| Subscriber (`subscriber:<id>`) | Goback accepted | "Goback aceptado" | "Vendor Nombre aceptó el goback DB-0000001 del contrato C-ABC123" |
| Subscriber (`subscriber:<id>`) | Goback rejected | "Goback rechazado — disputa" | "Vendor Nombre rechazó el goback DB-0000001 del contrato C-ABC123. Requiere resolución." |

---

## 7. Permissions & Menu Catalog

### Permission codes

| Code | Description | Granted to |
|------|-------------|------------|
| `qc.read` | View reviewable contracts and gobacks | QC role, ADMIN |
| `qc.update` | Start/finish reviews, review lines, resolve disputes | QC role, ADMIN |
| `qc.create` | Generate gobacks | QC role, ADMIN |

### Menu catalog

A new menu "Quality" (id 7) with submenu "QC Reviews" (id 21) has been added to the master navigation catalog:

```json
{
  "id": 7,
  "name": "Quality",
  "icon": "check-shield",
  "order": 7,
  "subMenus": [
    {
      "id": 21,
      "name": "QC Reviews",
      "route": "/quality/reviews",
      "resource": "qc",
      "icon": "clipboard-check",
      "order": 1
    }
  ]
}
```

### System roles

The `QC` role is now seeded as a system role on new tenant provisioning. To create it on existing tenants:

```bash
# POST /roles  (tenant JWT with roles.create permission)
{
  "name": "QC",
  "description": "Quality control system role",
  "isSystem": true
}
```

Then grant submenu access via `PUT /roles/:id/submenus`:

```json
{
  "items": [
    { "subMenuId": 21, "canView": true, "canCreate": true, "canEdit": true, "canDelete": false }
  ]
}
```

Run `pnpm grant:admin-submenus` to backfill ADMIN with the new submenu.

---

## 8. End-to-End Flow

### Next.js (QC user) — complete review

```typescript
// 1. List contracts awaiting review
const { data: contracts } = await fetch('/qc/contracts?qcStatus=PENDING', {
  headers: auth,
}).then(r => r.json());

// 2. Get contract details
const contract = await fetch(`/qc/contracts/${id}`, { headers: auth }).then(r => r.json());

// 3. Start review (if qcStatus is null)
if (!contract.qcStatus) {
  await fetch(`/qc/contracts/${id}/review`, { method: 'POST', headers: auth });
}

// 4. Review each DELIVERED line
for (const line of contract.details.filter(d => d.status === 'DELIVERED')) {
  await fetch(`/qc/contracts/${id}/details/${line.id}/review`, {
    method: 'PATCH',
    headers: { ...auth, 'Content-Type': 'application/json' },
    body: JSON.stringify({
      status: 'APPROVED',        // or 'REJECTED'
      qcNotes: 'Looks good',     // optional
    }),
  });
}

// 5. Finish review
const result = await fetch(`/qc/contracts/${id}/review/finish`, {
  method: 'POST', headers: auth,
}).then(r => r.json());

// 6. If REJECTED, generate goback
if (result.qcStatus === 'REJECTED') {
  const goback = await fetch(`/qc/contracts/${id}/goback`, {
    method: 'POST', headers: auth,
  }).then(r => r.json());
  // goback.number === 'DB-0000001'
  // Vendor will be notified via WS + push
}
```

### Flutter (Vendor) — handle goback

```dart
// 1. Listen for goback WebSocket events
socket.on('goback', (data) {
  if (data['action'] == 'CREATED') {
    // Show notification, navigate to goback detail
    final gobackNumber = data['gobackContractNumber'];
    final rejectedCount = data['rejectedLineCount'];
  }
});

// 2. List pending gobacks
final res = await dio.get(
  '/vendor/tenants/$subscriberId/gobacks',
  queryParameters: {'gobackStatus': 'PENDING_APPROVAL'},
  options: Options(headers: {'Authorization': 'Bearer $vendorToken'}),
);

// 3. Accept or reject
await dio.post(
  '/vendor/tenants/$subscriberId/gobacks/$gobackId/accept',
  options: Options(headers: {'Authorization': 'Bearer $vendorToken'}),
);
// OR
await dio.post(
  '/vendor/tenants/$subscriberId/gobacks/$gobackId/reject',
  options: Options(headers: {'Authorization': 'Bearer $vendorToken'}),
);
```

### Next.js (QC/admin) — resolve dispute

```typescript
// Vendor rejected the goback → parent.qcStatus = DISPUTED
// List disputed gobacks
const { data: disputedGobacks } = await fetch(
  '/qc/gobacks?gobackStatus=REJECTED',
  { headers: auth },
).then(r => r.json());

// Resolve: accept original work or cancel
await fetch(`/qc/gobacks/${gobackId}/resolve-dispute`, {
  method: 'POST',
  headers: { ...auth, 'Content-Type': 'application/json' },
  body: JSON.stringify({
    resolution: 'APPROVE_ORIGINAL',  // override QC
    qcNotes: 'After review, original work is acceptable',
  }),
}).then(r => r.json());
```

---

## 9. Payroll Impact

A contract is **blocked for payroll settlement** when:

- `qcStatus` is `PENDING` (QC still reviewing)
- `qcStatus` is `REJECTED` (goback not resolved)
- `qcStatus` is `DISPUTED` (vendor rejected goback)
- The contract has an **active goback** child (`gobackStatus = PENDING_APPROVAL` or `ACCEPTED` and not `COMPLETED/CANCELLED`)

A contract is **eligible** when:

- `qcStatus` is `null` (QC not required / not yet started, no goback) **or** `APPROVED`
- AND no active goback exists

The `PendingLine` response from `GET /payroll/pending` now includes a `qcBlocked` boolean per line:

```json
{
  "detailId": "...",
  "eligible": false,
  "qcBlocked": true,
  ...
}
```

> **Note:** The payroll module is fully implemented but not yet registered in `app.module.ts`. It will be wired separately.

---

## Error Responses

All errors follow the NestJS standard format:

```json
{
  "statusCode": 400,
  "message": "Contract already approved by QC",
  "error": "Bad Request"
}
```

| Status | Common causes |
|--------|---------------|
| 400 | Invalid state transition, preconditions not met |
| 401 | Missing or invalid JWT |
| 403 | User lacks `qc.*` permission |
| 404 | Contract or detail line not found |