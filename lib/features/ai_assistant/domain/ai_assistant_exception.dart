enum AiAssistantErrorType {
  badRequest,
  unauthorized,
  forbidden,
  notFound,
  rateLimited,
  unavailable,
  network,
  unknown,
}

class AiAssistantException implements Exception {
  const AiAssistantException(this.type, [this.message]);

  final AiAssistantErrorType type;
  final String? message;

  @override
  String toString() => 'AiAssistantException($type, $message)';
}
