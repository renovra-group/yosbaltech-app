// Dueño de la conexión Socket.IO del chat (`/chat`): estado de conexión,
// presencia del tenant, identidad propia y bus de eventos en tiempo real.
//
// La conexión vive ligada a la sesión (se reconecta al cambiar el token,
// se cierra al cerrar sesión) y al ciclo de vida de la app (se cierra en
// segundo plano para que la presencia sea fiable).

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../auth/application/vendor_auth_provider.dart';
import '../../vendor_dashboard/application/selected_company_provider.dart';
import '../data/chat_socket.dart';
import '../domain/chat_models.dart';

/// Estado de la conexión en tiempo real del chat.
enum ChatConnectionStatus {
  /// Sin sesión o app en segundo plano: no hay socket.
  disconnected,

  /// Sin empresa ACTIVE seleccionada: el vendor debe elegir una empresa
  /// vinculada antes de poder chatear (§2.6/§3.1). No se intenta conectar.
  noCompany,

  /// Conectando o reintentando tras una caída de red.
  connecting,

  /// Socket conectado: mensajes, typing y presencia en vivo.
  connected,

  /// El servidor rechazó la sesión (link no ACTIVE, suscripción suspendida o
  /// token inválido) incluso tras refrescar el token: el chat no está disponible.
  unauthorized,
}

/// Estado global de la sesión de chat.
class ChatSessionState {
  const ChatSessionState({
    required this.status,
    this.onlineUserIds = const {},
    this.selfUserId,
  });

  final ChatConnectionStatus status;

  /// Usuarios del tenant actualmente en línea (§3.6).
  final Set<String> onlineUserIds;

  /// `User.id` propio (claim `sub` del JWT): distingue mensajes míos.
  final String? selfUserId;

  ChatSessionState copyWith({
    ChatConnectionStatus? status,
    Set<String>? onlineUserIds,
    String? selfUserId,
  }) {
    return ChatSessionState(
      status: status ?? this.status,
      onlineUserIds: onlineUserIds ?? this.onlineUserIds,
      selfUserId: selfUserId ?? this.selfUserId,
    );
  }
}

/// Evento del socket publicado en [chatEventsProvider] para que la lista de
/// conversaciones y las rooms reaccionen sin acoplarse al socket.
sealed class ChatEvent {
  const ChatEvent();
}

/// Llegó un mensaje nuevo (`message:new`), propio o ajeno.
class ChatMessageNewEvent extends ChatEvent {
  const ChatMessageNewEvent(this.message);

  final ChatMessage message;
}

/// El otro participante empezó o dejó de escribir (`typing`).
class ChatTypingEvent extends ChatEvent {
  const ChatTypingEvent({
    required this.conversationId,
    required this.userId,
    required this.isTyping,
  });

  final String conversationId;
  final String userId;
  final bool isTyping;
}

/// Confirmación de lectura del otro participante (`messages:read`).
class ChatReadReceiptEvent extends ChatEvent {
  const ChatReadReceiptEvent({
    required this.conversationId,
    required this.userId,
    required this.lastReadAt,
  });

  final String conversationId;
  final String userId;
  final DateTime lastReadAt;
}

/// El socket se reconectó tras una caída: hay que re-sincronizar por REST
/// lo que pudo perderse offline.
class ChatReconnectedEvent extends ChatEvent {
  const ChatReconnectedEvent();
}

/// Bus de eventos del chat: el session controller publica y los providers de
/// conversaciones/rooms se suscriben con `ref.listen`.
class ChatEventsNotifier extends Notifier<ChatEvent?> {
  @override
  ChatEvent? build() => null;

  void publish(ChatEvent event) => state = event;
}

final chatEventsProvider = NotifierProvider<ChatEventsNotifier, ChatEvent?>(
  ChatEventsNotifier.new,
);

/// Cliente Socket.IO compartido (una sola instancia por app).
final _chatSocketProvider = Provider<ChatSocket>((ref) {
  final socket = ChatSocket();
  ref.onDispose(socket.disconnect);
  return socket;
});

/// `subscriberId` de la empresa ACTIVE seleccionada por el vendor, o `null` si
/// no hay ninguna (o el link no está ACTIVE). Es la fuente única para el espejo
/// REST (§2.6) y el handshake del socket (§3.1).
final chatSubscriberIdProvider = Provider<String?>((ref) {
  final company = ref.watch(selectedCompanyProvider);
  if (company == null || !company.isActive) return null;
  return company.subscriberId.isEmpty ? null : company.subscriberId;
});

/// Memoria que sobrevive a los rebuilds del session controller: distingue la
/// primera conexión de una reconexión tras caída de red (para re-sincronizar).
/// Guarda también la última empresa conectada para no confundir un cambio de
/// empresa con una reconexión de red.
class _ChatSessionGuard {
  bool everConnected = false;
  String? lastSubscriberId;
}

final _chatSessionGuardProvider = Provider<_ChatSessionGuard>(
  (ref) => _ChatSessionGuard(),
);

/// Gestiona la conexión del socket de chat ligada a la sesión del vendor.
class ChatSessionController extends Notifier<ChatSessionState> {
  @override
  ChatSessionState build() {
    final socket = ref.watch(_chatSocketProvider);

    // Se reejecuta al cambiar el token: conecta con sesión, desconecta sin ella.
    final token = ref.watch(
      vendorAuthControllerProvider.select((s) => s.value?.accessToken),
    );
    final selfUserId = ref.watch(
      vendorAuthControllerProvider.select((s) => s.value?.accessTokenSubject),
    );

    // Empresa ACTIVE seleccionada: el vendor chatea scoped a ella (§2.6/§3.1).
    // Reconecta al cambiar de empresa.
    final subscriberId = ref.watch(chatSubscriberIdProvider);

    // En segundo plano se cierra el socket (presencia fiable y menos batería);
    // al volver se reconecta reconstruyendo el provider.
    final lifecycle = AppLifecycleListener(
      onHide: () => _onAppHidden(socket),
      onResume: _onAppResumed,
    );
    ref.onDispose(lifecycle.dispose);

    if (token == null || token.isEmpty) {
      socket.disconnect();
      return const ChatSessionState(status: ChatConnectionStatus.disconnected);
    }

    // Sin empresa ACTIVE no hay a quién chatear: no se intenta el handshake
    // (evita el falso "chat no disponible").
    if (subscriberId == null) {
      socket.disconnect();
      return ChatSessionState(
        status: ChatConnectionStatus.noCompany,
        selfUserId: selfUserId,
      );
    }

    _connect(socket, token, subscriberId);
    return ChatSessionState(
      status: ChatConnectionStatus.connecting,
      selfUserId: selfUserId,
    );
  }

  void _connect(ChatSocket socket, String token, String subscriberId) {
    final guard = ref.read(_chatSessionGuardProvider);

    socket.connect(
      baseUrl: AppConfig.apiBaseUrl,
      accessToken: token,
      subscriberId: subscriberId,
      handlers: ChatSocketHandlers(
        onConnect: () {
          if (!ref.mounted) return;
          // Reconexión de red solo si es la misma empresa; un cambio de empresa
          // es una conexión nueva (los datos se recargan por su cuenta).
          final reconnected =
              guard.everConnected && guard.lastSubscriberId == subscriberId;
          guard.everConnected = true;
          guard.lastSubscriberId = subscriberId;
          state = state.copyWith(status: ChatConnectionStatus.connected);
          if (reconnected) _publish(const ChatReconnectedEvent());
        },
        onDisconnect: (reason) {
          if (!ref.mounted) return;
          // Desconexión propia (logout/segundo plano): ya gestionada.
          if (reason == 'io client disconnect') return;
          if (reason == 'io server disconnect') {
            // El servidor rechazó la sesión en el handshake (token de vendor
            // sin acceso a /chat, o suscripción suspendida). El chat es una
            // función secundaria y NUNCA debe tocar la sesión de auth: no
            // refrescamos el token (eso podía provocar un logout en cascada);
            // solo degradamos a "no disponible". Si el token luego cambia por
            // el refresco propio del auth, `build()` reconecta solo.
            state = state.copyWith(
              status: ChatConnectionStatus.unauthorized,
              onlineUserIds: const {},
            );
            return;
          }
          // Caída de red: el cliente reintenta solo.
          state = state.copyWith(
            status: ChatConnectionStatus.connecting,
            onlineUserIds: const {},
          );
        },
        onMessageNew: (message) {
          if (!ref.mounted) return;
          _publish(ChatMessageNewEvent(message));
        },
        onTyping: (conversationId, userId, isTyping) {
          if (!ref.mounted) return;
          _publish(
            ChatTypingEvent(
              conversationId: conversationId,
              userId: userId,
              isTyping: isTyping,
            ),
          );
        },
        onMessagesRead: (conversationId, userId, lastReadAt) {
          if (!ref.mounted) return;
          _publish(
            ChatReadReceiptEvent(
              conversationId: conversationId,
              userId: userId,
              lastReadAt: lastReadAt,
            ),
          );
        },
        onPresenceSnapshot: (onlineUserIds, onlineVendorIds) {
          if (!ref.mounted) return;
          // Un único set de ids en línea (usuarios + vendors); los ids no se
          // solapan entre tipos, así que la pertenencia basta para la presencia.
          state = state.copyWith(
            onlineUserIds: {...onlineUserIds, ...onlineVendorIds},
          );
        },
        onPresenceOnline: (userId) {
          if (!ref.mounted) return;
          state = state.copyWith(
            onlineUserIds: {...state.onlineUserIds, userId},
          );
        },
        onPresenceOffline: (userId) {
          if (!ref.mounted) return;
          state = state.copyWith(
            onlineUserIds: {...state.onlineUserIds}..remove(userId),
          );
        },
        onException: (message) {
          // Payload inválido: la conexión sigue viva (§7); solo diagnóstico.
          debugPrint('ChatSocket exception: $message');
        },
      ),
    );
  }

  void _onAppHidden(ChatSocket socket) {
    if (!ref.mounted) return;
    socket.disconnect();
    // `unauthorized`/`noCompany` no dependen del socket: se conservan.
    if (state.status == ChatConnectionStatus.unauthorized ||
        state.status == ChatConnectionStatus.noCompany) {
      return;
    }
    state = state.copyWith(
      status: ChatConnectionStatus.disconnected,
      onlineUserIds: const {},
    );
  }

  void _onAppResumed() {
    if (!ref.mounted) return;
    if (state.status == ChatConnectionStatus.unauthorized) return;
    ref.invalidateSelf();
  }

  void _publish(ChatEvent event) {
    ref.read(chatEventsProvider.notifier).publish(event);
  }

  /// Acceso al socket para los providers que emiten (rooms).
  ChatSocket get socket => ref.read(_chatSocketProvider);
}

final chatSessionControllerProvider =
    NotifierProvider<ChatSessionController, ChatSessionState>(
      ChatSessionController.new,
    );

/// Presencia de un usuario concreto, derivada del snapshot de la sesión.
final chatUserOnlineProvider = Provider.family<bool, String>((ref, userId) {
  return ref.watch(
    chatSessionControllerProvider.select(
      (session) => session.onlineUserIds.contains(userId),
    ),
  );
});
