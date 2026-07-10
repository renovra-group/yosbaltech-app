import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Ámbito de shimmer: un solo [AnimationController] para todos los
/// [SkeletonBox] descendientes.
class SkeletonScope extends StatefulWidget {
  const SkeletonScope({super.key, required this.child});

  final Widget child;

  static Animation<double>? of(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<_SkeletonScopeData>()
        ?.animation;
  }

  @override
  State<SkeletonScope> createState() => _SkeletonScopeState();
}

class _SkeletonScopeState extends State<SkeletonScope>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _SkeletonScopeData(animation: _controller, child: widget.child);
  }
}

class _SkeletonScopeData extends InheritedWidget {
  const _SkeletonScopeData({required this.animation, required super.child});

  final Animation<double> animation;

  @override
  bool updateShouldNotify(_SkeletonScopeData oldWidget) =>
      animation != oldWidget.animation;
}

/// Bloque de skeleton con shimmer suave sobre el fondo oscuro de la marca.
///
/// Si hay un [SkeletonScope] ancestro, reutiliza su animación; si no, crea
/// la suya (útil para usos aislados).
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 14,
    this.borderRadius = 8,
    this.shape = BoxShape.rectangle,
  });

  final double? width;
  final double height;
  final double borderRadius;
  final BoxShape shape;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  AnimationController? _localController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scoped = SkeletonScope.of(context);
    if (scoped == null && _localController == null) {
      _localController = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1400),
      )..repeat();
    }
  }

  @override
  void dispose() {
    _localController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final animation = SkeletonScope.of(context) ?? _localController!;
    final base = AppColors.white.withValues(alpha: 0.06);
    final highlight = AppColors.white.withValues(alpha: 0.14);

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            shape: widget.shape,
            borderRadius: widget.shape == BoxShape.circle
                ? null
                : BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              begin: Alignment(-1.2 + 2.4 * animation.value, 0),
              end: Alignment(-0.2 + 2.4 * animation.value, 0),
              colors: [base, highlight, base],
              stops: const [0.25, 0.5, 0.75],
            ),
          ),
        );
      },
    );
  }
}
