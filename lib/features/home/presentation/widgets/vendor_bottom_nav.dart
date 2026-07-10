import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../messaging/presentation/widgets/chat_unread_badge.dart';

/// Barra de navegación flotante exclusiva del vendor: destinos reales
/// (Inicio, Agenda, Mensajes, Chat IA) con cambio de pestaña funcional, siguiendo
/// el mismo lenguaje visual de píldora oscura con destino activo en azul.
class VendorBottomNav extends StatelessWidget {
  const VendorBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.messagesBadge = 0,
  });

  /// Índice de la pestaña activa.
  final int currentIndex;

  /// Callback al tocar un destino, recibe su índice.
  final ValueChanged<int> onTap;

  /// Total de mensajes de chat no leídos, mostrado sobre el icono de Mensajes.
  final int messagesBadge;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    final destinations = [
      (icon: Icons.home_outlined, label: l10n.navHome, badge: 0),
      (icon: Icons.event_note_outlined, label: l10n.navSchedule, badge: 0),
      (icon: Icons.payments_outlined, label: l10n.navPayroll, badge: 0),
      (
        icon: Icons.chat_bubble_outline,
        label: l10n.navMessages,
        badge: messagesBadge,
      ),
      (icon: Icons.smart_toy_outlined, label: l10n.navAiChat, badge: 0),
    ];

    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.darkSurface,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: AppColors.white.withValues(alpha: 0.08)),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.4),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < destinations.length; i++)
              _VendorNavDestination(
                icon: destinations[i].icon,
                label: destinations[i].label,
                badgeCount: destinations[i].badge,
                isActive: i == currentIndex,
                onTap: () => onTap(i),
              ),
          ],
        ),
      ),
    );
  }
}

/// Destino de la barra de vendor: píldora azul con ícono y etiqueta cuando
/// está activo, solo ícono tenue cuando no lo está.
class _VendorNavDestination extends StatelessWidget {
  const _VendorNavDestination({
    required this.icon,
    required this.label,
    required this.badgeCount,
    required this.isActive,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final int badgeCount;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      selected: isActive,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          padding: EdgeInsets.symmetric(
            horizontal: isActive ? 18 : 12,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: isActive ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    icon,
                    color: isActive
                        ? AppColors.white
                        : AppColors.lightGray.withValues(alpha: 0.7),
                    size: 20,
                  ),
                  if (badgeCount > 0)
                    Positioned(
                      top: -7,
                      right: -9,
                      child: ChatUnreadBadge(
                        count: badgeCount,
                        borderColor: isActive
                            ? AppColors.primary
                            : AppColors.darkSurface,
                      ),
                    ),
                ],
              ),
              if (isActive) ...[
                const SizedBox(width: 8),
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
