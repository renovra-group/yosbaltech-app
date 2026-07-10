import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Tarjeta de métrica del dashboard: valor grande, etiqueta y un dato
/// secundario destacado (p. ej. "12 / Proyectos activos / +2 este mes").
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.value,
    required this.label,
    required this.highlight,
  });

  /// Valor principal de la métrica.
  final String value;

  /// Descripción de la métrica.
  final String label;

  /// Dato secundario en color de acento.
  final String highlight;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: textTheme.headlineSmall?.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.lightGray.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            highlight,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.cyan,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
