/// Tipos de error de la capa de chat, para mapear a mensajes localizados.
enum ChatErrorType {
  /// Token inválido o sesión expirada (401).
  unauthorized,

  /// Sin permiso / suscripción suspendida (403).
  forbidden,

  /// Conversación o usuario inexistente, o no se es participante (404).
  notFound,

  /// Payload inválido (400): p. ej. chatear con uno mismo.
  badRequest,

  /// Error de red / sin conexión.
  network,

  /// Cualquier otro error del backend.
  unknown,
}

/// Excepción de la capa de datos del chat.
class ChatException implements Exception {
  const ChatException(this.type, [this.message]);

  final ChatErrorType type;

  /// Mensaje crudo del backend (para logging/diagnóstico, no para mostrar).
  final String? message;

  @override
  String toString() => 'ChatException($type, $message)';
}
