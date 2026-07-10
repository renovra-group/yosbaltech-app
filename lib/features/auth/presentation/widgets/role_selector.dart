import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/user_role.dart';

/// Selector segmentado de rol (Customer / Vendor / Admin).
///
/// Widget controlado: recibe el rol seleccionado y notifica cambios por
/// [onChanged]; no conoce Riverpod para mantenerse reutilizable y testeable.
/// El "thumb" con gradiente de marca se desliza con una animación suave
/// hacia el segmento activo.
class RoleSelector extends StatelessWidget {
  const RoleSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final UserRole selected;
  final ValueChanged<UserRole> onChanged;

  static const _thumbDuration = Duration(milliseconds: 250);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final roles = UserRole.values;
    final selectedIndex = roles.indexOf(selected);

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: AppColors.lightGray.withValues(alpha: 0.2),
        ),
      ),
      child: Stack(
        children: [
          // Thumb deslizante que resalta el rol activo.
          Positioned.fill(
            child: AnimatedAlign(
              duration: _thumbDuration,
              curve: Curves.easeOutCubic,
              alignment: Alignment(-1 + selectedIndex * 2 / (roles.length - 1), 0),
              child: FractionallySizedBox(
                widthFactor: 1 / roles.length,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.cyan],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.45),
                        blurRadius: 16,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final role in roles)
                Expanded(
                  child: _RoleSegment(
                    role: role,
                    label: role.label(l10n),
                    isSelected: role == selected,
                    onTap: () => onChanged(role),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RoleSegment extends StatelessWidget {
  const _RoleSegment({
    required this.role,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final UserRole role;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = isSelected
        ? AppColors.white
        : AppColors.lightGray.withValues(alpha: 0.7);

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (role.assetIcon != null)
                Image.asset(
                  role.assetIcon!,
                  width: 26,
                  height: 26,
                  color: foreground,
                )
              else
                Icon(role.icon, color: foreground, size: 26),
              const SizedBox(height: 6),
              // FittedBox + scaleDown: la etiqueta se reduce lo justo para
              // caber en el segmento; nunca se trunca ni desborda el relleno.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: foreground,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w400,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
