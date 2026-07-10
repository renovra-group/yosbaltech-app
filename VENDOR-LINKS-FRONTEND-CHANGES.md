# Cambios en Vínculos Vendor ↔ Empresa (para el frontend Next)

Documento para el equipo del **panel de la empresa (subscriber) en Next.js**, que
es donde se **aprueba/rechaza** a los vendedores.

Resumen: el modelo de vínculos cambió de nombres/estados y se agregó un endpoint
para que el vendor solicite acceso **desde el directorio** (por `subscriberId`).
El flujo de aprobación del lado empresa **no cambió de rutas**, pero **sí cambiaron
los valores de estado y de `requestedBy`** que el frontend debe leer/mostrar.

> Base URL: la misma del backend (dev tunnel actual
> `https://g6bpv25r-3005.use.devtunnels.ms`). Todas las rutas de empresa
> requieren el **JWT del subscriber** en `Authorization: Bearer <token>` y los
> permisos indicados en cada endpoint.

---

## 1. Cambios que rompen (breaking) — leer primero

### 1.1 Enum `VendorLinkStatus`

**Antes:** `PENDING, APPROVED, ACTIVE, REJECTED, CANCELLED`
**Ahora:** `PENDING, ACTIVE, SUSPENDED, REVOKED, REJECTED`

Migración de datos ya aplicada en el backend:

| Valor viejo | Valor nuevo |
| ----------- | ----------- |
| `APPROVED`  | `ACTIVE`    |
| `CANCELLED` | `REVOKED`   |

> Acción frontend: si tenías `APPROVED`/`CANCELLED` en tipos, mapeos, filtros o
> badges, reemplázalos. Agrega manejo de `SUSPENDED` y `REVOKED`.

### 1.2 Enum `VendorLinkRequestedBy`

**Antes:** `VENDOR, SUBSCRIBER`
**Ahora:** `VENDOR, PROVIDER`  (`PROVIDER` == la empresa/subscriber)

- `requestedBy = VENDOR` → lo inició el vendedor (la empresa **aprueba**).
- `requestedBy = PROVIDER` → lo inició la empresa/invitación (el vendedor **acepta**).

> Acción frontend: reemplazar `SUBSCRIBER` por `PROVIDER` donde se compare
> `requestedBy`.

### 1.3 Filtro de estado al listar

El query param `?status=` ahora solo acepta:
`PENDING | ACTIVE | SUSPENDED | REVOKED | REJECTED`
(`APPROVED` y `CANCELLED` ya **no** son válidos y devuelven `400`).

---

## 2. Endpoints del lado empresa (subscriber)

Todas bajo `/subscribers/me/vendor-links`. Auth: JWT subscriber + permiso.

| Método y ruta | Permiso | Acción |
| ------------- | ------- | ------ |
| `GET  /subscribers/me/vendor-links` | `vendors.read` | Listar vínculos (paginado) |
| `POST /subscribers/me/vendor-links/invite` | `vendors.create` | Invitar a un vendor |
| `POST /subscribers/me/vendor-links/:id/approve` | `vendors.update` | **Aprobar** solicitud `PENDING` de un vendor |
| `POST /subscribers/me/vendor-links/:id/reject` | `vendors.update` | **Rechazar** solicitud `PENDING` |
| `POST /subscribers/me/vendor-links/:id/suspend` | `vendors.update` | Suspender un vínculo `ACTIVE` |
| `POST /subscribers/me/vendor-links/:id/reactivate` | `vendors.update` | Reactivar un vínculo `SUSPENDED` |
| `DELETE /subscribers/me/vendor-links/:id` | `vendors.delete` | Desvincular (pasa a `REVOKED`) |

Y el código de conexión (join code) de la empresa:

| Método y ruta | Permiso | Acción |
| ------------- | ------- | ------ |
| `GET  /subscribers/me/join-code` | `vendors.read` | Obtener (o generar) el código de la empresa |
| `POST /subscribers/me/join-code/rotate` | `vendors.update` | Rotar el código |

### 2.1 Listar vínculos

`GET /subscribers/me/vendor-links?status=PENDING&page=1&limit=20`

- `status` (opcional): `PENDING | ACTIVE | SUSPENDED | REVOKED | REJECTED`
- `page` (default 1), `limit` (default 20, máx 100)

**Respuesta 200 (paginada):**

```jsonc
{
  "data": [
    {
      "id": "clxlink001",
      "vendorAccountId": "clxva001",
      "subscriberId": "clxsub001",
      "status": "PENDING",
      "requestedBy": "VENDOR",
      "message": "Hola, ofrezco servicios de pintura",
      "createdAt": "2026-07-07T20:00:00.000Z",
      "activatedAt": null,
      "rejectedAt": null,
      "suspendedAt": null,
      "revokedAt": null,
      "reviewNote": null,
      "subscriber": { "id": "clxsub001", "companyName": "Tepote SAS", "email": "admin@tepote.com" },
      "vendorAccount": {
        "id": "clxva001",
        "businessName": null,
        "email": "vendor@correo.com",
        "contactFirstName": "Ana",
        "contactLastName": "Gómez"
      }
    }
  ],
  "meta": { "total": 1, "page": 1, "limit": 20, "totalPages": 1 }
}
```

> Para la bandeja de aprobación, filtra `status = PENDING` **y**
> `requestedBy = VENDOR` (esas son solicitudes hechas por el vendedor que la
> empresa debe aprobar/rechazar).

### 2.2 Aprobar

`POST /subscribers/me/vendor-links/:id/approve` — sin body.

- Solo aplica a links `PENDING` con `requestedBy = VENDOR`.
- Valida el límite de vendors del plan (`maxVendors`) → `403 { "message": "PLAN_LIMIT_REACHED", "detail": "..." }` si se excede.
- Al aprobar: el vínculo pasa a `ACTIVE`, se sincroniza el vendor al tenant y se
  notifica por email al vendedor.
- **Respuesta 200:** el link actualizado (mismo shape que arriba, `status: "ACTIVE"`, `activatedAt` con fecha).

### 2.3 Rechazar

`POST /subscribers/me/vendor-links/:id/reject`

**Body (opcional):**

```json
{ "reviewNote": "Motivo visible para el vendedor" }
```

- Solo aplica a `PENDING`. Pasa a `REJECTED` (`rejectedAt` con fecha, guarda `reviewNote`).
- **Respuesta 200:** el link actualizado.

### 2.4 Suspender / Reactivar / Desvincular

- `POST .../:id/suspend` (body opcional `{ reviewNote }`): `ACTIVE → SUSPENDED`.
- `POST .../:id/reactivate` (sin body): `SUSPENDED → ACTIVE` (revalida el gate del plan).
- `DELETE .../:id`: cualquier estado activo → `REVOKED` (desvincula y desactiva el mirror en el tenant).

### 2.5 Invitar a un vendor

`POST /subscribers/me/vendor-links/invite` (permiso `vendors.create`).
Crea el link `PENDING` con `requestedBy = PROVIDER`; el vendedor lo **acepta**
desde su app. Ver el DTO `InviteVendorDto` del backend para los campos.

---

## 3. Errores comunes (para manejar en UI)

| Status | Caso |
| ------ | ---- |
| `400` | Acción inválida para el estado del link (p. ej. aprobar uno que no está `PENDING`), o `status` de filtro inválido. |
| `401` | JWT del subscriber ausente/expirado. |
| `403` | Falta permiso (`vendors.*`) **o** `PLAN_LIMIT_REACHED` al aprobar. |
| `404` | El link no existe o no pertenece a esta empresa. |

El backend suele devolver `{ "message": "...", "error": "...", "statusCode": n }`
(o `message` como arreglo en validaciones). Mostrar `message`.

---

## 4. Contexto: qué cambió del lado del vendor (app móvil)

Solo informativo — no requiere trabajo en el panel de empresa, pero explica el
origen de las solicitudes que verás como `PENDING / requestedBy = VENDOR`:

- Se agregó `POST /vendor/connections/request-by-subscriber` con
  `{ subscriberId, message? }`: el vendedor solicita acceso **eligiendo la empresa
  del directorio** (sin necesitar el join code). Esto crea el link
  `PENDING / requestedBy = VENDOR` que aparece en la bandeja de la empresa.
- Rutas del lado vendor renombradas de `/vendor/links*` a `/vendor/connections*`
  (list/accept/cancel) + el nuevo `request-by-subscriber`.
- Sigue existiendo `POST /vendor/connections/request` con `{ joinCode, message? }`
  (solicitar con el código que comparte la empresa).

---

## 5. Checklist para el frontend Next

- [ ] Actualizar tipos/enum: `VendorLinkStatus` → `PENDING, ACTIVE, SUSPENDED, REVOKED, REJECTED`.
- [ ] Actualizar `requestedBy`: `SUBSCRIBER` → `PROVIDER`.
- [ ] Reemplazar cualquier uso de `APPROVED` (→ `ACTIVE`) y `CANCELLED` (→ `REVOKED`).
- [ ] Bandeja de aprobación = `status=PENDING` + `requestedBy=VENDOR`.
- [ ] Botones: Aprobar / Rechazar (con `reviewNote`) / Suspender / Reactivar / Desvincular.
- [ ] Manejar `403 PLAN_LIMIT_REACHED` al aprobar (mensaje claro de límite de plan).
- [ ] Badges/estados nuevos: `SUSPENDED`, `REVOKED`.
- [ ] Leer respuestas paginadas con `{ data, meta }`.
