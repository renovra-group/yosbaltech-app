# Notificaciones en tiempo real — Guía de integración (Flutter y Next.js)

El backend notifica los eventos de conexión provider ↔ vendor por **dos canales complementarios**:

| Canal | Cuándo llega | Tecnología |
|---|---|---|
| WebSocket | App abierta y conectada (UI en vivo, sin polling) | Socket.IO v4, namespace `/notifications` |
| Push | App cerrada o en background | OneSignal (por *external id*) |

Ambos se disparan con el mismo evento de dominio, así que el cliente no necesita pedir nada: solo conectarse y escuchar.

---

## 1. Contrato del backend

### WebSocket

- **URL**: `<BASE_URL>/notifications` (mismo puerto que la API REST).
  - Dev (devtunnel): `https://g6bpv25r-3005.use.devtunnels.ms/notifications`
  - Local: `http://localhost:3005/notifications`
- **Autenticación**: el mismo `accessToken` del login, enviado en el handshake como `auth: { token }`. Conexiones sin token válido son desconectadas de inmediato.
- **Salas**: el servidor une automáticamente el socket a la sala de su identidad según el JWT — no hay que suscribirse a nada:
  - Token de vendor → `vendor:<vendorAccountId>`
  - Token de subscriber (owner o usuario tenant) → `subscriber:<subscriberId>`
- **Evento a escuchar**: `vendor-link`

### Payload del evento `vendor-link`

```json
{
  "action": "APPROVED",
  "linkId": "cku...",
  "vendorAccountId": "cku...",
  "subscriberId": "cku...",
  "vendorName": "Plomería García",
  "companyName": "Inmobiliaria Yosbal",
  "message": null,
  "title": "Conexión aprobada",
  "body": "Inmobiliaria Yosbal aprobó tu solicitud de conexión"
}
```

`title` y `body` vienen listos para mostrar (en español). `action` permite reaccionar en la UI (refrescar listas, navegar, etc.).

### Acciones y quién las recibe

Siempre se notifica a la **contraparte** de quien ejecutó la acción:

| `action` | Lo dispara | Lo recibe |
|---|---|---|
| `REQUESTED` | Vendor solicita conexión / Provider invita | La contraparte |
| `APPROVED` | Provider aprueba / Vendor acepta | La contraparte |
| `REJECTED` | Provider rechaza | Vendor |
| `SUSPENDED` | Provider suspende | Vendor |
| `REACTIVATED` | Provider reactiva | Vendor |
| `REVOKED` | Cualquiera finaliza la conexión | La contraparte |

### OneSignal — convención de external id

El backend dirige cada push por **external id**. Tras el login, cada cliente debe registrarse en OneSignal con el id que le corresponde (y hacer `logout` al cerrar sesión):

- App de vendors (Flutter): `vendor:<vendorAccountId>`
- App de providers (Next.js): `subscriber:<subscriberId>`

**App ID** (público, va en los clientes): `c4e1e116-fe36-4c01-bf15-47d338e59530`

> ⚠️ La `ONESIGNAL_REST_API_KEY` es **solo del backend**. Nunca la incluyas en Flutter ni en Next.js.

El push lleva `data: { action, linkId }` para deep-linking al tocarlo.

---

## 2. Flutter (app de vendors)

### Dependencias

```yaml
# pubspec.yaml
dependencies:
  socket_io_client: ^2.0.3   # compatible con Socket.IO v4 del backend
  onesignal_flutter: ^5.2.0
```

### WebSocket

```dart
import 'package:socket_io_client/socket_io_client.dart' as IO;

class NotificationsSocket {
  IO.Socket? _socket;

  void connect({required String baseUrl, required String accessToken}) {
    disconnect(); // evita sockets duplicados al re-loguear

    _socket = IO.io(
      '$baseUrl/notifications',
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': accessToken})
          .build(),
    );

    _socket!.on('vendor-link', (data) {
      final n = Map<String, dynamic>.from(data as Map);
      // n['title'], n['body'] listos para mostrar (snackbar, badge, etc.)
      // n['action'] para refrescar estado: APPROVED → recargar conexiones
    });

    _socket!.onDisconnect((_) {
      // socket_io_client reintenta solo; si el token expiró, reconecta
      // llamando de nuevo a connect() con el accessToken renovado.
    });
  }

  void disconnect() {
    _socket?.dispose();
    _socket = null;
  }
}
```

Llama a `connect()` justo después del login (y tras cada refresh de token si el socket se cayó); `disconnect()` al cerrar sesión.

### OneSignal (push)

Inicializa una sola vez al arrancar la app:

```dart
import 'package:onesignal_flutter/onesignal_flutter.dart';

const oneSignalAppId = 'c4e1e116-fe36-4c01-bf15-47d338e59530';

Future<void> initPush() async {
  OneSignal.initialize(oneSignalAppId);
  await OneSignal.Notifications.requestPermission(true);

  // Deep-link al tocar la notificación
  OneSignal.Notifications.addClickListener((event) {
    final data = event.notification.additionalData; // { action, linkId }
    // navegar según data?['action'] / data?['linkId']
  });
}
```

Vincula la identidad tras el login y desvincúlala al salir:

```dart
// después del login (vendor.id viene en la respuesta de /vendor-auth/login)
await OneSignal.login('vendor:$vendorAccountId');

// al cerrar sesión
await OneSignal.logout();
```

> Requisitos de plataforma: en iOS agrega la capability *Push Notifications* y sube el certificado/clave APNs al dashboard de OneSignal; en Android sube la clave FCM. El bundle id configurado es `app.yosbal.vendor`.

---

## 3. Next.js (app de providers)

### Dependencias

```bash
npm i socket.io-client react-onesignal
```

### WebSocket — hook reutilizable

```tsx
// hooks/useVendorLinkNotifications.ts
'use client';

import { useEffect } from 'react';
import { io, type Socket } from 'socket.io-client';

const BASE_URL = process.env.NEXT_PUBLIC_API_URL!; // ej. https://g6bpv25r-3005.use.devtunnels.ms

export interface VendorLinkNotification {
  action: 'REQUESTED' | 'APPROVED' | 'REJECTED' | 'SUSPENDED' | 'REACTIVATED' | 'REVOKED';
  linkId: string;
  vendorAccountId: string;
  subscriberId: string;
  vendorName: string;
  companyName: string;
  message: string | null;
  title: string;
  body: string;
}

export function useVendorLinkNotifications(
  accessToken: string | null,
  onNotification: (n: VendorLinkNotification) => void,
) {
  useEffect(() => {
    if (!accessToken) return;

    const socket: Socket = io(`${BASE_URL}/notifications`, {
      transports: ['websocket'],
      auth: { token: accessToken },
    });

    socket.on('vendor-link', onNotification);

    return () => {
      socket.disconnect();
    };
  }, [accessToken, onNotification]);
}
```

Uso en un layout o provider global:

```tsx
'use client';

import { useCallback } from 'react';
import { toast } from 'sonner'; // o tu sistema de toasts
import { useVendorLinkNotifications } from '@/hooks/useVendorLinkNotifications';

export function NotificationsProvider({ accessToken }: { accessToken: string | null }) {
  const handle = useCallback((n) => {
    toast(n.title, { description: n.body });
    // y/o invalidar queries: REQUESTED/APPROVED → refetch de vendor-links
  }, []);

  useVendorLinkNotifications(accessToken, handle);
  return null;
}
```

> El hook depende de `accessToken`: al renovarse el token, el efecto se re-ejecuta y reconecta con el token nuevo automáticamente.

### OneSignal (web push)

```tsx
// lib/push.ts
import OneSignal from 'react-onesignal';

const ONESIGNAL_APP_ID = 'c4e1e116-fe36-4c01-bf15-47d338e59530';

let initialized = false;

export async function initPush() {
  if (initialized || typeof window === 'undefined') return;
  initialized = true;
  await OneSignal.init({
    appId: ONESIGNAL_APP_ID,
    allowLocalhostAsSecureOrigin: true, // solo dev
  });
}

export async function loginPush(subscriberId: string) {
  await initPush();
  await OneSignal.login(`subscriber:${subscriberId}`);
  await OneSignal.Notifications.requestPermission();
}

export async function logoutPush() {
  await OneSignal.logout();
}
```

Llama a `loginPush(subscriberId)` tras el login (el `subscriberId` viene en la respuesta de `/auth/login`) y a `logoutPush()` al cerrar sesión.

> Requisitos web: el push del navegador solo funciona sobre **HTTPS** (o `localhost`). En el dashboard de OneSignal configura la plataforma *Web* con la URL del sitio; OneSignal sirve el service worker (`OneSignalSDKWorker.js`) que debes exponer en `public/`.

---

## 4. Checklist de prueba end-to-end

1. Vendor inicia sesión en Flutter → se conecta el socket y `OneSignal.login('vendor:<id>')`.
2. Vendor solicita conexión a un provider (`POST /vendors/me/links/request` o por join code).
3. El provider (Next.js) recibe al instante el evento `REQUESTED` por WebSocket.
4. Provider aprueba: `POST /subscribers/me/vendor-links/{id}/approve`.
5. Con la app del vendor **abierta**: llega `APPROVED` por WebSocket al momento.
6. Con la app del vendor **cerrada**: llega el push de OneSignal ("Conexión aprobada").
