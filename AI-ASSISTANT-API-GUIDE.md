# Asistente IA de Mantenimiento — Guía de integración (Flutter)

> API del chat con IA experto en mantenimiento multifamiliar (spec: `chat-ia-mantenimiento-spec.md`, Fases 1–2: texto + imágenes).
> Swagger interactivo: `GET /api/docs` (los endpoints están bajo los tags **ai-assistant** y **vendor**).

- **Base URL (dev):** `http://localhost:3005` (según `PORT` del backend)
- **Formato:** JSON en request/response, salvo el envío de mensajes que responde **SSE** (`text/event-stream`).
- **Idioma:** el asistente responde en el idioma en que el usuario escribe (español o inglés).

---

## 1. Autenticación — dos familias de rutas

Hay dos identidades en la plataforma y cada una tiene su propio set de rutas del chat. **El contrato (bodies, respuestas, SSE) es idéntico**; solo cambian el prefijo y el token.

| Quién | Token | Prefijo de rutas |
|---|---|---|
| Usuario de la app (owner o usuario del tenant) | `accessToken` de `POST /auth/login` | `/ai/conversations` |
| Vendor | `accessToken` de `POST /vendor/auth/login` | `/vendor/ai/conversations` |

Header en todas las llamadas:

```
Authorization: Bearer <accessToken>
```

⚠️ **No cruzar tokens**: un token de vendor contra `/ai/...` da `401 Invalid token payload`, y un token de usuario contra `/vendor/ai/...` da `401 Invalid vendor token`.

---

## 2. Objetos

### Conversation

```json
{
  "id": "cmcx8q2ab0001u7k9fj3h2m4p",
  "userId": "cm8f...",            // en rutas vendor el campo es "vendorAccountId"
  "title": "¿Qué pintura uso para un baño con humedad?",  // null hasta el primer mensaje (se autogenera, máx 80 chars)
  "createdAt": "2026-07-09T14:03:22.000Z",
  "updatedAt": "2026-07-09T14:05:10.000Z"
}
```

En el listado cada conversación incluye además `"_count": { "messages": 7 }`.

### Message

```json
{
  "id": "cmcx8r9zt0003u7k9d2n8e6wq",
  "conversationId": "cmcx8q2ab0001u7k9fj3h2m4p",
  "role": "USER",                // "USER" | "ASSISTANT"
  "content": "texto del mensaje (Markdown en las respuestas del asistente)",
  "imageUrls": ["https://bucket.s3.us-east-1.amazonaws.com/uploads/.../foto.jpg"],  // imágenes adjuntas (solo USER; [] si no hay)
  "provider": "openai",          // solo en ASSISTANT: openai | minimax | anthropic
  "model": "gpt-4o-2024-08-06",  // solo en ASSISTANT
  "tokensInput": 812,            // solo en ASSISTANT (puede ser null)
  "tokensOutput": 344,           // solo en ASSISTANT (puede ser null)
  "createdAt": "2026-07-09T14:05:02.000Z"
}
```

> Las respuestas del asistente vienen en **Markdown** (pasos numerados, listas, tablas) — renderizar con `flutter_markdown`.

### Respuesta paginada (listados)

```json
{
  "data": [ ... ],
  "meta": { "total": 42, "page": 1, "limit": 20, "totalPages": 3 }
}
```

---

## 3. Endpoints

Todas las rutas existen en las dos variantes; se documenta la de usuario (`/ai/...`) — para vendor solo cambia el prefijo a `/vendor/ai/...`.

### 3.1 Crear conversación

```
POST /ai/conversations
```

Body (todos los campos opcionales):

```json
{ "title": "Resurfacing tina unidad 204" }
```

- `title`: string, máx 120 chars. Si se omite, el título se autogenera con el primer mensaje.

**201** → objeto `Conversation`.

### 3.2 Listar conversaciones

```
GET /ai/conversations?page=1&limit=20&search=pintura&sortBy=updatedAt&order=desc
```

| Query | Default | Notas |
|---|---|---|
| `page` | 1 | |
| `limit` | 20 | máx 100 |
| `search` | — | busca en `title` (case-insensitive) |
| `sortBy` | `updatedAt` | permitidos: `title`, `createdAt`, `updatedAt` |
| `order` | `desc` | `asc` \| `desc` |

**200** → paginado de `Conversation` (con `_count.messages`). Solo devuelve conversaciones del usuario autenticado.

### 3.3 Historial de mensajes

```
GET /ai/conversations/:id/messages?page=1&limit=50&order=asc
```

- `order=asc` → cronológico (recomendado para pintar el chat); el default es `desc` (más recientes primero, útil para lazy-load hacia arriba).

**200** → paginado de `Message`.
**404** → la conversación no existe o no pertenece al usuario.

### 3.4 Subir imágenes — presigned URLs S3

Para adjuntar fotos (daños, superficies, instalaciones) primero se suben **directo a S3**; el backend nunca recibe los bytes.

```
POST /ai/uploads/presign          (vendor: POST /vendor/ai/uploads/presign)
```

Body:

```json
{
  "files": [
    { "filename": "grieta-pared.jpg", "contentType": "image/jpeg", "size": 812345 }
  ]
}
```

- `files`: 1–3 archivos. `contentType` debe ser `image/*` (usar **JPEG, PNG, GIF o WebP** — otros tipos se rechazan al enviar el mensaje). `size` es opcional pero se valida contra el máximo (default 10 MB).

**200:**

```json
{
  "files": [
    {
      "filename": "grieta-pared.jpg",
      "key": "uploads/tenants/t1/users/u1/ai-chat/2026-07-09/abc123-grieta-pared.jpg",
      "uploadUrl": "https://bucket.s3.amazonaws.com/...&X-Amz-Signature=...",
      "method": "PUT",
      "headers": { "Content-Type": "image/jpeg" },
      "publicUrl": "https://bucket.s3.us-east-1.amazonaws.com/uploads/.../abc123-grieta-pared.jpg",
      "expiresIn": 900
    }
  ]
}
```

Luego el cliente hace el upload (los `headers` devueltos son obligatorios o la firma falla):

```dart
await http.put(Uri.parse(file.uploadUrl), headers: file.headers, body: imageBytes);
```

Recomendación (spec §10): comprimir antes de subir con `flutter_image_compress`, lado mayor ~1568 px (una imagen ≈ 1.600 tokens).

Guardar el `key` (se envía en el mensaje) y el `publicUrl` (para previsualizar la burbuja).

### 3.5 Enviar mensaje (streaming SSE) ⭐

```
POST /ai/conversations/:id/messages
Content-Type: application/json
Accept: text/event-stream
```

Body:

```json
{
  "content": "Diagnostica esta grieta y dime cómo repararla",
  "imageKeys": ["uploads/tenants/t1/users/u1/ai-chat/2026-07-09/abc123-grieta-pared.jpg"]
}
```

- `content`: string requerido, 1–4000 caracteres.
- `imageKeys`: opcional, máx 3 — los `key` devueltos por el presign (§3.4), **ya subidos a S3**. Deben pertenecer al namespace del usuario autenticado; keys ajenos → 400.

El backend descarga las imágenes de S3, las envía al modelo de visión junto con el texto, y persiste el mensaje con sus `imageUrls` públicos.

La respuesta es un stream **Server-Sent Events** (HTTP 200, `Content-Type: text/event-stream`). Ver §4.

Antes de abrir el stream el backend puede rechazar con error JSON normal (400/401/404/429/503 — ver §5). Una vez iniciado el stream, los fallos llegan como evento `error` dentro del stream.

Notas de visión:
- Solo el **mensaje actual** lleva sus imágenes al modelo; en los turnos siguientes el asistente conserva el texto de la conversación pero no vuelve a "ver" las fotos anteriores (re-enviarlas multiplicaría el costo en tokens). Si el usuario quiere seguir sobre una foto, que la adjunte de nuevo.
- Si el proveedor activo no soporta visión (p. ej. MiniMax con modelo de texto), el envío con imágenes devuelve `400 The active AI provider ("minimax") does not support image input`. OpenAI (default) sí soporta visión.

### 3.6 Eliminar conversación

```
DELETE /ai/conversations/:id
```

**200** → la `Conversation` eliminada (sus mensajes se borran en cascada).
**404** → no existe o no es del usuario.

---

## 4. Protocolo SSE del chat

El stream emite tres tipos de evento:

| Evento | Payload (`data`) | Cuándo |
|---|---|---|
| `chunk` | `{ "text": "delta de texto" }` | Muchas veces — cada fragmento de la respuesta. Concatenarlos en orden forma el mensaje completo. |
| `done` | ver abajo | Una vez, al final. El mensaje ya quedó persistido; después de esto el stream se cierra. |
| `error` | `{ "message": "..." }` | Si el LLM falla a mitad del stream. Descartar lo acumulado o marcarlo como incompleto. El stream se cierra. |

Payload del `done`:

```json
{
  "conversationId": "cmcx8q2ab0001u7k9fj3h2m4p",
  "userMessageId": "cmcx8r9zt0002u7k9...",
  "assistantMessageId": "cmcx8r9zt0003u7k9...",
  "model": "gpt-4o-2024-08-06",
  "stopReason": "stop",
  "tokensInput": 812,
  "tokensOutput": 344
}
```

Formato crudo en el wire (frames separados por línea en blanco):

```
event: chunk
data: {"text":"Para tratar el moho"}

event: chunk
data: {"text":" primero ventila el área..."}

event: done
data: {"conversationId":"...","assistantMessageId":"...","tokensOutput":344,...}
```

### Consumo desde Flutter (paquete `http`)

Los clientes SSE típicos solo soportan GET; como este stream es **POST con body**, usar `http.Client.send` con `StreamedResponse`:

```dart
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

Stream<({String event, Map<String, dynamic> data})> sendChatMessage({
  required String baseUrl,
  required String token,
  required String conversationId,
  required String content,
  bool isVendor = false,
}) async* {
  final prefix = isVendor ? '/vendor/ai' : '/ai';
  final request = http.Request(
    'POST',
    Uri.parse('$baseUrl$prefix/conversations/$conversationId/messages'),
  )
    ..headers.addAll({
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
      'Accept': 'text/event-stream',
    })
    ..body = jsonEncode({'content': content});

  final response = await http.Client().send(request);

  if (response.statusCode != 200) {
    // Error previo al stream (401/404/429/503): el body es JSON normal.
    final body = await response.stream.bytesToString();
    throw Exception('HTTP ${response.statusCode}: $body');
  }

  var buffer = '';
  await for (final chunk in response.stream.transform(utf8.decoder)) {
    buffer += chunk;
    // Un frame SSE termina en línea en blanco.
    while (buffer.contains('\n\n')) {
      final idx = buffer.indexOf('\n\n');
      final frame = buffer.substring(0, idx);
      buffer = buffer.substring(idx + 2);

      String event = 'message';
      String data = '';
      for (final line in frame.split('\n')) {
        if (line.startsWith('event: ')) event = line.substring(7);
        if (line.startsWith('data: ')) data = line.substring(6);
      }
      if (data.isEmpty) continue;
      yield (event: event, data: jsonDecode(data) as Map<String, dynamic>);
    }
  }
}
```

Uso en la UI:

```dart
final assistantBuffer = StringBuffer();
await for (final e in sendChatMessage(...)) {
  switch (e.event) {
    case 'chunk':
      assistantBuffer.write(e.data['text'] as String);
      // setState / notifier → repintar la burbuja "escribiendo…"
    case 'done':
      // Persistido en backend; guardar ids si se necesitan.
    case 'error':
      // Mostrar estado de error + botón reintentar.
  }
}
```

Recomendaciones UX (según el spec §10):
- Mostrar indicador "escribiendo…" desde que se envía hasta el primer `chunk`.
- Deshabilitar el input mientras hay un stream abierto (una respuesta a la vez por conversación).
- Si el usuario navega fuera, se puede cerrar el socket: el backend igual completa y persiste la respuesta; al volver, recargar con `GET .../messages`.

---

## 5. Errores

Formato general de error (filtro global del backend):

```json
{ "statusCode": 429, "message": "Daily AI message limit reached (50 per day)", "error": "Too Many Requests" }
```

| Código | Cuándo | Qué hacer en la UI |
|---|---|---|
| **400** | Body inválido (content vacío, >4000 chars, campos extra); >3 imágenes; key de otro usuario o inexistente en S3; tipo de imagen no soportado; proveedor sin visión | Validar antes de enviar; verificar que el PUT a S3 terminó antes de mandar el mensaje |
| **401** | Token ausente/expirado/de la familia equivocada | Refrescar sesión o re-login |
| **403** | Cuenta vendor no activa; o token sin contexto de tenant | Mensaje de cuenta inactiva |
| **404** | Conversación inexistente o de otro usuario | Sacar de la lista local |
| **429** | Límite diario de mensajes alcanzado (default 50/día por usuario, UTC) — también puede venir del rate-limit global (100 req/15 min) | Mostrar "límite diario alcanzado, intenta mañana" |
| **503** | El proveedor de IA no está configurado en el servidor | Mensaje "asistente no disponible" |

En el **stream ya iniciado** los errores no llegan como HTTP status sino como evento `error` (§4).

---

## 6. Límites y comportamiento (configurables en el backend)

| Regla | Valor default |
|---|---|
| Mensajes por usuario por día (UTC) | 50 (`AI_MAX_MESSAGES_PER_DAY`) |
| Largo máximo del mensaje | 4000 caracteres |
| Imágenes por mensaje | 3 (JPEG/PNG/GIF/WebP) |
| Tamaño máximo por imagen | 10 MB (`AWS_S3_MAX_FILE_SIZE`) — comprimir a ~1568 px lado mayor |
| Vigencia del presigned URL | 900 s (`AWS_S3_PRESIGN_TTL`) |
| Título máximo (manual) | 120 caracteres |
| Contexto enviado al modelo | últimos 12 mensajes (`AI_HISTORY_WINDOW`) — el asistente "olvida" lo anterior |
| Largo máximo de la respuesta | 8192 tokens (`AI_MAX_OUTPUT_TOKENS`) |
| Proveedor por defecto | OpenAI (`AI_DEFAULT_PROVIDER`; alternativas: minimax, anthropic) |

Notas:
- El título de la conversación se autogenera con los primeros 80 caracteres del primer mensaje si no se envió uno manual — refrescar el listado después del primer `done`.
- `provider`/`model`/`tokens*` en los mensajes ASSISTANT son informativos; la app no elige el modelo (eso llega en una fase posterior).
- Las notas de voz (audio + transcripción) vienen en la fase 4 del spec.
