import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';

/// Barra de navegación flotante del home, según la referencia de diseño:
/// píldora oscura con el destino activo ("Panel") resaltado en azul.
class HomeBottomNav extends StatelessWidget {
  const HomeBottomNav({
    super.key,
    required this.onComingSoon,
  });

  /// Acción para los destinos aún no implementados.
  final VoidCallback onComingSoon;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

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
            _NavIcon(
              icon: Icons.home_outlined,
              tooltip: l10n.navHome,
              // Ya estamos en el home; no hace nada.
              onTap: () {},
            ),
            _ActivePill(
              icon: Icons.bar_chart_rounded,
              label: l10n.navPanel,
            ),
            _NavIcon(
              icon: Icons.calendar_today_outlined,
              tooltip: l10n.navCalendar,
              onTap: onComingSoon,
            ),
            _NavIcon(
              icon: Icons.settings_outlined,
              tooltip: l10n.navSettings,
              onTap: onComingSoon,
            ),
          ],
        ),
      ),
    );
  }
}

/// Destino inactivo: solo el ícono.
class _NavIcon extends StatelessWidget {
  const _NavIcon({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      icon: Icon(icon, color: AppColors.lightGray.withValues(alpha: 0.7)),
    );
  }
}

/// Destino activo: píldora azul con ícono y etiqueta.
class _ActivePill extends StatelessWidget {
  const _ActivePill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.all(Radius.circular(24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.white, size: 20),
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
      ),
    );
  }
}
