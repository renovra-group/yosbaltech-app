import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Tarjeta de proyecto: nombre, fase actual con porcentaje y barra de avance.
class ProjectCard extends StatelessWidget {
  const ProjectCard({
    super.key,
    required this.name,
    required this.stage,
    required this.progress,
    this.accentColor = AppColors.primary,
    this.onTap,
    this.swipeHint,
    this.hintIcon = Icons.swipe_rounded,
    this.statusLabel,
    this.statusColor,
  });

  /// Nombre del proyecto.
  final String name;

  /// Fase actual de la obra (p. ej. "Obra gris").
  final String stage;

  /// Avance del proyecto, entre 0 y 1.
  final double progress;

  /// Color de la barra y el porcentaje.
  final Color accentColor;

  final VoidCallback? onTap;

  /// Pista visual de que la tarjeta se puede deslizar.
  final String? swipeHint;

  /// Ícono de la pista (por defecto gesto de swipe).
  final IconData hintIcon;

  /// Etiqueta de estado; si se define, se muestra como chip de estado.
  final String? statusLabel;

  /// Color del chip de estado (por defecto [accentColor]).
  final Color? statusColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final percent = (progress * 100).round();
    final hasStatus = statusLabel != null;

    return Material(
      color: AppColors.darkSurface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.white.withValues(alpha: 0.06)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyLarge?.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (hasStatus)
                    _CardStatusChip(
                      label: statusLabel!,
                      color: statusColor ?? accentColor,
                    )
                  else
                    Flexible(
                      child: Text.rich(
                        TextSpan(
                          text: '$stage · ',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.lightGray.withValues(alpha: 0.75),
                          ),
                          children: [
                            TextSpan(
                              text: '$percent%',
                              style: TextStyle(
                                color: accentColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                      ),
                    ),
                ],
              ),
              if (hasStatus) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (stage.isNotEmpty)
                      Expanded(
                        child: Text(
                          stage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.lightGray.withValues(alpha: 0.7),
                          ),
                        ),
                      )
                    else
                      const Spacer(),
                    Text(
                      '$percent%',
                      style: textTheme.bodySmall?.copyWith(
                        color: accentColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  color: accentColor,
                  backgroundColor: AppColors.white.withValues(alpha: 0.08),
                ),
              ),
              if (swipeHint != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      hintIcon,
                      size: 14,
                      color: AppColors.cyan.withValues(alpha: 0.85),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        swipeHint!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.cyan.withValues(alpha: 0.85),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Chip que muestra el estado actual del contrato en la tarjeta.
class _CardStatusChip extends StatelessWidget {
  const _CardStatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
