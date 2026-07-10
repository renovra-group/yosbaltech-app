import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Tres puntos que suben y bajan en oleada: indicador de "escribiendo…".
class ChatTypingDots extends StatefulWidget {
  const ChatTypingDots({super.key, this.size = 6, this.color});

  final double size;
  final Color? color;

  @override
  State<ChatTypingDots> createState() => _ChatTypingDotsState();
}

class _ChatTypingDotsState extends State<ChatTypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? AppColors.cyan;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) SizedBox(width: widget.size * 0.6),
              _Dot(
                progress: CurvedAnimation(
                  parent: _controller,
                  curve: Interval(i * 0.18, 0.6 + i * 0.18, curve: Curves.easeInOut),
                ).value,
                size: widget.size,
                color: color,
              ),
            ],
          ],
        );
      },
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.progress, required this.size, required this.color});

  /// Progreso 0→1 de la oleada de este punto.
  final double progress;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    // Sube y baja (parábola) con opacidad ligada al movimiento.
    final wave = 1 - (2 * progress - 1).abs();
    return Transform.translate(
      offset: Offset(0, -3 * wave),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.45 + 0.55 * wave),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
