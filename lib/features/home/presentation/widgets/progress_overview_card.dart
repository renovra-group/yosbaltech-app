import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';

/// Tarjeta destacada del dashboard con el anillo de avance global y la
/// leyenda de tareas (completadas / en curso / pendientes).
class ProgressOverviewCard extends StatelessWidget {
  const ProgressOverviewCard({
    super.key,
    required this.progress,
    required this.completed,
    required this.inProgress,
    required this.pending,
  });

  /// Avance global, entre 0 y 1.
  final double progress;

  final int completed;
  final int inProgress;
  final int pending;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        // Tarjeta héroe: gradiente sutil sobre la superficie oscura con
        // borde azul tenue para que destaque del resto de tarjetas.
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.darkSurface,
            AppColors.primary.withValues(alpha: 0.12),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          _ProgressRing(progress: progress, label: l10n.homeProgressLabel),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              children: [
                _LegendRow(
                  color: AppColors.success,
                  label: l10n.homeCompleted,
                  value: completed,
                ),
                const SizedBox(height: 12),
                _LegendRow(
                  color: AppColors.primary,
                  label: l10n.homeInProgress,
                  value: inProgress,
                ),
                const SizedBox(height: 12),
                _LegendRow(
                  color: AppColors.lightGray,
                  label: l10n.homePending,
                  value: pending,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Anillo circular con el porcentaje de avance en el centro.
class _ProgressRing extends StatelessWidget {
  const _ProgressRing({required this.progress, required this.label});

  final double progress;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final percent = (progress * 100).round();

    return Semantics(
      label: '$label $percent%',
      child: SizedBox.square(
        dimension: 110,
        child: Stack(
          fit: StackFit.expand,
          alignment: Alignment.center,
          children: [
            CircularProgressIndicator(
              value: progress,
              strokeWidth: 10,
              strokeCap: StrokeCap.round,
              color: AppColors.primary,
              backgroundColor: AppColors.white.withValues(alpha: 0.08),
            ),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$percent%',
                  style: textTheme.titleLarge?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.lightGray.withValues(alpha: 0.7),
                    letterSpacing: 2,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Fila de la leyenda: punto de color, etiqueta y valor.
class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.lightGray.withValues(alpha: 0.85),
            ),
          ),
        ),
        Text(
          '$value',
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
