import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/vendor_auth_provider.dart';
import '../domain/chat_exception.dart';

/// Ejecuta una petición autenticada del chat y refresca el token una vez
/// ante 401 (mismo patrón que `authorizedVendorRequest`).
Future<T> authorizedChatRequest<T>(
  Ref ref,
  Future<T> Function(String accessToken) request,
) async {
  final auth = ref.read(vendorAuthControllerProvider.notifier);
  final token = await auth.validAccessToken();
  if (token == null || token.isEmpty) {
    throw const ChatException(ChatErrorType.unauthorized);
  }

  try {
    return await request(token);
  } on ChatException catch (error) {
    if (error.type != ChatErrorType.unauthorized) rethrow;
    final refreshed = await auth.refresh();
    return request(refreshed.accessToken);
  }
}
