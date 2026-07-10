import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Contador circular de mensajes no leídos con entrada elástica y cambio de
/// número animado. Con `count == 0` se encoge hasta desaparecer.
class ChatUnreadBadge extends StatelessWidget {
  const ChatUnreadBadge({super.key, required this.count, this.borderColor});

  final int count;

  /// Borde opcional para separar el badge del fondo (p. ej. sobre el navbar).
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final label = count > 9 ? '9+' : '$count';

    return AnimatedScale(
      scale: count > 0 ? 1 : 0,
      duration: const Duration(milliseconds: 280),
      curve: count > 0 ? Curves.easeOutBack : Curves.easeIn,
      child: Container(
        constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
        padding: const EdgeInsets.symmetric(horizontal: 5),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
          border: borderColor != null
              ? Border.all(color: borderColor!, width: 2)
              : null,
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          transitionBuilder: (child, animation) =>
              ScaleTransition(scale: animation, child: child),
          child: Text(
            label,
            key: ValueKey(label),
            style: const TextStyle(
              color: AppColors.white,
              fontWeight: FontWeight.bold,
              fontSize: 11,
            ),
          ),
        ),
      ),
    );
  }
}
