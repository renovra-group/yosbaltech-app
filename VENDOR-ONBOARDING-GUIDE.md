# Vendor Onboarding — Registro y Vinculación con un Subscriber

Guía de los dos caminos por los que un **vendor** llega a tener acceso a la
plataforma y queda vinculado a un **subscriber** (la empresa/tenant que lo
contrata):

- **Flujo A — Auto-registro:** el vendor se da de alta por sí mismo y luego
  solicita vincularse a un subscriber.
- **Flujo B — Invitación:** el subscriber crea/invita al vendor; el vendor
  completa su alta y acepta la invitación.

> Todas las rutas de este documento son `@Public()` para el guard de
> subscriber. Las rutas del vendor (`/vendor/*`) se protegen con el JWT de
> vendor (`Authorization: Bearer <accessToken>`). Las rutas
> `/subscribers/me/vendor-links/*` requieren el JWT del subscriber con
> permisos `vendors.*`.

---

## 1. Conceptos clave (leer primero)

Existen **dos entidades de "vendor" totalmente distintas**:

| Entidad                  | Base de datos | Qué es                                                       | ¿Hace login? |
| ------------------------ | ------------- | ----------------------------------------------------------- | ------------ |
| **`VendorAccount`**      | master        | La **identidad de login** del vendor (email + contraseña).  | ✅ Sí        |
| **`Vendor`** (tenant)    | tenant        | Un **registro de negocio** dentro de la empresa suscrita.   | ❌ No        |

- El vendor inicia sesión **siempre** contra la `VendorAccount` (master) vía
  `POST /vendor-auth/*`. El `Vendor` del tenant es solo un registro operativo.
- El puente es **master → tenant**: cuando un `VendorSubscriberLink` se activa,
  `VendorTenantSyncService` **replica** la `VendorAccount` hacia abajo creando/
  actualizando el `Vendor` del tenant (con `masterVendorAccountId`).
- **No existe puente tenant → master:** crear un `Vendor` con `POST /vendors`
  **no** genera identidad de login. Para que un vendor entre a la app debe pasar
  por uno de los dos flujos de abajo.

### Estados de la `VendorAccount`

```
PENDING_VERIFICATION → (verifica email) → TRIAL → ACTIVE / PAST_DUE
```

El login solo se permite si `status ∈ {TRIAL, ACTIVE, PAST_DUE}` **y**
`emailVerified = true` **y** tiene `passwordHash`.

### Modelo de cobro (importante)

El vendor paga **un único fee mensual plano** (su suscripción de `VendorPlan`,
con trial) por acceso a la plataforma. **Vincularse a empresas NO tiene costo
por empresa**: un vendor puede trabajar con varias empresas de Yosbal sin
cobros adicionales. El `VendorSubscriberLink` es solo una **relación de
acceso/aprobación**, no genera suscripciones en Stripe.

### Estados del `VendorSubscriberLink`

```
PENDING → ACTIVE                   (aprobado/aceptado — relación de acceso)
PENDING → REJECTED                 (rechazado por el subscriber)
ACTIVE  → CANCELLED                (desvinculado)
```

`requestedBy` indica quién originó el link: `VENDOR` (Flujo A) o `SUBSCRIBER`
(Flujo B). Esto determina quién puede aprobarlo/aceptarlo.

---

## 2. Flujo A — Auto-registro del vendor

El vendor se registra solo, verifica su email (que le da contraseña + trial) y
luego pide vincularse a un subscriber, que debe aprobar.

### 2.1 `POST /vendor-auth/register`

Crea la `VendorAccount` en `PENDING_VERIFICATION` y **envía un email con un OTP
de 6 dígitos**.

El registro manual (email + contraseña) pide **solo los datos personales
básicos**: email, contraseña, nombre, apellidos y teléfono. **No** pide el
nombre del negocio ni el `taxId` — el vendor es una persona/oficio.

**Body:**

```json
{
    "email": "contacto@pinturasdelsur.com",
    "password": "SecretoSeguro123",
    "contactFirstName": "Ana",
    "contactLastName": "Gómez",
    "phone": "+1 555 0101"
}
```

| Campo              | Tipo   | Notas                             |
| ------------------ | ------ | --------------------------------- |
| `email`            | string | requerido, único en la plataforma |
| `password`         | string | requerido, mín. 8 caracteres      |
| `contactFirstName` | string | requerido                         |
| `contactLastName`  | string | requerido                         |
| `phone`            | string | requerido                         |

**Response 201:**

```json
{
    "vendorAccountId": "clxva001",
    "email": "contacto@pinturasdelsur.com",
    "expiresAt": "2026-06-17T20:10:00.000Z"
}
```

> Guarda el `vendorAccountId` — lo necesitas para verificar el OTP y para
> reenviarlo. Rate limit: **5 registros/hora** por IP. Un email no verificado
> puede re-registrarse (se elimina el registro previo).

### 2.2 `POST /vendor-auth/verify-email`

Verifica el OTP, marca el email como verificado, crea la **suscripción trial en
Stripe**, pasa la cuenta a `TRIAL`, envía email de bienvenida y **devuelve los
tokens (auto-login)**.

**Body:**

```json
{ "vendorAccountId": "clxva001", "code": "123456" }
```

**Response 200:**

```json
{
    "accessToken": "<JWT>",
    "refreshToken": "<opaque-48-bytes-hex>",
    "vendor": {
        "id": "clxva001",
        "email": "contacto@pinturasdelsur.com",
        "businessName": null,
        "status": "TRIAL",
        "trialEndsAt": "2026-07-01T00:00:00.000Z"
    }
}
```

> `businessName` viene `null` en el registro manual (no se pide). A partir de
> aquí el vendor ya puede usar `accessToken` en
> `Authorization: Bearer`. Rate limit: **10 intentos / 15 min**.

### 2.3 `POST /vendor-auth/resend-otp`

```json
{ "vendorAccountId": "clxva001" }
```

Reenvía el OTP (cooldown de 60 s, máx. 10/día). Response: `{ vendorAccountId, expiresAt }`.

### 2.4 `POST /vendor-auth/login`

```json
{ "email": "contacto@pinturasdelsur.com", "password": "SecretoSeguro123" }
```

Devuelve la misma forma `{ accessToken, refreshToken, vendor }` de §2.2.
Requiere email verificado y `status` activo.

### 2.5 Vincularse a un subscriber (vendor-side)

Ya autenticado como vendor (`Bearer <accessToken>`). El caso de uso típico es:
**tras el login, mostrar el directorio de empresas** y dejar que el vendor
solicite acceso a las que aún no lo tienen vinculado.

1. **Descubrir empresas:** `GET /vendor/directory/subscribers?search=acme`
   (solo subscribers con `isVendorDiscoverable = true`, verificados y activos).
   Cada empresa viene anotada con el estado del vínculo **de este vendor**:

   ```json
   {
       "data": [
           { "id": "clxsub001", "companyName": "Acme", "linkId": null, "linkStatus": null, "canRequest": true },
           { "id": "clxsub002", "companyName": "Globex", "linkId": "clxlink9", "linkStatus": "PENDING", "canRequest": false },
           { "id": "clxsub003", "companyName": "Initech", "linkId": "clxlink7", "linkStatus": "ACTIVE", "canRequest": false }
       ]
   }
   ```

   | Campo        | Notas                                                                 |
   | ------------ | --------------------------------------------------------------------- |
   | `linkStatus` | `null` (sin vínculo) · `PENDING` · `ACTIVE` · `REJECTED` · `CANCELLED` |
   | `canRequest` | `true` cuando el vendor puede **solicitar acceso** (sin vínculo o rechazado/cancelado) |

   El front muestra "Solicitar acceso" cuando `canRequest = true`, o "Pendiente"/
   "Vinculado" según `linkStatus`.
2. **Solicitar vínculo:** `POST /vendor/links`

   ```json
   { "subscriberId": "clxsub001", "message": "Hola, ofrezco servicios de pintura" }
   ```

   Crea el link en `PENDING` con `requestedBy = VENDOR` y **notifica por email a la
   empresa** que tiene una solicitud por revisar.
3. El **subscriber aprueba** el link con `POST /subscribers/me/vendor-links/:id/approve`
   (ver §3.4). Al activarse, el `Vendor` aparece en el tenant **y se notifica por
   email al vendor** que su solicitud fue aceptada.

### 2.6 Registro / login con Google o Apple (Firebase)

Alternativa al alta con email + contraseña. Es un **flujo de dos pasos** (igual
que el de subscribers): primero se canjea el ID token de Firebase; si el vendor
es nuevo, se completa el alta (todos los campos del Paso 2 son **opcionales**).
Requiere `FIREBASE_ENABLED=true` en el backend (si no, responde `503`).

El cliente obtiene el `idToken` con el Firebase JS SDK (`signInWithPopup` con
Google/Apple) y lo envía al backend.

#### Paso 1 — `POST /vendor-auth/firebase/token`

```json
{ "idToken": "<firebase-id-token>" }
```

La respuesta es una **unión discriminada por `kind`**:

| `kind`              | Significado                          | Qué hace el front                                  |
| ------------------- | ------------------------------------ | -------------------------------------------------- |
| `login`             | Vendor ya existía (Firebase)         | Usa `accessToken`/`refreshToken` y entra           |
| `needs_completion`  | Vendor nuevo                         | Llama al Paso 2 con `signupToken` (datos opcionales) |
| `conflict`          | El email ya existe como cuenta LOCAL | Pide al vendor iniciar sesión con email + contraseña |

```jsonc
// kind = login
{ "kind": "login", "accessToken": "<JWT>", "refreshToken": "<hex>",
  "vendor": { "id": "clxva001", "email": "...", "businessName": "...", "status": "TRIAL", "trialEndsAt": "..." } }

// kind = needs_completion
{ "kind": "needs_completion", "signupToken": "<JWT-10min>", "email": "...",
  "firstName": "Ana", "lastName": "Gómez", "pictureUrl": "https://...",
  "firebaseProvider": "google.com", "expiresAt": "2026-06-17T20:10:00.000Z" }

// kind = conflict
{ "kind": "conflict", "error": "email_exists_local" }
```

> Solo se aceptan los proveedores de `FIREBASE_ALLOWED_PROVIDERS`
> (`google.com,apple.com` por defecto) y emails verificados.

#### Paso 2 — `POST /vendor-auth/firebase/complete`

Solo cuando el Paso 1 devolvió `needs_completion`.

```json
{ "signupToken": "<JWT-del-paso-1>", "businessName": "Pinturas del Sur", "phone": "+1 555 0101", "taxId": "RFC-PDS010101AAA" }
```

| Campo          | Tipo   | Notas                                            |
| -------------- | ------ | ------------------------------------------------ |
| `signupToken`  | string | requerido — token del Paso 1 (expira en 10 min)  |
| `businessName` | string | opcional — nombre del negocio                     |
| `phone`        | string | opcional                                         |
| `taxId`        | string | opcional                                         |

Crea la `VendorAccount` con `authProvider = FIREBASE` (sin contraseña), elige el
primer plan de vendor activo, crea la suscripción **trial** en Stripe, y
**devuelve los tokens** (mismo shape `{ accessToken, refreshToken, vendor }` de
§2.2). A partir de aquí el vendor se vincula a subscribers igual que en §2.5.

> Los vendors creados con Firebase **no** pueden usar `POST /vendor-auth/login`
> (ese endpoint es solo para cuentas `LOCAL`); vuelven a entrar repitiendo el
> Paso 1, que devolverá `kind: 'login'`.

### 2.7 Perfil del vendor — datos, avatar y adjuntos (vendor-side)

El registro solo pide los **datos básicos** (email, contraseña, nombre,
apellidos, teléfono). El resto de la información del perfil — **nombre del
negocio**, **Tax ID**, **avatar** y **archivos adjuntos** — se completa y edita
**después** desde el perfil, ya autenticado como vendor
(`Authorization: Bearer <accessToken>`). Todas las rutas viven bajo `/vendor/me`
y se protegen con el JWT de vendor.

#### `GET /vendor/me`

Devuelve el perfil completo:

```json
{
    "id": "clxva001",
    "email": "contacto@pinturasdelsur.com",
    "businessName": null,
    "contactFirstName": "Ana",
    "contactLastName": "Gómez",
    "phone": "+1 555 0101",
    "taxId": null,
    "avatarUrl": null,
    "attachments": [],
    "status": "TRIAL",
    "trialEndsAt": "2026-07-01T00:00:00.000Z",
    "createdAt": "2026-06-29T20:00:00.000Z"
}
```

#### `PATCH /vendor/me`

Actualiza cualquier subconjunto de campos. Todos son **opcionales**.

```json
{
    "contactFirstName": "Ana",
    "contactLastName": "Gómez",
    "phone": "+1 555 0101",
    "businessName": "Pinturas del Sur",
    "taxId": "RFC-PDS010101AAA",
    "avatarUrl": "https://cdn.yosbal.com/yosbal/vendors/clxva001/avatars/2026-06-29/abc-foto.jpg"
}
```

| Campo              | Tipo   | Notas                                              |
| ------------------ | ------ | -------------------------------------------------- |
| `contactFirstName` | string | opcional                                           |
| `contactLastName`  | string | opcional                                           |
| `phone`            | string | opcional                                           |
| `businessName`     | string | opcional — nombre del negocio                       |
| `taxId`            | string | opcional — único en la plataforma (`409` si choca)  |
| `avatarUrl`        | string | opcional — URL pública (subida vía presign, abajo)  |

Devuelve el perfil actualizado (mismo shape que `GET /vendor/me`).

#### Subir avatar / adjuntos (presign S3)

Los archivos no se suben al backend: se pide una **URL presignada**, el cliente
hace el `PUT` directo a S3, y luego se guarda la URL/metadata resultante. Los
objetos quedan en el **namespace del vendor** (`vendors/<vendorId>/...`).

1. **Pedir presign:** `POST /vendor/me/uploads/presign`

   ```json
   {
       "purpose": "attachments",
       "files": [{ "filename": "cedula.pdf", "contentType": "application/pdf", "size": 524288 }]
   }
   ```

   | Campo          | Notas                                                          |
   | -------------- | -------------------------------------------------------------- |
   | `purpose`      | `"avatars"` o `"attachments"`                                  |
   | `files[].contentType` | imágenes (`image/*`) o documentos (pdf, word, excel, etc.) |
   | `files`        | 1..20 archivos por request                                     |

   Respuesta: por cada archivo, `{ filename, key, uploadUrl, method, headers, publicUrl, expiresIn }`.

2. **Subir a S3:** el cliente hace `PUT uploadUrl` con el header `Content-Type` indicado y el binario como body.

3. **Guardar la referencia:**
   - **Avatar:** `PATCH /vendor/me` con `{ "avatarUrl": "<publicUrl>" }`.
   - **Adjunto:** `POST /vendor/me/attachments` (abajo).

#### `POST /vendor/me/attachments`

Registra un objeto ya subido como adjunto del perfil. Se almacena en el campo
JSON `attachments` de la `VendorAccount`.

```json
{
    "fileName": "cedula.pdf",
    "key": "yosbal/vendors/clxva001/attachments/2026-06-29/abc-cedula.pdf",
    "url": "https://cdn.yosbal.com/yosbal/vendors/clxva001/attachments/2026-06-29/abc-cedula.pdf",
    "contentType": "application/pdf",
    "size": 524288
}
```

Respuesta `201`: el adjunto creado, con `id` (cuid2) y `uploadedAt` generados por el backend.

#### `DELETE /vendor/me/attachments/:attachmentId`

Quita el adjunto del perfil y **borra el objeto en S3** (best-effort). Devuelve
`{ attachments }` con la lista restante.

#### `POST /vendor/me/uploads/delete`

Borra objetos sueltos en S3 por `key` (p. ej. un avatar reemplazado). Solo
acepta keys dentro del namespace del propio vendor.

```json
{ "keys": ["yosbal/vendors/clxva001/avatars/2026-06-29/old-foto.jpg"] }
```

---

## 3. Flujo B — Invitación desde el subscriber

El subscriber registra/invita al vendor por email. Esto **crea la
`VendorAccount` sin contraseña** y un link `PENDING`. El vendor luego completa
su alta (define contraseña) y **acepta** la invitación.

> El endpoint `invite` **envía un email al vendor** notificándole la invitación.
> Si el vendor aún no tenía cuenta, debe ir a `/vendor-auth` a registrarse con
> **ese mismo email** para definir contraseña; al verificar, el link de
> invitación queda esperando para **aceptar** (§3.3).

### 3.1 `POST /subscribers/me/vendor-links/invite`

**Auth:** JWT del subscriber + permiso `vendors.create`.

**Body:**

```json
{
    "email": "contacto@pinturasdelsur.com",
    "businessName": "Pinturas del Sur",
    "contactFirstName": "Ana",
    "contactLastName": "Gómez",
    "phone": "+1 555 0101",
    "taxId": "RFC-PDS010101AAA",
    "message": "Te invitamos a trabajar con Acme"
}
```

| Campo              | Tipo   | Notas                                      |
| ------------------ | ------ | ------------------------------------------ |
| `email`            | string | requerido                                  |
| `businessName`     | string | opcional                                   |
| `contactFirstName` | string | requerido                                  |
| `contactLastName`  | string | requerido                                  |
| `phone` / `taxId`  | string | opcionales                                 |
| `message`          | string | opcional, máx. 500 — nota para el vendor   |

**Comportamiento del backend:**

- Si **no existe** una `VendorAccount` con ese email → la crea en
  `PENDING_VERIFICATION`, **sin contraseña**, con el primer `VendorPlan` activo.
- Si **ya existe** (p. ej. el vendor ya se registró) → reutiliza esa cuenta.
- Crea el `VendorSubscriberLink` en `PENDING` con `requestedBy = SUBSCRIBER`.
- Valida el límite de vendors del plan del subscriber (`maxVendors`) →
  `403 PLAN_LIMIT_REACHED` si se excede.
- Rechaza duplicados: si ya hay link `PENDING|APPROVED|ACTIVE` → `409`.
- **Envía un email al vendor** notificándole la invitación (best-effort).

**Response 201:** el link creado con `subscriber` y `vendorAccount` embebidos:

```json
{
    "id": "clxlink001",
    "subscriberId": "clxsub001",
    "vendorAccountId": "clxva001",
    "status": "PENDING",
    "requestedBy": "SUBSCRIBER",
    "message": "Te invitamos a trabajar con Acme",
    "createdAt": "2026-06-17T20:00:00.000Z",
    "subscriber": { "id": "clxsub001", "companyName": "Acme", "email": "admin@acme.com" },
    "vendorAccount": {
        "id": "clxva001",
        "businessName": "Pinturas del Sur",
        "email": "contacto@pinturasdelsur.com",
        "contactFirstName": "Ana",
        "contactLastName": "Gómez"
    }
}
```

### 3.2 Notificación al vendor

El backend **envía el email de invitación automáticamente** al `email` indicado.
Si el vendor aún no tiene cuenta:

- El correo lo dirige a `/vendor-auth` a registrarse con **ese mismo email**.
- Al registrarse con el email ya existente (§2.1), el backend detecta la cuenta
  no verificada y permite continuar; tras verificar el OTP (§2.2) la cuenta
  obtiene contraseña + `TRIAL`, y el link de invitación ya estará esperándolo
  para **aceptar** (§3.3).

### 3.3 El vendor acepta la invitación (vendor-side)

Una vez el vendor tiene login (verificó email y definió contraseña):

1. **Login:** `POST /vendor-auth/login` (§2.4).
2. **Ver invitaciones pendientes:** `GET /vendor/links?status=PENDING`
   → listado paginado; busca los que tengan `requestedBy = SUBSCRIBER`.
3. **Aceptar:** `POST /vendor/links/:id/accept`
   - Solo acepta links `PENDING` con `requestedBy = SUBSCRIBER`.
   - Activa el link (`ACTIVE`, sin cobro por empresa), dispara el sync que crea
     el `Vendor` en el tenant del subscriber y **notifica por email a la empresa**.
4. (Opcional) **Cancelar:** `POST /vendor/links/:id/cancel`.

### 3.4 Aprobar / rechazar (subscriber-side)

Para links iniciados por el **vendor** (Flujo A), el subscriber decide:

| Endpoint                                          | Permiso          | Acción                                |
| ------------------------------------------------- | ---------------- | ------------------------------------- |
| `GET /subscribers/me/vendor-links?status=PENDING` | `vendors.read`   | Listar links del subscriber           |
| `POST /subscribers/me/vendor-links/:id/approve`   | `vendors.update` | Aprobar link `PENDING` (`requestedBy=VENDOR`) |
| `POST /subscribers/me/vendor-links/:id/reject`    | `vendors.update` | Rechazar link `PENDING`               |
| `DELETE /subscribers/me/vendor-links/:id`         | `vendors.delete` | Desvincular (link → `CANCELLED`)       |

> Resumen de quién cierra el trato:
> - **Flujo A** (vendor solicita) → el **subscriber** `approve`.
> - **Flujo B** (subscriber invita) → el **vendor** `accept`.

---

## 4. Diagramas de secuencia

### Flujo A — Auto-registro

```
Vendor                         Backend                         Subscriber
  │  POST /vendor-auth/register   │                                 │
  │──────────────────────────────►│  crea VendorAccount + envía OTP │
  │  POST /vendor-auth/verify-email│  TRIAL + tokens (auto-login)    │
  │──────────────────────────────►│                                 │
  │  POST /vendor/links (request)  │  link PENDING (requestedBy=VENDOR)
  │──────────────────────────────►│                                 │
  │                               │  POST .../vendor-links/:id/approve
  │                               │◄────────────────────────────────│
  │                               │  link ACTIVE → sync crea Vendor  │
```

### Flujo B — Invitación

```
Subscriber                      Backend                          Vendor
  │ POST .../vendor-links/invite  │                                 │
  │──────────────────────────────►│ crea VendorAccount (sin pass)   │
  │                               │ + link PENDING (requestedBy=SUBSCRIBER)
  │                               │ ── email de invitación ─────────►│
  │                               │  POST /vendor-auth/register      │
  │                               │◄─────────────────────────────────│
  │                               │  verify-email → TRIAL + tokens   │
  │                               │  POST /vendor/links/:id/accept   │
  │                               │◄─────────────────────────────────│
  │                               │  link ACTIVE → sync crea Vendor  │
```

---

## 5. Ejemplos Next.js (fetch)

### Vendor: registro + verificación

```ts
// 1) Registro
const reg = await fetch(`${API_URL}/vendor-auth/register`, {
  method: 'POST',
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({
    email, password, contactFirstName, contactLastName,
  }),
}).then((r) => r.json());

// 2) Verificación del OTP → devuelve tokens
const session = await fetch(`${API_URL}/vendor-auth/verify-email`, {
  method: 'POST',
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({ vendorAccountId: reg.vendorAccountId, code }),
}).then((r) => r.json());
// session = { accessToken, refreshToken, vendor }
```

### Subscriber: invitar a un vendor

```ts
await fetch(`${API_URL}/subscribers/me/vendor-links/invite`, {
  method: 'POST',
  headers: {
    'Content-Type': 'application/json',
    Authorization: `Bearer ${subscriberAccessToken}`,
  },
  body: JSON.stringify({
    email, contactFirstName, contactLastName,
    message: 'Te invitamos a trabajar con nosotros',
  }),
});
// El backend envía el email de invitación al vendor automáticamente.
```

### Vendor: ver y aceptar invitaciones

```ts
const pending = await fetch(`${API_URL}/vendor/links?status=PENDING`, {
  headers: { Authorization: `Bearer ${vendorAccessToken}` },
}).then((r) => r.json());

const invite = pending.data.find((l) => l.requestedBy === 'SUBSCRIBER');
if (invite) {
  await fetch(`${API_URL}/vendor/links/${invite.id}/accept`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${vendorAccessToken}` },
  });
}
```

---

## 6. Dashboard del vendor por empresa (tenant)

Una vez vinculado (`VendorSubscriberLink` en `ACTIVE`), el vendor puede
consultar un **resumen operativo por empresa**: conteo de sus contratos por
grupo (pendientes / activos / completados / rechazados) y el listado de todos
sus contratos con porcentaje de avance calculado sobre sus líneas de servicio.
Es el endpoint que alimenta la pantalla "Panel" de la app del vendor
(`VendorDashboard` / `GET …/dashboard` → métricas; el listado paginado de
contratos en el panel usa §6.2).

> **Shape canónico (app Flutter):** el response de §6.1 es
> `{ company, vendor, projects, recentProjects }`. **No** incluye
> `tasksToday` ni `taskSummary` — esas métricas de “tareas” eran un mock
> previo de la UI y ya no forman parte del contrato API.

### 6.1 `GET /vendor/tenants/:subscriberId/dashboard`

**Auth:** JWT de vendor (`Authorization: Bearer <accessToken>`).

El vendor indica **qué empresa** quiere consultar vía `subscriberId` (el `id`
del subscriber, el mismo que devuelve `GET /vendor/connections` o el directorio
de §2.5). El backend:

1. Verifica en master que exista un link `ACTIVE` entre el vendor y esa empresa
   → si no, `403 No active connection with this company`.
2. Verifica que la empresa esté provisionada y activa
   (`status ∈ {TRIAL, ACTIVE, PAST_DUE}`) → si no, `403 Company is not available`.
3. Resuelve la **base de datos del tenant** de esa empresa y ubica el `Vendor`
   del tenant por `masterVendorAccountId` → si no existe o está inactivo,
   `404 Vendor is not registered in this company`.
4. Calcula las métricas **solo sobre los contratos de ese vendor** dentro del
   tenant.

**Response 200:**

```json
{
    "company": { "id": "clxsub001", "name": "Acme", "logoUrl": "https://..." },
    "vendor": { "id": "clxv001", "code": "VND-A1B2C3", "name": "Pinturas del Sur" },
    "projects": {
        "pending": 3,
        "active": 12,
        "completed": 5,
        "rejected": 1,
        "total": 21,
        "newThisMonth": 2
    },
    "recentProjects": [
        {
            "id": "clxc001",
            "number": "C-000012",
            "name": "Residencial Miraflores",
            "status": "IN_PROGRESS",
            "startDate": "2026-05-01T00:00:00.000Z",
            "endDate": null,
            "totalServices": 4,
            "deliveredServices": 3,
            "progressPct": 75
        }
    ]
}
```

| Campo                        | Notas                                                                                     |
| ---------------------------- | ----------------------------------------------------------------------------------------- |
| `company`                    | La empresa consultada (nombre y logo para el header del panel)                             |
| `vendor`                     | El registro `Vendor` del vendor **dentro de ese tenant**                                   |
| `projects.pending`           | Contratos del vendor con estado `PENDING_APPROVAL` (esperando que el vendor acepte/rechace, ver §6.4) o `DRAFT` (solo contratos legados) |
| `projects.active`            | Contratos con estado `ACTIVE`, `IN_PROGRESS` u `ON_HOLD`                                   |
| `projects.completed`         | Contratos con estado `COMPLETED`                                                            |
| `projects.rejected`          | Contratos con estado `CANCELLED` (rechazados por el vendor o cancelados por la empresa)    |
| `projects.total`             | Suma de los cuatro grupos (todos los contratos del vendor)                                  |
| `projects.newThisMonth`      | Contratos (de cualquier estado) creados en el mes calendario en curso ("+2 este mes")      |
| `recentProjects`             | **Todos** los contratos del vendor (incluye `CANCELLED`), ordenados por última actualización |
| `recentProjects[].name`      | Nombre del cliente de la cotización asociada; si no hay, las notas o el número del contrato |
| `recentProjects[].totalServices` | Líneas de servicio del contrato, excluyendo las rechazadas (`CANCELLED`)               |
| `recentProjects[].deliveredServices` | De esas, las ya entregadas (`DELIVERED`)                                           |
| `recentProjects[].progressPct` | `deliveredServices` / `totalServices` (0 si el contrato no tiene líneas facturables)     |

**Errores:**

| Código | Cuándo                                                                    |
| ------ | ------------------------------------------------------------------------- |
| `401`  | Sin token o token inválido / cuenta de vendor inactiva                    |
| `403`  | No hay link `ACTIVE` con esa empresa, o la empresa no está disponible      |
| `404`  | El `Vendor` no existe (o está inactivo) en el tenant de esa empresa        |

### 6.2 `GET /vendor/tenants/:subscriberId/contracts` — contratos del vendor

**Auth:** JWT de vendor (`Authorization: Bearer <accessToken>`).

Lista **paginada** de los contratos del vendor autenticado dentro de la
empresa indicada. Aplica las mismas validaciones que el dashboard (§6.1): link
`ACTIVE`, empresa disponible y `Vendor` activo en el tenant; los contratos se
filtran **siempre** por el `Vendor` del tenant que corresponde a la
`VendorAccount` autenticada — un vendor nunca ve contratos de otros.

**Query params (todos opcionales):**

| Param      | Tipo / valores                                                                        | Notas                                  |
| ---------- | ------------------------------------------------------------------------------------- | -------------------------------------- |
| `page`     | int ≥ 1 (default `1`)                                                                  | Paginación estándar                    |
| `limit`    | int 1–100 (default `20`)                                                               |                                        |
| `sortBy`   | `number` \| `startDate` \| `total` \| `createdAt` \| `updatedAt` (default `createdAt`) | Whitelist; otro valor cae al default   |
| `order`    | `asc` \| `desc` (default `desc`)                                                       |                                        |
| `status`   | `DRAFT` \| `PENDING_APPROVAL` \| `ACTIVE` \| `IN_PROGRESS` \| `COMPLETED` \| `CANCELLED` \| `ON_HOLD` | Filtro por estado                      |
| `search`   | string                                                                                 | Busca en el número (`C-XXXXXX`), case-insensitive |
| `dateFrom` | fecha ISO                                                                              | `startDate >= dateFrom`                |
| `dateTo`   | fecha ISO                                                                              | `startDate <= dateTo`                  |

**Response 200:** `{ data: Contract[], meta: { total, page, limit, totalPages } }`.
Cada contrato incluye sus campos (`number`, `status`, `startDate`, `endDate`,
`total`, `notes`, `pdfUrl`, …), la cotización de origen con su **cliente
completo** (`quote.customer` — incluye `taxId`, `latitude`, `longitude`,
`city` y `country`) y las líneas de servicio (`details[]`) con su **producto**,
su **evidencia** (§6.5) y la **propiedad** donde se ejecuta
(`detailQuote.quoteHousing`). El shape completo está documentado en §6.3.

**Errores:** los mismos de §6.1 (`401` / `403` / `404`).

> **Nota — lado subscriber:** dentro de la app de la empresa (JWT de
> subscriber, permiso `contracts.read`) el equivalente es
> `GET /contracts?vendorId=<tenantVendorId>`, que filtra el listado general de
> contratos por el id del `Vendor` **del tenant** (no el de la
> `VendorAccount`). Ese endpoint pertenece al módulo `contracts` y no requiere
> vínculo vendor↔subscriber.

### 6.3 `GET /vendor/tenants/:subscriberId/contracts/:contractId` — detalle de un contrato

**Auth:** JWT de vendor (`Authorization: Bearer <accessToken>`).

Devuelve **un contrato individual** del vendor autenticado (pantalla de
detalle). Aplica las mismas validaciones de §6.1 (link `ACTIVE`, empresa
disponible, `Vendor` activo) y el contrato debe **pertenecer al vendor** — de
lo contrario responde `404`.

**Response 200** — el contrato con:

- **Campos del contrato:** `number`, `status`, `startDate`, `endDate`,
  `total`, `notes`, `pdfUrl`, …
- **Cliente completo** (`quote.customer`) — la persona/empresa a la que se le
  hará el servicio, **incluyendo su geolocalización** para que la app pueda
  abrir el mapa / navegar al sitio:

  ```json
  {
      "quote": {
          "id": "clxq001",
          "number": "Q-000012",
          "customer": {
              "id": "clxcust01",
              "code": "CU-0001",
              "type": "INDIVIDUAL",
              "firstName": "María",
              "lastName": "Pérez",
              "companyName": null,
              "taxId": "PEMJ800101XX1",
              "email": "maria@example.com",
              "phone": "+52 555 010 2030",
              "address": "Av. Reforma 123, Col. Centro",
              "latitude": 19.432608,
              "longitude": -99.133209,
              "city": { "id": "clxcity1", "name": "Ciudad de México", "stateCode": "CMX", "stateName": "Ciudad de México" },
              "country": { "id": "clxctry1", "code": "MX", "name": "México" }
          }
      }
  }
  ```

  > `latitude` / `longitude` son opcionales en `Customer` — vienen `null` si
  > la empresa no las capturó al registrar al cliente. Lo mismo aplica a
  > `city` / `country`.

- **Líneas de servicio** (`details[]`), cada una con su `product`, su
  `evidence` y sus `extraServices` (§6.5, `null` si aún no se documentan) y la
  **propiedad** donde se ejecuta el servicio (derivada de la línea de
  cotización de origen):

  ```json
  {
      "id": "clxdet01",
      "status": "IN_PROGRESS",
      "quantity": "1",
      "unitPrice": "2500",
      "subtotal": "2500",
      "product": { "id": "clxprod1", "sku": "SRV-001", "name": "Limpieza de ductos", "type": "SERVICE" },
      "detailQuote": {
          "quoteHousing": {
              "id": "clxqh01",
              "address": "Av. Reforma 123, depto 4B",
              "notes": "Portón gris, tocar timbre 4B",
              "typeHousing": { "description": "Departamento" }
          }
      },
      "evidence": null,
      "extraServices": null
  }
  ```

  > `detailQuote` viene `null` en líneas capturadas manualmente (sin
  > cotización de origen); en ese caso la ubicación de referencia es la del
  > cliente (`quote.customer.address` + `latitude`/`longitude`).

Este mismo shape (cliente completo con `latitude`/`longitude` + propiedad por
línea) aplica también a cada item del **listado** de §6.2.

**Errores:**

| Código | Cuándo                                                                             |
| ------ | ----------------------------------------------------------------------------------- |
| `401`  | Sin token o token inválido / cuenta de vendor inactiva                              |
| `403`  | No hay link `ACTIVE` con esa empresa, o la empresa no está disponible               |
| `404`  | El `Vendor` no existe en el tenant, o el contrato no existe / no es de este vendor  |

### 6.4 `POST /vendor/tenants/:subscriberId/contracts/:contractId/status` — aceptar / cambiar estado

**Auth:** JWT de vendor (`Authorization: Bearer <accessToken>`).

Permite al vendor **aceptar, rechazar o reportar el avance** de uno de sus
propios contratos dentro de la empresa indicada. Aplica las mismas
validaciones de §6.1 (link `ACTIVE`, empresa disponible, `Vendor` activo en el
tenant) y además verifica que el contrato **pertenezca a ese vendor** — un
vendor nunca puede tocar contratos ajenos.

**Ciclo de vida:** cuando la empresa crea un contrato (`POST /contracts`,
lado subscriber), este nace **directamente en `PENDING_APPROVAL`** — nunca
queda en borrador. En ese mismo momento el vendor recibe la notificación
`contract.created` (§8.3) y el contrato ya es accionable: puede **aceptarlo**
(`ACTIVE`) o **rechazarlo** (`CANCELLED`) con este endpoint. Mientras el
vendor no lo acepte, la empresa todavía puede **editarlo o eliminarlo**; una
vez aceptado (`ACTIVE` en adelante) deja de ser editable. El estado `DRAFT`
solo puede aparecer en contratos antiguos, creados antes de este cambio.

```
              (empresa crea)                (vendor acepta)
POST /contracts ──► PENDING_APPROVAL ──────► ACTIVE ──► IN_PROGRESS ──► COMPLETED
                          │                                  ▲    │
                          │ (vendor rechaza /                └────┘ ON_HOLD
                          ▼  empresa cancela)                       (solo empresa)
                      CANCELLED
```

**Body:**

```json
{ "status": "ACTIVE" }
```

**Transiciones permitidas al vendor** (subconjunto de la máquina de estados
del contrato; todo lo demás sigue siendo exclusivo del subscriber, p. ej.
`ON_HOLD` o cancelar un contrato en curso):

| Estado actual      | `status` permitido | Significado            |
| ------------------ | ------------------ | ---------------------- |
| `PENDING_APPROVAL` | `ACTIVE`           | **Aceptar** el contrato |
| `PENDING_APPROVAL` | `CANCELLED`        | **Rechazar** el contrato |
| `ACTIVE`           | `IN_PROGRESS`      | Iniciar el trabajo     |
| `IN_PROGRESS`      | `COMPLETED`        | Completar el trabajo   |

> **Auto-transiciones por servicio (§6.6):** normalmente el vendor no necesita
> llamar a este endpoint para avanzar el contrato — al **iniciar el primer
> servicio** el contrato pasa solo de `ACTIVE` a `IN_PROGRESS`, y al dejar
> **todas las líneas** en estado terminal se cierra solo (`COMPLETED` o
> `CANCELLED`). Este endpoint sigue siendo la vía para **aceptar/rechazar** el
> contrato y queda disponible como cierre manual.

**Response 200:** el contrato actualizado (mismo shape que un item de §6.2:
campos del contrato + `quote.customer` + `details[].product`).

**Efecto secundario:** el cambio dispara el evento `contract.status-changed`,
que **notifica a la empresa** por WebSocket y push OneSignal
(`subscriber:<subscriberId>`, ver §8) con un copy según la acción:
"Contrato aceptado/rechazado/en progreso/completado".

**Errores:**

| Código | Cuándo                                                                             |
| ------ | ----------------------------------------------------------------------------------- |
| `400`  | Transición no permitida (`Cannot transition from X to Y`) o `status` fuera de los 4 valores; aceptar un contrato sin líneas de detalle |
| `401`  | Sin token o token inválido / cuenta de vendor inactiva                              |
| `403`  | No hay link `ACTIVE` con esa empresa, o la empresa no está disponible               |
| `404`  | El `Vendor` no existe en el tenant, o el contrato no existe / no es de este vendor  |

### 6.5 `PATCH /vendor/tenants/:subscriberId/contracts/:contractId/details/:detailId/evidence` — documentar un servicio (evidencia fotográfica + servicios extra)

**Auth:** JWT de vendor (`Authorization: Bearer <accessToken>`).

Cada línea de detalle de un contrato (`details[]`) representa **un servicio**.
Este endpoint permite al vendor **documentar la ejecución** de ese servicio:
fotos del **antes**, fotos del **después**, **comentarios** libres y los
**servicios extra** realizados sobre esa línea (cada uno con su propia
evidencia y precio, ver más abajo). Se aplican las mismas validaciones de §6.1
(link `ACTIVE`, empresa disponible, `Vendor` activo) y el contrato debe
**pertenecer al vendor autenticado**.

**Regla de estado:** solo se puede documentar evidencia en contratos ya
aceptados — estado `ACTIVE`, `IN_PROGRESS`, `ON_HOLD` o `COMPLETED`
(`COMPLETED` queda abierto para subir las fotos del "después" justo al cerrar
el trabajo). En `PENDING_APPROVAL` o `CANCELLED` responde `400`.

**Body** (los cuatro campos son opcionales, pero debe venir **al menos uno**):

```json
{
  "beforeImages": [
    "https://bucket.s3.amazonaws.com/.../antes-1.jpg",
    "https://bucket.s3.amazonaws.com/.../antes-2.jpg"
  ],
  "afterImages": ["https://bucket.s3.amazonaws.com/.../despues-1.jpg"],
  "comments": "Se limpiaron los ductos y se reemplazó el filtro principal.",
  "extraServices": [
    {
      "extraServiceId": "clxextra01",
      "description": "Cambio de filtro adicional en cocina",
      "beforeImages": ["https://bucket.s3.amazonaws.com/.../extra-antes-1.jpg"],
      "afterImages": ["https://bucket.s3.amazonaws.com/.../extra-despues-1.jpg"],
      "price": 350.0
    },
    { "extraServiceId": "clxextra02" }
  ]
}
```

| Campo           | Tipo       | Reglas                                                                 |
| --------------- | ---------- | ---------------------------------------------------------------------- |
| `beforeImages`  | `string[]` | URLs de fotos del **antes**; **máx. 50**; cada una URL válida ≤ 2048 chars |
| `afterImages`   | `string[]` | URLs de fotos del **después**; **máx. 50**; mismas reglas               |
| `comments`      | `string`   | Comentarios del servicio; máx. 4000 chars; `""` los borra              |
| `extraServices` | `object[]` | Servicios extra realizados sobre la línea; **máx. 20** entradas (abajo) |

**Cada entrada de `extraServices`:**

| Campo            | Tipo       | Reglas                                                                        |
| ---------------- | ---------- | ------------------------------------------------------------------------------ |
| `extraServiceId` | `string`   | **requerido** — id del catálogo `ExtraService` de la empresa (picker abajo)   |
| `description`    | `string`   | opcional, máx. 500 — si se omite, se usa el **nombre del catálogo**            |
| `beforeImages`   | `string[]` | opcional — fotos del **antes** del extra; máx. 50; mismas reglas de URL        |
| `afterImages`    | `string[]` | opcional — fotos del **después** del extra; máx. 50                            |
| `price`          | `number`   | opcional, ≥ 0, máx. 2 decimales — si se omite, se usa el **`curPrice` del catálogo** |

Cada `extraServiceId` se valida contra el catálogo de la empresa: si no existe
→ `404`; si está inactivo → `400`. Se permite repetir el mismo extra service
más de una vez (p. ej. aplicado en dos zonas distintas).

**Catálogo para el picker:** `GET /vendor/tenants/:subscriberId/extra-services`
(JWT de vendor, mismas validaciones de acceso de §6.1) devuelve los extra
services **activos** de esa empresa, ordenados por nombre:

```json
[
  { "id": "clxextra01", "name": "Cambio de filtro", "curPrice": "350" },
  { "id": "clxextra02", "name": "Limpieza profunda", "curPrice": "500" }
]
```

El front lo usa para poblar el selector de extras al documentar el servicio;
`curPrice` sirve como precio sugerido/por defecto.

**Semántica de actualización:** cada campo enviado **reemplaza completo** el
valor guardado; los campos omitidos **se conservan**. Es decir, el vendor puede
subir primero solo `beforeImages` al iniciar el trabajo y más tarde enviar solo
`afterImages` + `comments` sin perder lo anterior. Para quitar una foto se
reenvía la lista completa sin ella; para vaciar una lista se envía `[]`. Lo
mismo aplica a `extraServices`: **el array enviado reemplaza completo la lista
guardada** — para agregar un extra se reenvía la lista con la nueva entrada,
para quitarlo se reenvía sin ella, y `[]` los borra todos.

**Flujo de las imágenes:** las fotos (de la evidencia y de los extras) se suben
primero a S3 con el flujo de presign de §2.7
(`POST /vendor/me/uploads/presign`) y aquí se envían las **URLs públicas**
resultantes — este endpoint no recibe binarios.

**Persistencia:** la evidencia se guarda en la columna JSON
`DetailContract.evidence` y los extras en `DetailContract.extraServices`;
ambos vienen incluidos en cada línea al consultar contratos (§6.2, §6.3 y lado
subscriber):

```json
{
  "id": "detail_id",
  "product": { "name": "Limpieza de ductos" },
  "status": "IN_PROGRESS",
  "evidence": {
    "beforeImages": ["https://.../antes-1.jpg", "https://.../antes-2.jpg"],
    "afterImages": ["https://.../despues-1.jpg"],
    "comments": "Se limpiaron los ductos y se reemplazó el filtro principal.",
    "updatedAt": "2026-07-09T18:30:00.000Z"
  },
  "extraServices": [
    {
      "extraServiceId": "clxextra01",
      "description": "Cambio de filtro adicional en cocina",
      "beforeImages": ["https://.../extra-antes-1.jpg"],
      "afterImages": ["https://.../extra-despues-1.jpg"],
      "price": 350,
      "updatedAt": "2026-07-09T18:30:00.000Z"
    },
    {
      "extraServiceId": "clxextra02",
      "description": "Limpieza profunda",
      "beforeImages": [],
      "afterImages": [],
      "price": 500,
      "updatedAt": "2026-07-09T18:30:00.000Z"
    }
  ]
}
```

`evidence` y `extraServices` son `null` mientras no se haya documentado nada.
Nótese que en la segunda entrada `description` y `price` se rellenaron solos
con los valores del catálogo (solo se envió el `extraServiceId`).

> **Importante:** el `price` de los extras es **informativo/documental** — se
> guarda en el JSON de la línea pero **no** se suma automáticamente al `total`
> del contrato (el total solo suma los `subtotal` de las líneas no canceladas;
> el precio de la línea se ajusta con §6.7).

**Response 200:** el contrato actualizado (mismo shape que un item de §6.2).

**Errores:**

| Código | Cuándo                                                                                          |
| ------ | ------------------------------------------------------------------------------------------------ |
| `400`  | Body vacío (ningún campo), > 50 imágenes por lista, > 20 extras, URL inválida, extra service **inactivo**, o contrato aún no aceptado (`PENDING_APPROVAL`) / `CANCELLED` |
| `401`  | Sin token o token inválido / cuenta de vendor inactiva                                           |
| `403`  | No hay link `ACTIVE` con esa empresa, o la empresa no está disponible                            |
| `404`  | El `Vendor` no existe en el tenant, el contrato/detalle no existe o no es de este vendor, o un `extraServiceId` **no existe** en el catálogo |

> **Nota — lado subscriber:** la empresa tiene el endpoint equivalente
> `PATCH /contracts/:contractId/details/:detailId/evidence` (JWT de
> subscriber, permiso `contracts.update`), con el mismo body (incluido
> `extraServices`) y las mismas reglas de reemplazo/estado. Ambos lados
> escriben las mismas columnas `DetailContract.evidence` y
> `DetailContract.extraServices`. En el lado subscriber el catálogo se
> consulta con `GET /extra-services` (permiso `extra-services.read`).
> Recordatorio: los **estados** se cambian con los
> endpoints ya existentes — contrato: §6.4 (vendor) o `POST /contracts/:id/status`
> (subscriber); línea de servicio: `PATCH /contracts/:contractId/details/:detailId/status`
> (solo subscriber, valores `PENDING | IN_PROGRESS | DELIVERED | CANCELLED`).

### 6.6 `PATCH /vendor/tenants/:subscriberId/contracts/:contractId/details/:detailId/status` — estado de un servicio

**Auth:** JWT de vendor (`Authorization: Bearer <accessToken>`).

Cambia el estado de **una línea de servicio** del contrato del vendor:
iniciarla, entregarla o **rechazarla**. Mismas validaciones de §6.1 + el
contrato debe ser del vendor.

**Requisito de estado del contrato:** solo con el contrato **ya aceptado** —
`ACTIVE` o `IN_PROGRESS` (`ON_HOLD` está pausado por la empresa; en
`PENDING_APPROVAL` se acepta/rechaza el contrato completo con §6.4).

**Body:**

```json
{ "status": "DELIVERED" }
```

**Transiciones permitidas por línea** (`DELIVERED` y `CANCELLED` son
terminales):

| Estado actual | `status` permitido | Significado                          |
| ------------- | ------------------ | ------------------------------------ |
| `PENDING`     | `IN_PROGRESS`      | Iniciar el servicio                  |
| `PENDING`     | `DELIVERED`        | Entregar directo (trabajos rápidos)  |
| `PENDING`     | `CANCELLED`        | **Rechazar** el servicio             |
| `IN_PROGRESS` | `DELIVERED`        | Entregar el servicio                 |
| `IN_PROGRESS` | `CANCELLED`        | **Rechazar** el servicio             |

**Efectos automáticos sobre el contrato** (en la misma transacción):

1. **Primer servicio iniciado** (`IN_PROGRESS`) con el contrato en `ACTIVE`
   → el contrato pasa solo a `IN_PROGRESS`.
2. **Todas las líneas en estado terminal** (`DELIVERED`/`CANCELLED`) → el
   contrato **se cierra automáticamente**: `COMPLETED` si al menos una línea
   fue entregada, o `CANCELLED` si el vendor las rechazó todas. Ya no hace
   falta llamar a §6.4 para completar el contrato.
3. **Rechazar una línea la excluye del total**: el `total` del contrato se
   recalcula como la suma de los subtotales de las líneas **no canceladas**.

Ambas auto-transiciones del contrato **notifican a la empresa** (WS + push,
evento `contract.status-changed`, §8.3), igual que un cambio manual vía §6.4.

**Response 200:** el contrato actualizado (su `status` puede haber cambiado
por los efectos de arriba).

**Errores:**

| Código | Cuándo                                                                             |
| ------ | ----------------------------------------------------------------------------------- |
| `400`  | Transición de línea no permitida, o contrato no está en `ACTIVE`/`IN_PROGRESS`     |
| `401`  | Sin token o token inválido / cuenta de vendor inactiva                              |
| `403`  | No hay link `ACTIVE` con esa empresa, o la empresa no está disponible               |
| `404`  | El `Vendor` no existe en el tenant, o el contrato/detalle no existe o no es del vendor |

> **Nota — lado subscriber:** la empresa tiene su propio
> `PATCH /contracts/:contractId/details/:detailId/status` (permiso
> `contracts.update`), **sin** máquina de estados ni auto-cierre — es un
> override administrativo libre.

### 6.7 `PATCH /vendor/tenants/:subscriberId/contracts/:contractId/details/:detailId/price` — precio final de un servicio

**Auth:** JWT de vendor (`Authorization: Bearer <accessToken>`).

El vendor es quien ejecuta el servicio, así que **él da el valor final**: este
endpoint fija el `unitPrice` de una línea. Recalcula en la misma transacción
el `subtotal` de la línea (`quantity × unitPrice`) y el `total` del contrato
(suma de subtotales de las líneas no canceladas).

**Cuándo se permite:**

- Contrato en `PENDING_APPROVAL` (ajustar precios **antes de aceptar** la
  oferta), `ACTIVE` o `IN_PROGRESS` (ajuste durante la ejecución).
- La línea **no** debe estar en estado terminal (`DELIVERED`/`CANCELLED`).

**Body:**

```json
{ "unitPrice": 2500.0 }
```

| Campo       | Tipo   | Reglas                        |
| ----------- | ------ | ----------------------------- |
| `unitPrice` | number | ≥ 0, máx. 2 decimales         |

**Response 200:** el contrato actualizado con `details[].unitPrice`,
`details[].subtotal` y `total` recalculados.

**Errores:**

| Código | Cuándo                                                                             |
| ------ | ----------------------------------------------------------------------------------- |
| `400`  | Contrato en estado no editable (`COMPLETED`, `CANCELLED`, `ON_HOLD`), línea entregada/cancelada, o `unitPrice` inválido |
| `401`  | Sin token o token inválido / cuenta de vendor inactiva                              |
| `403`  | No hay link `ACTIVE` con esa empresa, o la empresa no está disponible               |
| `404`  | El `Vendor` no existe en el tenant, o el contrato/detalle no existe o no es del vendor |

### 6.8 Ejemplo Next.js (fetch)

```ts
// 1) Listar las empresas conectadas (para el selector de empresa)
const connections = await fetch(`${API_URL}/vendor/connections?status=ACTIVE`, {
  headers: { Authorization: `Bearer ${vendorAccessToken}` },
}).then((r) => r.json());

// 2) Cargar el dashboard de la empresa elegida
const subscriberId = connections.data[0].subscriberId;
const dashboard = await fetch(
  `${API_URL}/vendor/tenants/${subscriberId}/dashboard`,
  { headers: { Authorization: `Bearer ${vendorAccessToken}` } },
).then((r) => r.json());
// dashboard = { company, vendor, projects, recentProjects }
// projects = { pending, active, completed, rejected, total, newThisMonth }

// 3) Listar los contratos del vendor en esa empresa (pantalla "Mis contratos")
const contracts = await fetch(
  `${API_URL}/vendor/tenants/${subscriberId}/contracts?status=IN_PROGRESS&page=1&limit=20`,
  { headers: { Authorization: `Bearer ${vendorAccessToken}` } },
).then((r) => r.json());
// contracts = { data: [...], meta: { total, page, limit, totalPages } }

// 3b) Detalle de un contrato (§6.3) — cliente completo con geolocalización
const detailView = await fetch(
  `${API_URL}/vendor/tenants/${subscriberId}/contracts/${contracts.data[0].id}`,
  { headers: { Authorization: `Bearer ${vendorAccessToken}` } },
).then((r) => r.json());
const { latitude, longitude } = detailView.quote?.customer ?? {};
// latitude/longitude listos para abrir el mapa (pueden ser null)

// 4) Aceptar un contrato pendiente (o rechazarlo con status: 'CANCELLED')
const pendingContract = contracts.data.find((c) => c.status === 'PENDING_APPROVAL');
if (pendingContract) {
  const accepted = await fetch(
    `${API_URL}/vendor/tenants/${subscriberId}/contracts/${pendingContract.id}/status`,
    {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${vendorAccessToken}`,
      },
      body: JSON.stringify({ status: 'ACTIVE' }),
    },
  ).then((r) => r.json());
  // accepted.status === 'ACTIVE' — la empresa recibe push "Contrato aceptado"
}

// 5) Documentar un servicio: fotos del antes/después + comentarios (§6.5)
//    (las URLs salen del flujo de presign S3 de §2.7)
const contract = contracts.data[0];
const detail = contract.details[0]; // cada línea = un servicio
const documented = await fetch(
  `${API_URL}/vendor/tenants/${subscriberId}/contracts/${contract.id}/details/${detail.id}/evidence`,
  {
    method: 'PATCH',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${vendorAccessToken}`,
    },
    body: JSON.stringify({
      beforeImages: ['https://bucket.s3.amazonaws.com/.../antes-1.jpg'],
      comments: 'Estado inicial documentado antes de iniciar el servicio.',
    }),
  },
).then((r) => r.json());
// documented.details[0].evidence = { beforeImages, afterImages, comments, updatedAt }
// Más tarde, al terminar, se envía solo { afterImages: [...] } — el "antes" se conserva.

// 5b) Registrar servicios extra realizados sobre la línea (§6.5)
//     Primero el catálogo para el picker:
const extras = await fetch(
  `${API_URL}/vendor/tenants/${subscriberId}/extra-services`,
  { headers: { Authorization: `Bearer ${vendorAccessToken}` } },
).then((r) => r.json());
// extras = [{ id, name, curPrice }, ...]

//     Luego se envían en el mismo endpoint de evidencia (reemplaza la lista guardada):
await fetch(
  `${API_URL}/vendor/tenants/${subscriberId}/contracts/${contract.id}/details/${detail.id}/evidence`,
  {
    method: 'PATCH',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${vendorAccessToken}`,
    },
    body: JSON.stringify({
      extraServices: [
        {
          extraServiceId: extras[0].id,
          beforeImages: ['https://bucket.s3.amazonaws.com/.../extra-antes-1.jpg'],
          afterImages: ['https://bucket.s3.amazonaws.com/.../extra-despues-1.jpg'],
          price: 350.0, // omitir para usar el curPrice del catálogo
        },
      ],
    }),
  },
);
// La evidencia (beforeImages/afterImages/comments) enviada antes se conserva —
// solo se reemplaza la lista de extras.

// 6) Fijar el precio final de un servicio (§6.7) — el vendor da el valor final
const priced = await fetch(
  `${API_URL}/vendor/tenants/${subscriberId}/contracts/${contract.id}/details/${detail.id}/price`,
  {
    method: 'PATCH',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${vendorAccessToken}`,
    },
    body: JSON.stringify({ unitPrice: 2800.0 }),
  },
).then((r) => r.json());
// priced.total ya viene recalculado con el nuevo subtotal de la línea

// 7) Entregar el servicio (§6.6) — con la última línea entregada el contrato
//    se cierra solo en COMPLETED y la empresa recibe la notificación
const delivered = await fetch(
  `${API_URL}/vendor/tenants/${subscriberId}/contracts/${contract.id}/details/${detail.id}/status`,
  {
    method: 'PATCH',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${vendorAccessToken}`,
    },
    body: JSON.stringify({ status: 'DELIVERED' }),
  },
).then((r) => r.json());
// delivered.details[0].status === 'DELIVERED'
// delivered.status === 'COMPLETED' si era el último servicio pendiente
```

---

## 7. Notificaciones por email (implementado)

`VendorLinksService` envía notificaciones **best-effort** vía `EmailService`
(Resend; en dev sin API key, se loguea). Un fallo de envío nunca hace fallar la
acción del link. Eventos cubiertos:

| Evento                                   | Se notifica a | Plantilla                |
| ---------------------------------------- | ------------- | ------------------------ |
| Vendor solicita acceso (`requestLink`)   | la empresa    | `vendor-link-request`    |
| Empresa invita a un vendor (`inviteVendor`) | el vendor  | `vendor-link-request`    |
| Empresa aprueba la solicitud (`approveLink`) | el vendor  | `vendor-link-approved`   |
| Vendor acepta la invitación (`acceptLink`) | la empresa  | `vendor-link-approved`   |

> Mejora futura opcional: incluir en el correo de invitación un token/OTP para
> que el vendor defina su contraseña directamente, sin tener que registrarse
> manualmente con el mismo email.

---

## 8. Notificaciones en tiempo real — WebSocket + push OneSignal (implementado)

Además del email (§7), los eventos operativos se entregan por **dos canales
simultáneos**, ambos best-effort (un fallo nunca rompe la acción de negocio):

- **WebSocket** (Socket.IO, namespace `/notifications`) — para cuando la app
  está abierta.
- **Push OneSignal** — para cuando la app está cerrada/en background.

### 8.1 Convención de identidad (external id)

Cada cuenta se identifica con el **mismo alias en ambos canales**:

| Identidad  | External id / room WS          | Id que va después del prefijo |
| ---------- | ------------------------------ | ----------------------------- |
| Vendor     | `vendor:<vendorAccountId>`     | `VendorAccount.id` (master)   |
| Subscriber | `subscriber:<subscriberId>`    | `Subscriber.id` (master)      |

Ejemplo real: `vendor:cmrb4kj5r0002z5401lh5diz6`.

> **Requisito del cliente (app móvil/web):** tras iniciar sesión, la app debe
> registrar el alias en OneSignal con
> `OneSignal.login('vendor:<vendorAccountId>')` (el `id` viene en la respuesta
> de login/verify de `/vendor-auth/*`) o `OneSignal.login('subscriber:<subscriberId>')`
> según el tipo de cuenta. Sin ese `login`, el push no llega. Al cerrar sesión,
> llamar `OneSignal.logout()`.

### 8.2 Conexión WebSocket

```ts
import { io } from 'socket.io-client';

const socket = io(`${API_URL}/notifications`, {
  auth: { token: accessToken }, // JWT de vendor o de subscriber
});

socket.on('vendor-link', (payload) => { /* eventos de vínculos (§7) */ });
socket.on('contract', (payload) => { /* eventos de contratos (§8.3) */ });
```

El backend verifica el JWT en el handshake y une el socket a la room privada
de su identidad (`vendor:<id>` o `subscriber:<id>`); un token inválido
desconecta de inmediato. Todos los dispositivos de la misma cuenta reciben el
evento.

### 8.3 Eventos de contratos

| Evento interno            | Cuándo se dispara                                             | Se notifica a  | Push (título / cuerpo)                                        |
| ------------------------- | ------------------------------------------------------------- | -------------- | -------------------------------------------------------------- |
| `contract.created`        | El subscriber crea un contrato para un vendor **vinculado** (`Vendor.masterVendorAccountId` presente). El contrato nace en `PENDING_APPROVAL`, listo para que el vendor lo acepte o rechace (§6.4) | el **vendor**  | "Nuevo contrato" / "{empresa} ha creado el contrato {número} contigo" |
| `contract.status-changed` | El vendor acepta/rechaza/avanza el contrato vía §6.4           | la **empresa** | "Contrato aceptado/rechazado/en progreso/completado" / "{vendor} … el contrato {número}" |

Ambos llegan por WS con el nombre de evento **`contract`** y un campo `action`
que discrimina:

```jsonc
// action = CREATED (lo recibe el vendor)
{
    "action": "CREATED",
    "contractId": "clxc001",
    "contractNumber": "C-A1B2C3",
    "subscriberId": "clxsub001",
    "companyName": "Acme",
    "total": "1500.00",
    "startDate": "2026-07-01T00:00:00.000Z",
    "title": "Nuevo contrato",
    "body": "Acme ha creado el contrato C-A1B2C3 contigo"
}

// action = STATUS_CHANGED (lo recibe la empresa)
{
    "action": "STATUS_CHANGED",
    "contractId": "clxc001",
    "contractNumber": "C-A1B2C3",
    "vendorAccountId": "cmrb4kj5r0002z5401lh5diz6",
    "vendorName": "Pinturas del Sur",
    "previousStatus": "PENDING_APPROVAL",
    "status": "ACTIVE",
    "title": "Contrato aceptado",
    "body": "Pinturas del Sur aceptó el contrato C-A1B2C3"
}
```

El push OneSignal lleva los mismos título/cuerpo y un `data` compacto para que
la app navegue al detalle al tocar la notificación:

```jsonc
// push al vendor (contrato creado)
{ "action": "CONTRACT_CREATED", "contractId": "clxc001", "contractNumber": "C-A1B2C3", "subscriberId": "clxsub001" }

// push a la empresa (cambio de estado)
{ "action": "CONTRACT_STATUS_CHANGED", "contractId": "clxc001", "contractNumber": "C-A1B2C3", "status": "ACTIVE" }
```

> Si el `Vendor` del tenant **no** está vinculado a una `VendorAccount`
> (`masterVendorAccountId` nulo — vendor solo operativo, sin app), la creación
> del contrato simplemente no genera notificación.

### 8.4 Eventos de vínculos (referencia)

Los eventos de `VendorSubscriberLink` (§2.5/§3) usan la misma infraestructura:
WS con nombre `vendor-link` + push al **contraparte** de quien ejecutó la
acción (`REQUESTED`, `APPROVED`, `REJECTED`, `SUSPENDED`, `REACTIVATED`,
`REVOKED`).

### 8.5 Configuración del backend

```bash
# .env — si faltan, el envío de push se omite con un log debug (no falla)
ONESIGNAL_APP_ID=
ONESIGNAL_REST_API_KEY=
```

El envío usa la API REST v1 de OneSignal (`include_aliases.external_id`) con
`target_channel: push` y copy en `en`/`es`.
