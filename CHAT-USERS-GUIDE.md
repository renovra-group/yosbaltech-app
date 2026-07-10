# Chat del tenant (usuarios y vendors) — REST + WebSocket

Guía del **chat 1:1 en tiempo real** dentro de una empresa (tenant): entre
usuarios, y entre usuarios y los **vendors vinculados a la suscripción**
(link ACTIVE). Mensajes de texto e imágenes, indicador de escritura,
confirmación de lectura con contador de no leídos y presencia en línea.

- **Historial y listados** → REST (`/chat/*` para usuarios,
  `/vendor/tenants/:subscriberId/chat/*` para vendors; paginado, en Swagger).
- **Tiempo real** (enviar/recibir, typing, lecturas, presencia) → WebSocket
  (Socket.IO, namespace **`/chat`**, compartido por usuarios y vendors).

> Las rutas de usuario requieren **solo un JWT válido de tenant** (owner o
> usuario) — no hay `@RequirePermissions`: el chat es una capacidad base de
> cualquier usuario autenticado y el control de acceso es la **membresía**
> (solo ves conversaciones en las que participas). Los **vendors** usan su
> propio JWT en el espejo `/vendor/tenants/:subscriberId/chat/*` (§2.6) y en
> el socket declaran `subscriberId` en el handshake; solo pueden chatear con
> usuarios (no vendor↔vendor) y únicamente en empresas con link **ACTIVE**.

---

## 1. Conceptos clave (leer primero)

| Concepto | Detalle |
| -------- | ------- |
| **Participantes** | Dos actores del mismo tenant: usuarios (`User`, el owner incluido) y/o **un vendor vinculado** (link ACTIVE). Vendor↔vendor no está soportado. |
| **Tipos** | Todo interlocutor lleva `type: 'user' \| 'vendor'`. El `id` de un usuario es su `User.id` (tenant); el de un vendor es su **`VendorAccount.id` de master** (el `sub` del JWT vendor). |
| **Conversación única por par** | `POST .../conversations` es **find-or-create**: llamarlo desde cualquiera de los dos lados devuelve siempre la misma conversación (garantizado a nivel BD). |
| **Identidad en mensajes** | Cada mensaje lleva `senderId` + `senderType: 'user' \| 'vendor'`. |
| **No leídos** | Cursor de lectura por participante (`lastReadAt`): un mensaje está leído si `createdAt <= lastReadAt`. El evento `messages:read` mueve el cursor a "ahora". |
| **Multi-dispositivo** | Los eventos llegan a **todos los sockets** del actor (todas sus pestañas/dispositivos), incluido el emisor — útil para sincronizar la conversación abierta en dos dispositivos. |
| **Imágenes** | Máx. **3 por mensaje**, subidas por presign S3 (mismo flujo que el chat de IA). El mensaje lleva las `imageKeys`; el backend persiste las URLs públicas. |

### Modelo de datos (tenant)

```
ChatConversation ── participants: ChatParticipant[2] (type, userId | vendorAccountId, lastReadAt)
                 └─ messages: ChatMessage[] (senderId, senderType, content, imageUrls, createdAt)
```

`vendorAccountId` referencia el `VendorAccount.id` de master **sin FK**
(misma convención que `Vendor.masterVendorAccountId`).

`lastMessageAt` ordena la lista de conversaciones por actividad reciente.

---

## 2. Endpoints REST

Base: `Authorization: Bearer <accessToken>` (JWT de tenant) en todas.

### 2.1 `GET /chat/users` — con quién puedo chatear (usuarios y vendors)

Directorio **mezclado y paginado**: usuarios **activos** del tenant
(excluyéndote) **y vendors con link ACTIVE** a la suscripción (que además
estén activos como `Vendor` dentro del tenant). Cada item lleva
`type: 'user' | 'vendor'`. `search` opcional (nombre, apellido, email y — para
vendors — razón social, case-insensitive).

```
GET /chat/users?search=ana&page=1&limit=20
```

**Response 200:**

```json
{
    "data": [
        {
            "type": "user",
            "id": "clxuser02",
            "firstName": "Ana",
            "lastName": "Gómez",
            "email": "ana@acme.com",
            "avatarUrl": null,
            "isActive": true
        },
        {
            "type": "vendor",
            "id": "clxvendacc01",
            "firstName": "Mario",
            "lastName": "Pérez",
            "email": "vendor@mpa.com",
            "avatarUrl": null,
            "isActive": true,
            "businessName": "Servicios MPA"
        }
    ],
    "meta": { "total": 2, "page": 1, "limit": 20, "totalPages": 1 }
}
```

> Para vendors, `firstName`/`lastName` son los nombres de contacto del
> `VendorAccount` y `businessName` la razón social. El `id` es el
> `VendorAccount.id` de **master** — es el valor que va en
> `vendorAccountId` al abrir la conversación (§2.2); no sirve para endpoints
> de usuarios del tenant.

### 2.2 `POST /chat/conversations` — abrir (o recuperar) la conversación

**Body — exactamente uno de los dos campos:**

```json
{ "userId": "clxuser02" }
```

```json
{ "vendorAccountId": "clxvendacc01" }
```

Find-or-create de la conversación 1:1 con ese usuario o vendor. Idempotente
desde cualquiera de los dos lados (mismo `id`).

**Response 200** (mismo shape que un item del listado §2.3):

```json
{
    "id": "clxconv01",
    "otherParticipant": {
        "type": "user",
        "id": "clxuser02",
        "firstName": "Ana",
        "lastName": "Gómez",
        "email": "ana@acme.com",
        "avatarUrl": null,
        "isActive": true
    },
    "lastMessage": null,
    "unreadCount": 0,
    "lastMessageAt": null,
    "createdAt": "2026-07-10T02:31:41.154Z"
}
```

**Errores:** `400` si no viene exactamente uno de `userId`/`vendorAccountId`,
si `userId` es el propio usuario, o si un vendor intenta abrir chat con otro
vendor · `404` si el usuario no existe/está inactivo o si el vendor no tiene
link ACTIVE con la suscripción (o no está activo en el tenant).

### 2.3 `GET /chat/conversations` — mis conversaciones

Paginado, ordenado por **actividad más reciente** (`lastMessageAt` desc; las
conversaciones sin mensajes van al final). `search` opcional filtra por el
**otro participante** (nombre/apellido/email).

**Response 200:**

```json
{
    "data": [
        {
            "id": "clxconv01",
            "otherParticipant": { "id": "clxuser02", "firstName": "Ana", "lastName": "Gómez", "email": "ana@acme.com", "avatarUrl": null, "isActive": true },
            "lastMessage": {
                "id": "clxmsg09",
                "conversationId": "clxconv01",
                "senderId": "clxuser02",
                "content": "¿Viste el contrato nuevo?",
                "imageUrls": [],
                "createdAt": "2026-07-10T02:31:44.307Z"
            },
            "unreadCount": 3,
            "lastMessageAt": "2026-07-10T02:31:44.191Z",
            "createdAt": "2026-07-10T02:31:41.154Z"
        }
    ],
    "meta": { "total": 1, "page": 1, "limit": 20, "totalPages": 1 }
}
```

| Campo | Notas |
| ----- | ----- |
| `otherParticipant` | El otro actor, con `type: 'user' \| 'vendor'` (proyección segura — nunca incluye `passwordHash`; los vendors añaden `businessName`) |
| `lastMessage` | Último mensaje o `null` si aún no hay (incluye `senderType`) |
| `unreadCount` | Mensajes del otro posteriores a mi `lastReadAt` — es el badge de la lista |

### 2.4 `GET /chat/conversations/:id/messages` — historial

Paginado, **más recientes primero** por defecto (`order=desc`; el front los
renderiza invertidos). Solo participantes; si no lo eres → `404`.

**Response 200:**

```json
{
    "data": [
        {
            "id": "clxmsg09",
            "conversationId": "clxconv01",
            "senderId": "clxuser02",
            "content": "¿Viste el contrato nuevo?",
            "imageUrls": ["https://cdn.yosbal.com/yosbal/tenants/t1/users/u2/user-chat/2026-07-10/abc-foto.jpg"],
            "createdAt": "2026-07-10T02:31:44.307Z"
        }
    ],
    "meta": { "total": 1, "page": 1, "limit": 20, "totalPages": 1 }
}
```

> Patrón de scroll infinito: cargar `page=1` (los más nuevos), y al hacer
> scroll hacia arriba pedir `page=2`, `page=3`, …

### 2.5 `POST /chat/uploads/presign` — subir imágenes

Mismo flujo de presign S3 que el resto de la plataforma: pedir URLs firmadas,
`PUT` directo a S3, y usar las **keys** en el mensaje.

**Body:**

```json
{
    "files": [
        { "filename": "foto.jpg", "contentType": "image/jpeg", "size": 524288 }
    ]
}
```

| Regla | Valor |
| ----- | ----- |
| Archivos por request | 1..3 |
| Tipo | `image/*` |
| Namespace | `tenants/<tenantId>/users/<userId>/user-chat/...` — solo puedes adjuntar keys propias |

**Response 200:** `{ "files": [...] }` — por cada archivo
`{ filename, key, uploadUrl, method, headers, publicUrl, expiresIn }`.

Flujo completo: `presign` → `PUT uploadUrl` (header `Content-Type` + binario) →
enviar `imageKeys: [key]` en `message:send` (§3.4). El backend valida la
propiedad de las keys y persiste las URLs públicas en `message.imageUrls`.

### 2.6 Espejo REST para vendors — `/vendor/tenants/:subscriberId/chat/*`

Mismas operaciones y shapes, autenticadas con el **JWT de vendor**
(`VendorJwtAuthGuard`) y scoped a una empresa conectada; cada request valida
el link **ACTIVE** con ese `subscriberId` (mismo patrón que el vendor
dashboard):

| Ruta | Equivale a |
| ---- | ---------- |
| `GET /vendor/tenants/:subscriberId/chat/users` | §2.1 — pero devuelve **solo usuarios activos** del tenant (todos con `type: 'user'`; un vendor no chatea con otros vendors) |
| `POST /vendor/tenants/:subscriberId/chat/conversations` | §2.2 — body `{ userId }` únicamente (`vendorAccountId` → 400) |
| `GET /vendor/tenants/:subscriberId/chat/conversations` | §2.3 |
| `GET /vendor/tenants/:subscriberId/chat/conversations/:id/messages` | §2.4 |
| `POST /vendor/tenants/:subscriberId/chat/uploads/presign` | §2.5 — namespace S3 `vendors/<vendorAccountId>/...` (el del chat de IA de vendors) |

**Errores:** `403` si no hay link ACTIVE con esa empresa o la empresa no está
disponible · `404` si el vendor no está registrado/activo en el tenant.

---

## 3. WebSocket — namespace `/chat`

### 3.1 Conexión

```ts
import { io } from 'socket.io-client';

// Usuario del tenant:
const socket = io(`${API_URL}/chat`, {
  auth: { token: accessToken }, // JWT de tenant
});

// Vendor (JWT de vendor + la empresa en la que va a chatear):
const vendorSocket = io(`${API_URL}/chat`, {
  auth: { token: vendorAccessToken, subscriberId },
});
```

En el handshake el backend:

1. Verifica el JWT (`auth.token` o header `Authorization: Bearer`).
2. **Usuarios**: exige un token con tenant y que la suscripción esté activa
   (`TRIAL`/`ACTIVE`/`PAST_DUE`) → si no, desconecta.
3. **Vendors**: exige `auth.subscriberId`, que la cuenta vendor esté activa,
   el link con esa empresa **ACTIVE** y el vendor activo dentro del tenant →
   si no, desconecta.
4. Une el socket a sus rooms privadas y emite el snapshot de presencia (§3.6).

> Un token inválido produce un `disconnect` del servidor sin evento de error —
> el cliente debe tratar la desconexión inmediata como sesión inválida.

### 3.2 Resumen de eventos

**Cliente → servidor** (los marcados con ✔ responden por **ack**, el callback
del `emit`):

| Evento | Payload | Ack ✔ |
| ------ | ------- | ----- |
| `message:send` | `{ conversationId, content?, imageKeys? }` | ✔ `{ ok: true, message } \| { ok: false, error }` |
| `typing:start` / `typing:stop` | `{ conversationId }` | — |
| `messages:read` | `{ conversationId }` | ✔ `{ ok: true, conversationId, lastReadAt } \| { ok: false, error }` |

**Servidor → cliente:**

| Evento | Payload | Quién lo recibe |
| ------ | ------- | --------------- |
| `message:new` | `{ message }` | Ambos participantes (todos sus dispositivos) |
| `typing` | `{ conversationId, ...actor, isTyping }` | El otro participante |
| `messages:read` | `{ conversationId, ...actor, lastReadAt }` | El otro participante (confirmación de lectura) |
| `presence:snapshot` | `{ onlineUserIds: string[], onlineVendorIds: string[] }` | Solo el socket que se conecta |
| `presence:online` / `presence:offline` | `{ ...actor }` | Todo el tenant |
| `exception` | `{ message }` | El socket que envió un payload inválido |

Donde `...actor` identifica quién actúa, según su tipo:

```json
{ "type": "user",   "userId": "clxuser01" }
{ "type": "vendor", "vendorId": "clxvendacc01" }
```

> **Compatibilidad**: los eventos de usuarios conservan el campo `userId` de
> siempre (con el `type` añadido); cuando el actor es un **vendor** el campo
> es `vendorId` — no fuerces `userId` como no-nulo en el cliente.

Shape de `message` (idéntico al REST §2.4):

```json
{
    "id": "clxmsg10",
    "conversationId": "clxconv01",
    "senderId": "clxuser01",
    "senderType": "user",
    "content": "hola",
    "imageUrls": [],
    "createdAt": "2026-07-10T02:31:44.307Z"
}
```

### 3.3 Enviar mensajes — `message:send`

Los mensajes se envían **por el socket** (no hay `POST` REST de mensajes): el
ack devuelve el mensaje ya persistido (con `id` y `createdAt` del servidor)
para reconciliar la UI optimista.

```ts
socket.emit(
  'message:send',
  { conversationId, content: 'hola' },
  (ack) => {
    if (ack.ok) {
      // ack.message = mensaje persistido → reemplaza el mensaje optimista
    } else {
      // ack.error = "Conversation ... not found", "A message needs text or at least one image", ...
    }
  },
);
```

Reglas: `content` máx. 4000 chars; debe venir `content` (no vacío) **o** al
menos una `imageKey` (máx. 3, del presign §2.5). Enviar a una conversación
ajena devuelve `{ ok: false, error }` — nunca tumba el socket.

### 3.4 Recibir mensajes — `message:new`

```ts
socket.on('message:new', ({ message }) => {
  // 1) Si la conversación está abierta: append + emitir messages:read (§3.5)
  // 2) Si no: incrementar el badge local (unreadCount) de esa conversación
  // Nota: también llega a los demás dispositivos del EMISOR — ignorar si
  // message.senderId === miUserId y ya lo pintaste por el ack.
});
```

### 3.5 Lecturas — `messages:read`

Marcar leído al abrir la conversación (y al recibir `message:new` con la
conversación abierta):

```ts
socket.emit('messages:read', { conversationId }, (ack) => {
  // ack = { ok: true, conversationId, lastReadAt } → badge local a 0
});

// El otro participante recibe la confirmación (para pintar el "visto"):
socket.on('messages:read', ({ conversationId, userId, lastReadAt }) => {
  // Todo mensaje mío con createdAt <= lastReadAt está leído por `userId`
});
```

No hay endpoint REST de marcado: mientras lees, el socket está conectado.
`unreadCount` autoritativo siempre disponible en `GET /chat/conversations`.

### 3.6 Presencia

Al conectar, el socket recibe **su snapshot** y el resto del tenant se entera
de los cambios:

```ts
socket.on('presence:snapshot', ({ onlineUserIds, onlineVendorIds }) => {
  // Estado inicial: usuarios y vendors en línea del tenant
});
socket.on('presence:online', (change) => {
  // change = { type: 'user', userId } | { type: 'vendor', vendorId }
});
socket.on('presence:offline', (change) => { /* quitar del Set según type */ });
```

- `presence:online` se emite solo con el **primer** socket del actor;
  `presence:offline` solo cuando se cierra el **último** (multi-pestaña no
  parpadea).
- La presencia es **por tenant**: nunca ves usuarios de otra empresa. Los
  vendors conectados a la empresa aparecen en `onlineVendorIds`.

### 3.7 Typing

```ts
// Emisor: al teclear (con debounce) y al parar/enviar
socket.emit('typing:start', { conversationId });
socket.emit('typing:stop', { conversationId });

// Receptor (el actor llega como userId o vendorId según su type):
socket.on('typing', ({ conversationId, type, userId, vendorId, isTyping }) => {
  // Mostrar/ocultar "Ana está escribiendo…" (recomendado: timeout local de
  // ~5 s por si el typing:stop se pierde)
});
```

Best-effort: no se persiste y los fallos se descartan en silencio.

---

## 4. Diagrama de secuencia — mensaje con lectura

```
Usuario A (socket)            Backend                    Usuario B (socket)
  │  message:send {conv, txt}   │                              │
  │────────────────────────────►│ persiste + lastMessageAt     │
  │  ◄── ack {ok, message} ─────│                              │
  │                             │── message:new {message} ────►│  (badge +1)
  │                             │                              │  abre la conversación
  │                             │◄──── messages:read {conv} ───│
  │                             │ lastReadAt = now             │
  │◄─ messages:read {userId,    │──── ack {ok, lastReadAt} ───►│  (badge 0)
  │      lastReadAt} ("visto")  │                              │
```

---

## 5. Ejemplo Next.js completo

```ts
import { io, Socket } from 'socket.io-client';

// ── Conexión ────────────────────────────────────────────────────────────
const socket: Socket = io(`${API_URL}/chat`, { auth: { token: accessToken } });

socket.on('presence:snapshot', ({ onlineUserIds }) => setOnline(new Set(onlineUserIds)));
socket.on('presence:online', ({ userId }) => addOnline(userId));
socket.on('presence:offline', ({ userId }) => removeOnline(userId));
socket.on('message:new', ({ message }) => upsertMessage(message));
socket.on('typing', ({ conversationId, userId, isTyping }) => setTyping(conversationId, userId, isTyping));
socket.on('messages:read', ({ conversationId, lastReadAt }) => markSeen(conversationId, lastReadAt));

// ── Abrir un chat desde el directorio ───────────────────────────────────
const users = await fetch(`${API_URL}/chat/users?search=ana`, {
  headers: { Authorization: `Bearer ${accessToken}` },
}).then((r) => r.json());

const conversation = await fetch(`${API_URL}/chat/conversations`, {
  method: 'POST',
  headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${accessToken}` },
  body: JSON.stringify({ userId: users.data[0].id }),
}).then((r) => r.json());

// ── Historial (más nuevos primero → invertir al render) ─────────────────
const history = await fetch(
  `${API_URL}/chat/conversations/${conversation.id}/messages?page=1&limit=30`,
  { headers: { Authorization: `Bearer ${accessToken}` } },
).then((r) => r.json());

// ── Enviar texto ─────────────────────────────────────────────────────────
socket.emit('message:send', { conversationId: conversation.id, content: 'hola' }, (ack) => {
  if (ack.ok) upsertMessage(ack.message);
  else toast.error(ack.error);
});

// ── Enviar una imagen (presign → PUT S3 → imageKeys) ────────────────────
const presign = await fetch(`${API_URL}/chat/uploads/presign`, {
  method: 'POST',
  headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${accessToken}` },
  body: JSON.stringify({ files: [{ filename: file.name, contentType: file.type, size: file.size }] }),
}).then((r) => r.json());

const upload = presign.files[0];
await fetch(upload.uploadUrl, { method: 'PUT', headers: upload.headers, body: file });

socket.emit(
  'message:send',
  { conversationId: conversation.id, content: 'te mando la foto', imageKeys: [upload.key] },
  (ack) => ack.ok && upsertMessage(ack.message),
);

// ── Marcar leído al abrir/enfocar la conversación ───────────────────────
socket.emit('messages:read', { conversationId: conversation.id }, () => resetBadge(conversation.id));
```

---

## 6. Ejemplo Flutter (Dart)

Dependencias (`pubspec.yaml`):

```yaml
dependencies:
    socket_io_client: ^2.0.3 # compatible con Socket.IO v4 del backend
    http: ^1.2.0
```

> **Importante:** conectar con `transports: ['websocket']` — el transporte
> `polling` por defecto no lleva bien los headers/cookies en móvil.

### 6.1 Conexión y listeners

```dart
import 'package:socket_io_client/socket_io_client.dart' as io;

late io.Socket socket;

void connectChat(String apiUrl, String accessToken) {
  socket = io.io(
    '$apiUrl/chat', // namespace /chat
    io.OptionBuilder()
        .setTransports(['websocket'])
        .setAuth({'token': accessToken})
        .disableReconnection() // gestiona la reconexión según tu app
        .build(),
  );

  socket.onConnect((_) => debugPrint('chat conectado'));

  // Token inválido / vendor / suscripción suspendida → el servidor desconecta
  socket.onDisconnect((reason) {
    if (reason == 'io server disconnect') {
      // sesión inválida: refrescar token y reconectar, o mandar al login
    }
  });

  socket.on('presence:snapshot', (data) {
    final onlineUsers = Set<String>.from(data['onlineUserIds'] as List);
    final onlineVendors = Set<String>.from(data['onlineVendorIds'] as List);
    // estado inicial de presencia del tenant
  });
  // El actor llega como userId o vendorId según data['type'] — no asumas
  // que userId siempre existe.
  socket.on('presence:online', (data) => addOnline(
      data['type'] as String, (data['userId'] ?? data['vendorId']) as String));
  socket.on('presence:offline', (data) => removeOnline(
      data['type'] as String, (data['userId'] ?? data['vendorId']) as String));

  socket.on('message:new', (data) {
    final message = data['message'] as Map<String, dynamic>;
    // conversación abierta → append + marcar leído (§6.3)
    // si no → incrementar el badge local de esa conversación
  });

  socket.on('typing', (data) {
    // data = { conversationId, userId, isTyping }
  });

  socket.on('messages:read', (data) {
    // data = { conversationId, userId, lastReadAt } → pintar "visto"
  });

  socket.on('exception', (data) {
    // payload inválido: data = { message }
  });
}
```

### 6.2 Enviar mensajes (ack con `emitWithAck`)

```dart
void sendMessage(String conversationId, String content, {List<String>? imageKeys}) {
  socket.emitWithAck(
    'message:send',
    {
      'conversationId': conversationId,
      'content': content,
      if (imageKeys != null && imageKeys.isNotEmpty) 'imageKeys': imageKeys,
    },
    ack: (dynamic ack) {
      final map = ack as Map<String, dynamic>;
      if (map['ok'] == true) {
        final message = map['message'] as Map<String, dynamic>;
        // reemplazar el mensaje optimista por el persistido (id/createdAt reales)
      } else {
        // map['error'] — mostrar toast
      }
    },
  );
}
```

### 6.3 Lecturas y typing

```dart
void markRead(String conversationId) {
  socket.emitWithAck('messages:read', {'conversationId': conversationId},
      ack: (dynamic ack) {
    // { ok: true, conversationId, lastReadAt } → badge local a 0
  });
}

// Con debounce (~300 ms) al teclear y stop al enviar/perder foco:
void setTyping(String conversationId, bool isTyping) {
  socket.emit(isTyping ? 'typing:start' : 'typing:stop', {
    'conversationId': conversationId,
  });
}
```

### 6.4 REST + subida de imagen

```dart
import 'dart:convert';
import 'package:http/http.dart' as http;

Map<String, String> authHeaders(String token) => {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };

// Directorio de usuarios y conversaciones
Future<List<dynamic>> fetchChatUsers(String apiUrl, String token, {String? search}) async {
  final res = await http.get(
    Uri.parse('$apiUrl/chat/users${search != null ? '?search=$search' : ''}'),
    headers: authHeaders(token),
  );
  return (jsonDecode(res.body) as Map<String, dynamic>)['data'] as List<dynamic>;
}

Future<Map<String, dynamic>> openConversation(String apiUrl, String token, String userId) async {
  final res = await http.post(
    Uri.parse('$apiUrl/chat/conversations'),
    headers: authHeaders(token),
    body: jsonEncode({'userId': userId}),
  );
  return jsonDecode(res.body) as Map<String, dynamic>;
}

// Historial paginado (más nuevos primero → invertir en el ListView)
Future<List<dynamic>> fetchMessages(String apiUrl, String token, String conversationId, int page) async {
  final res = await http.get(
    Uri.parse('$apiUrl/chat/conversations/$conversationId/messages?page=$page&limit=30'),
    headers: authHeaders(token),
  );
  return (jsonDecode(res.body) as Map<String, dynamic>)['data'] as List<dynamic>;
}

// Imagen: presign → PUT a S3 → devolver la key para message:send
Future<String> uploadChatImage(String apiUrl, String token, XFile file) async {
  final bytes = await file.readAsBytes();

  final presignRes = await http.post(
    Uri.parse('$apiUrl/chat/uploads/presign'),
    headers: authHeaders(token),
    body: jsonEncode({
      'files': [
        {'filename': file.name, 'contentType': file.mimeType ?? 'image/jpeg', 'size': bytes.length}
      ]
    }),
  );
  final upload =
      ((jsonDecode(presignRes.body) as Map<String, dynamic>)['files'] as List).first
          as Map<String, dynamic>;

  // PUT directo a S3 con los headers EXACTOS del presign (firma inválida si cambian)
  final putRes = await http.put(
    Uri.parse(upload['uploadUrl'] as String),
    headers: Map<String, String>.from(upload['headers'] as Map),
    body: bytes,
  );
  if (putRes.statusCode != 200) throw Exception('Fallo la subida a S3');

  return upload['key'] as String; // → sendMessage(..., imageKeys: [key])
}
```

> **Tip UI (patrón WhatsApp):** en el `ListView` invertido (`reverse: true`)
> los mensajes de `fetchMessages` se insertan tal cual (ya vienen más nuevos
> primero) y los de `message:new` se insertan en el índice 0. El "visto" de un
> mensaje propio es `createdAt <= lastReadAt` del último `messages:read`
> recibido.

---

## 7. Errores y casos límite

| Situación | Comportamiento |
| --------- | -------------- |
| Handshake sin token / token inválido | El servidor desconecta el socket de inmediato |
| Handshake de vendor sin `auth.subscriberId`, sin link ACTIVE con esa empresa, o con cuenta vendor suspendida | Desconexión inmediata |
| Suscripción de la empresa suspendida | Desconexión en el handshake (y `403` en REST) |
| Vendor intenta abrir chat con otro vendor | `400` (REST) |
| Payload WS inválido (falla la validación) | Evento `exception` `{ message }` al socket; la conexión sigue viva |
| `message:send` / `messages:read` sobre conversación ajena o inexistente | Ack `{ ok: false, error: "Conversation ... not found" }` |
| Mensaje sin texto ni imágenes | Ack `{ ok: false, error: "A message needs text or at least one image" }` |
| `imageKeys` de otro usuario | Ack `{ ok: false, error: "... do not belong to your namespace ..." }` |
| REST sobre conversación ajena | `404` (nunca se revela que existe) |

## 8. Notas de operación

- **Instancia única:** la presencia y las rooms de Socket.IO viven en memoria
  del proceso. Para escalar horizontalmente (2+ instancias del API) hay que
  añadir `@socket.io/redis-adapter` y mover el registro de presencia a Redis.
- El chat de usuarios es **independiente** del chat de IA (`/ai/*`,
  `AI-ASSISTANT-API-GUIDE.md`) y de las notificaciones en tiempo real
  (namespace `/notifications`, §8 de `VENDOR-ONBOARDING-GUIDE.md`) — son tres
  canales Socket.IO distintos; una app puede mantener `/chat` y
  `/notifications` conectados a la vez.
