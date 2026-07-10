import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/chat_session_provider.dart';

/// Banner de estado de la conexión del chat: ámbar mientras reconecta, rojo
/// cuando el servidor rechazó la sesión. Aparece y desaparece con animación
/// de tamaño; con el socket conectado no ocupa espacio.
class ChatConnectionBanner extends StatelessWidget {
  const ChatConnectionBanner({super.key, required this.status});

  final ChatConnectionStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    final (String, Color, IconData)? banner = switch (status) {
      ChatConnectionStatus.connecting => (
        l10n.chatReconnecting,
        const Color(0xFFF5A623),
        Icons.wifi_tethering,
      ),
      ChatConnectionStatus.unauthorized => (
        l10n.chatUnavailable,
        const Color(0xFFEF4444),
        Icons.lock_outline,
      ),
      _ => null,
    };

    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: banner == null
          ? const SizedBox(width: double.infinity)
          : Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 14),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: banner.$2.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: banner.$2.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  Icon(banner.$3, size: 16, color: banner.$2),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      banner.$1,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.white.withValues(alpha: 0.9),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (status == ChatConnectionStatus.connecting)
                    const SizedBox(
                      height: 14,
                      width: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFFF5A623),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
