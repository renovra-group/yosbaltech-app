import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/vendor_auth_provider.dart';
import '../domain/ai_assistant_exception.dart';

/// Ejecuta una petición autenticada del asistente IA y refresca el token una
/// vez ante 401.
Future<T> authorizedAiRequest<T>(
  Ref ref,
  Future<T> Function(String accessToken) request,
) async {
  final auth = ref.read(vendorAuthControllerProvider.notifier);
  final token = await auth.validAccessToken();
  if (token == null || token.isEmpty) {
    throw const AiAssistantException(AiAssistantErrorType.unauthorized);
  }

  try {
    return await request(token);
  } on AiAssistantException catch (error) {
    if (error.type != AiAssistantErrorType.unauthorized) rethrow;
    final refreshed = await auth.refresh();
    return request(refreshed.accessToken);
  }
}
