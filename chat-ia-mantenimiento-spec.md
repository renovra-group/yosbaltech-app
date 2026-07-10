# Asistente IA de Mantenimiento — Especificación Técnica

> Chat con inteligencia artificial integrado en la app, especializado en mantenimiento de apartamentos multifamiliares: reparación, pintura, limpieza, resurfacing, electricidad y mantenimiento general. Soporta análisis de imágenes y consultas sobre información propia de la app.

---

## 1. Objetivo

Implementar un asistente conversacional dentro de la aplicación que:

1. **Responda preguntas técnicas** sobre procesos de mantenimiento multifamiliar (pintura, reparaciones, limpieza, resurfacing, electricidad, plomería, HVAC, etc.).
2. **Analice imágenes** enviadas por el usuario (fotos de daños, superficies, instalaciones) y dé diagnóstico + recomendaciones del proceso correcto.
3. **Consulte información interna de la app** (servicios, órdenes de trabajo, propiedades, precios, políticas) para responder preguntas del usuario sobre su propia operación.
4. **Guíe paso a paso** un proceso específico (ej. "cómo hacer resurfacing de una tina", "preparación de superficie antes de pintar").
5. **Acepte notas de voz** (audio) que se transcriben automáticamente y se procesan como texto — ideal para técnicos en campo con las manos ocupadas.
6. **Sea agnóstico al proveedor de IA**: poder usar Claude, OpenAI (GPT), Google (Gemini) u otros modelos, configurables por tenant o globalmente, sin cambiar el código de negocio.

---

## 2. Casos de uso principales

| # | Caso de uso | Ejemplo |
|---|-------------|---------|
| 1 | Consulta técnica general | "¿Qué tipo de pintura uso para un baño con humedad?" |
| 2 | Diagnóstico por imagen | Foto de pared con grietas → identifica tipo de grieta, causa probable, proceso de reparación y materiales |
| 3 | Guía de proceso paso a paso | "Guíame en el resurfacing de una bañera de fibra de vidrio" |
| 4 | Consulta sobre datos de la app | "¿Cuántas órdenes de pintura tengo pendientes esta semana?" |
| 5 | Estimación de materiales | Foto o medidas de un apartamento → cantidad de pintura, tiempo estimado |
| 6 | Seguridad y normativa | "¿Qué precauciones de seguridad eléctrica debo tomar en un panel viejo?" |

---

## 3. Arquitectura general

```
┌──────────────────┐
│  App Flutter      │
│  (Chat UI)        │
│  - texto          │
│  - imágenes       │
│  - notas de voz   │
└───────┬──────────┘
        │ HTTPS (JWT)
┌───────▼──────────────────────────────────┐
│  Backend NestJS                           │
│  Módulo: ai-assistant                     │
│  ├─ ChatController (REST/SSE)             │
│  ├─ ChatService (orquestación)            │
│  ├─ LlmProviderService (abstracción)      │◄── capa multi-modelo
│  │   ├─ AnthropicAdapter                  │
│  │   ├─ OpenAiAdapter                     │
│  │   ├─ GeminiAdapter                     │
│  │   └─ (OpenRouter / Ollama opcional)    │
│  ├─ TranscriptionService (audio → texto)  │
│  ├─ ContextService (RAG + datos app)      │
│  ├─ MediaService (S3 presigned img/audio) │
│  └─ ConversationRepository (Prisma)       │
└───────┬───────────────┬──────────────────┘
        │               │
┌───────▼────────┐ ┌────▼──────────────┐
│ Proveedor LLM   │ │ PostgreSQL         │
│ Claude / GPT /  │ │ + pgvector (RAG)   │
│ Gemini / otro   │ │ + datos del tenant │
└────────────────┘ └───────────────────┘
```

### Componentes

- **Frontend (Flutter):** pantalla de chat con soporte de texto, adjuntar imágenes (cámara/galería), **grabación de notas de voz**, streaming de respuesta, historial de conversaciones.
- **Backend (NestJS):** módulo `ai-assistant` que orquesta el LLM, inyecta contexto de la app, gestiona conversaciones y controla costos/límites.
- **Capa multi-proveedor (LlmProviderService):** interfaz única (`chat()`, `chatStream()`, `supportsVision`, `supportsTools`) con adaptadores por proveedor. El modelo se configura por variable de entorno, por tenant, o el usuario lo elige en la UI.
- **Transcripción de audio (TranscriptionService):** convierte notas de voz a texto antes de enviarlas al LLM (OpenAI Whisper API, Deepgram o Groq Whisper).
- **LLM por defecto:** Claude (`claude-sonnet-4-6` por balance costo/calidad; `claude-haiku-4-5` para consultas simples). Alternativas: GPT-4o/4.1, Gemini 2.5 Flash/Pro.
- **RAG (base de conocimiento):** PostgreSQL + extensión `pgvector` para embeddings de la documentación de la app y guías técnicas propias.
- **Almacenamiento de imágenes:** AWS S3 con presigned URLs (mismo patrón ya usado en el proyecto).

---

## 4. Modelo de datos (Prisma)

```prisma
model Conversation {
  id        String   @id @default(uuid())
  userId    String
  tenantId  String
  title     String?           // autogenerado del primer mensaje
  createdAt DateTime @default(now())
  updatedAt DateTime @updatedAt
  messages  Message[]
}

model Message {
  id             String   @id @default(uuid())
  conversationId String
  role           MessageRole   // USER | ASSISTANT
  content        String        @db.Text  // texto o transcripción del audio
  imageUrls      String[]      // URLs S3 de imágenes adjuntas
  audioUrl       String?       // URL S3 de la nota de voz original
  transcription  String?       @db.Text  // transcripción cruda del audio
  provider       String?       // "anthropic" | "openai" | "gemini" | ...
  model          String?       // modelo usado en la respuesta
  tokensInput    Int?
  tokensOutput   Int?
  createdAt      DateTime @default(now())
  conversation   Conversation @relation(fields: [conversationId], references: [id])
}

model KnowledgeChunk {
  id        String                      @id @default(uuid())
  tenantId  String?                     // null = conocimiento global
  source    String                      // "app_docs", "guia_pintura", "faq", etc.
  content   String                      @db.Text
  embedding Unsupported("vector(1024)") // pgvector
  metadata  Json?
  createdAt DateTime @default(now())
}

enum MessageRole {
  USER
  ASSISTANT
}
```

---

## 5. Flujo de un mensaje

1. **Usuario envía mensaje** (texto, imágenes y/o nota de voz) desde Flutter.
2. Si hay imágenes o audio → Flutter sube directo a S3 vía **presigned URL** y envía las URLs al backend.
3. Backend `ChatService`:
   1. Valida JWT, tenant y **rate limit** (ej. 50 mensajes/día por usuario).
   2. **Si hay audio** → `TranscriptionService` descarga el archivo de S3 y lo transcribe (Whisper/Deepgram); la transcripción se usa como texto del mensaje y se guarda en `transcription`.
   3. Resuelve el **proveedor/modelo activo** (config global → override por tenant → selección del usuario en la UI).
   4. Recupera historial de la conversación (últimos N mensajes).
   5. **ContextService**:
      - Genera embedding de la pregunta → busca chunks relevantes en `KnowledgeChunk` (top 5, similitud coseno).
      - Si la pregunta refiere a datos de la app ("mis órdenes", "mis propiedades") → usa **tool use** de Claude para consultar los servicios internos.
   6. Descarga las imágenes de S3 y las convierte a base64 (o usa URL si el modelo lo soporta).
   7. Arma el prompt: `system prompt` + chunks RAG + historial + mensaje del usuario + imágenes.
4. **`LlmProviderService.chatStream()` llama al proveedor configurado** con streaming (SSE) → respuesta se transmite en vivo al Flutter.
5. Guarda mensaje del usuario (con `audioUrl`/`transcription` si aplica) y respuesta en BD con `provider`, `model` y conteo de tokens.

---

## 6. System Prompt (borrador)

```
Eres el asistente experto de mantenimiento de [NOMBRE_APP], especializado en
mantenimiento de apartamentos multifamiliares en Estados Unidos.

Áreas de expertise:
- Pintura interior/exterior: preparación de superficies, tipos de pintura,
  primers, acabados, VOC, técnicas de aplicación.
- Reparaciones generales: drywall, puertas, ventanas, pisos, gabinetes.
- Resurfacing: tinas, lavamanos, encimeras, azulejos (fibra de vidrio,
  porcelana, cultured marble).
- Limpieza: make-ready/turnover, limpieza profunda, tratamiento de moho.
- Electricidad: diagnóstico básico, seguridad, cuándo requerir electricista
  licenciado (NEC).
- Plomería básica, HVAC básico.

Reglas:
1. Responde en el idioma del usuario (español o inglés).
2. Si recibes una imagen, describe lo que observas, diagnostica el problema
   y recomienda el proceso de reparación con materiales y pasos.
3. SIEMPRE incluye advertencias de seguridad cuando aplique (electricidad,
   químicos, alturas, asbesto/plomo en edificios pre-1978 — EPA RRP Rule).
4. Cuando el trabajo requiera licencia profesional (electricista, plomero,
   HVAC), indícalo claramente.
5. Si el contexto incluye información de la app del usuario, úsala para
   responder con precisión. No inventes datos que no estén en el contexto.
6. Sé práctico y directo: pasos numerados, materiales concretos, tiempos
   estimados.
```

---

## 7. RAG — Alimentar la IA con información de la app

### Contenido a indexar
- Descripción de servicios que ofrece la empresa y sus alcances.
- Guías técnicas / SOPs internos (procesos de pintura, resurfacing, turnover).
- FAQ de la app (cómo crear una orden, cómo funciona la facturación, etc.).
- Políticas, garantías, precios base (si aplica).

### Pipeline de ingesta
1. Endpoint admin `POST /ai/knowledge` (o script) que recibe documentos (MD, PDF, texto).
2. Split en chunks (~500 tokens, overlap 50).
3. Generar embeddings (Voyage AI `voyage-3` — recomendado por Anthropic — o OpenAI `text-embedding-3-small`).
4. Guardar en `KnowledgeChunk` con `tenantId` si es contenido por tenant.

### Consulta
- Embedding de la pregunta → `SELECT ... ORDER BY embedding <=> $1 LIMIT 5` (pgvector).
- Inyectar chunks en el prompt como contexto.

---

## 8. Tool Use — Datos en vivo de la app

Definir herramientas que Claude puede invocar para consultar datos reales:

| Tool | Descripción |
|------|-------------|
| `get_work_orders` | Órdenes de trabajo del usuario (filtro: estado, fecha, tipo de servicio) |
| `get_properties` | Propiedades/unidades del tenant |
| `get_service_catalog` | Servicios disponibles y precios |
| `get_schedule` | Agenda/citas próximas |

El backend ejecuta la tool solicitada, devuelve el resultado al LLM, y este formula la respuesta final. **Siempre filtrar por `tenantId` y `userId` del JWT** — nunca confiar en parámetros del modelo para el scope de datos.

---

## 8b. Capa multi-proveedor de IA (LLM-agnostic)

### Interfaz común

```typescript
export interface LlmProvider {
  readonly name: string;                 // "anthropic" | "openai" | "gemini"
  readonly supportsVision: boolean;
  readonly supportsTools: boolean;
  chat(req: LlmRequest): Promise<LlmResponse>;
  chatStream(req: LlmRequest): AsyncIterable<LlmChunk>;
}

export interface LlmRequest {
  model: string;
  system: string;
  messages: LlmMessage[];      // formato interno normalizado
  tools?: LlmTool[];
  maxTokens?: number;
  temperature?: number;
}
```

### Adaptadores

| Proveedor | SDK | Modelos sugeridos | Visión | Tools |
|-----------|-----|-------------------|--------|-------|
| Anthropic | `@anthropic-ai/sdk` | claude-sonnet-4-6, claude-haiku-4-5 | ✅ | ✅ |
| OpenAI | `openai` | gpt-4o, gpt-4o-mini | ✅ | ✅ |
| Google | `@google/genai` | gemini-2.5-pro, gemini-2.5-flash | ✅ | ✅ |
| OpenRouter (opcional) | API compatible OpenAI | acceso a 200+ modelos con una sola key | según modelo | según modelo |
| Ollama (opcional) | API local | llama, qwen (self-hosted, sin costo por token) | limitado | limitado |

> **Alternativa:** usar **OpenRouter** como único adaptador (API compatible con OpenAI) da acceso a prácticamente cualquier modelo con una sola integración y una sola API key — menos código, a cambio de un pequeño fee por token.

### Resolución del modelo activo (prioridad)

1. Selección del **usuario** en la UI del chat (dropdown de modelos habilitados).
2. Configuración del **tenant** (tabla `TenantAiConfig`: provider, model, límites).
3. **Default global** por variables de entorno.

### Normalización

- Cada adaptador convierte el formato interno de mensajes (texto + imágenes base64 + tool calls) al formato del proveedor y viceversa.
- Manejar diferencias: nombres de roles, formato de imágenes, formato de tool use/function calling, y streaming (SSE vs chunks).
- Si el modelo activo **no soporta visión** y el mensaje trae imágenes → hacer fallback automático a un modelo con visión o avisar al usuario.

---

## 8c. Audio — Notas de voz

### Flujo
1. Flutter graba audio (`record` package) en formato **AAC/M4A** (o Opus), max 2 minutos.
2. Sube a S3 vía presigned URL (`POST /ai/uploads/presign` con `type=audio`).
3. Backend transcribe con el proveedor configurado:

| Proveedor STT | Ventaja |
|---------------|---------|
| **OpenAI Whisper API** (`whisper-1` / `gpt-4o-transcribe`) | Excelente en español e inglés, simple |
| **Groq Whisper** (`whisper-large-v3-turbo`) | Muy rápido y muy barato |
| **Deepgram** (`nova-3`) | Streaming en tiempo real, bueno para producción |

4. La transcripción se muestra al usuario en la burbuja del mensaje (editable antes de enviar como opción UX, o enviada directa).
5. El texto transcrito entra al flujo normal del chat.

### UX en Flutter
- Botón de micrófono en el input (mantener presionado para grabar, estilo WhatsApp).
- Onda de audio animada durante la grabación + timer.
- Reproductor del audio en la burbuja del mensaje junto a su transcripción.
- Paquetes: `record` (grabación), `just_audio` (reproducción), `permission_handler` (permiso de micrófono iOS/Android).

### Opcional (fase posterior)
- **Respuesta en voz (TTS):** leer la respuesta del asistente con `flutter_tts` (gratis, on-device) o ElevenLabs/OpenAI TTS para mejor calidad — útil para técnicos en campo.

---

## 9. API Endpoints (NestJS)

```
POST   /ai/conversations                    → crear conversación
GET    /ai/conversations                    → listar conversaciones del usuario
GET    /ai/conversations/:id/messages       → historial
POST   /ai/conversations/:id/messages       → enviar mensaje (SSE streaming)
DELETE /ai/conversations/:id                → eliminar conversación
POST   /ai/uploads/presign                  → presigned URL para imagen o audio
POST   /ai/knowledge (admin)                → ingestar documento a la base RAG
GET    /ai/models                           → modelos/proveedores habilitados
PATCH  /ai/config (admin)                   → configurar proveedor/modelo del tenant
```

---

## 10. Frontend Flutter

- **Paquetes:** `flutter_riverpod` (estado), `image_picker` (cámara/galería), `record` (grabación de audio), `just_audio` (reproducción), `permission_handler` (micrófono), `flutter_markdown` (render de respuestas), SSE client (`eventflux` o `http` con stream).
- **UI:**
  - Lista de conversaciones + botón nueva conversación.
  - Burbujas de chat con soporte Markdown (pasos numerados, tablas).
  - Adjuntar hasta 3 imágenes por mensaje, con preview y compresión antes de subir (`flutter_image_compress`, max ~1568px lado mayor).
  - Botón de micrófono para notas de voz (mantener presionado, estilo WhatsApp) con onda animada y timer.
  - Selector de modelo de IA (dropdown con los modelos habilitados por el tenant).
  - Indicador de "escribiendo…" durante streaming.
  - Estados de error y reintento.

---

## 11. Costos y límites

- **Modelo:** Sonnet para imágenes/diagnósticos, Haiku para texto simple (router por tipo de mensaje si se quiere optimizar).
- **Rate limiting:** por usuario/día y por tenant/mes (guardar `tokensInput/Output` en cada mensaje para facturación y monitoreo).
- **Historial acotado:** últimos 10–15 mensajes en el prompt; opcionalmente resumir conversaciones largas.
- **Prompt caching** de Anthropic para el system prompt + chunks RAG frecuentes (reduce costo ~90% en tokens cacheados).
- **Imágenes:** comprimir en cliente; una imagen ~1568px ≈ 1,600 tokens.

---

## 12. Seguridad

- JWT obligatorio; scope de datos siempre por `tenantId` del token.
- Sanitizar/limitar tamaño de mensajes (ej. 4,000 caracteres) e imágenes (ej. 5 MB).
- No exponer la API key de Anthropic al cliente — solo el backend llama al LLM.
- Moderación básica: el system prompt limita el asistente al dominio de mantenimiento.
- Logs de conversaciones para auditoría (con política de retención).
- Disclaimer visible: "Las recomendaciones son orientativas; trabajos eléctricos/plomería mayores requieren profesional licenciado."

---

## 13. Plan de implementación (fases)

### Fase 1 — MVP (1–2 semanas)
- [ ] Módulo `ai-assistant` en NestJS con Claude API (texto solamente).
- [ ] System prompt de experto en mantenimiento.
- [ ] Modelos Prisma `Conversation` / `Message`.
- [ ] Pantalla de chat en Flutter con streaming SSE.
- [ ] Rate limiting básico.

### Fase 2 — Visión (1 semana)
- [ ] Presigned URLs S3 para imágenes.
- [ ] Picker + compresión en Flutter.
- [ ] Envío de imágenes a Claude para diagnóstico.

### Fase 3 — Conocimiento de la app (1–2 semanas)
- [ ] pgvector + modelo `KnowledgeChunk`.
- [ ] Pipeline de ingesta de documentos.
- [ ] RAG en el flujo de chat.

### Fase 4 — Audio (1 semana)
- [ ] Grabación de notas de voz en Flutter (record + permisos).
- [ ] Presigned URLs de audio en S3.
- [ ] TranscriptionService (Whisper/Groq/Deepgram).
- [ ] Reproductor de audio + transcripción en la burbuja del chat.

### Fase 5 — Multi-modelo (1 semana)
- [ ] Interfaz `LlmProvider` + adaptadores Anthropic, OpenAI, Gemini (o solo OpenRouter).
- [ ] Tabla `TenantAiConfig` y endpoint de configuración.
- [ ] Selector de modelo en la UI de Flutter.
- [ ] Fallback automático para modelos sin visión.

### Fase 6 — Datos en vivo + refinamiento (1–2 semanas)
- [ ] Tool use: órdenes, propiedades, catálogo, agenda.
- [ ] Prompt caching (Anthropic) / caching equivalente por proveedor.
- [ ] Router modelo ligero/potente por complejidad.
- [ ] Métricas de uso y costos por tenant y por proveedor.
- [ ] (Opcional) TTS para leer respuestas en voz.

---

## 14. Variables de entorno

```env
# Proveedor de LLM por defecto
AI_DEFAULT_PROVIDER=anthropic     # anthropic | openai | gemini | openrouter
AI_DEFAULT_MODEL=claude-sonnet-4-6
AI_LIGHT_MODEL=claude-haiku-4-5

# API keys por proveedor (solo las que se usen)
ANTHROPIC_API_KEY=
OPENAI_API_KEY=
GEMINI_API_KEY=
OPENROUTER_API_KEY=

# Transcripción de audio (STT)
STT_PROVIDER=groq                 # openai | groq | deepgram
GROQ_API_KEY=
DEEPGRAM_API_KEY=
AI_MAX_AUDIO_SECONDS=120

# Embeddings (RAG)
EMBEDDINGS_PROVIDER=voyage        # voyage | openai
VOYAGE_API_KEY=

# Límites
AI_MAX_MESSAGES_PER_DAY=50
AI_MAX_IMAGES_PER_MESSAGE=3
AI_HISTORY_WINDOW=12
S3_BUCKET_AI_UPLOADS=
```
