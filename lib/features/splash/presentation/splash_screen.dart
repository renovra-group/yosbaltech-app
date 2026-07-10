import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/application/user_role_provider.dart';
import '../../auth/application/vendor_auth_provider.dart';
import '../../auth/domain/user_role.dart';
import '../../auth/domain/vendor_session.dart';

/// Splash animado de YosbalTech.
///
/// Secuencia:
/// 1. El isotipo entra con un zoom elástico y un glow azul pulsante.
/// 2. Un barrido de luz cruza el isotipo.
/// 3. El logotipo "YOSBALTECH" aparece deslizándose con fade.
/// 4. Una barra de progreso sutil indica la carga y navega al login.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _introController;
  late final AnimationController _pulseController;

  // Fases de la animación de entrada.
  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _sweep;
  late final Animation<double> _wordmarkOpacity;
  late final Animation<Offset> _wordmarkSlide;
  late final Animation<double> _progress;

  static const Duration _introDuration = Duration(milliseconds: 2600);
  static const Duration _exitDelay = Duration(milliseconds: 350);

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: _introDuration,
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _logoScale = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.0, 0.35, curve: Curves.elasticOut),
    );

    _logoOpacity = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.0, 0.18, curve: Curves.easeOut),
    );

    _sweep = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.30, 0.55, curve: Curves.easeInOutCubic),
    );

    _wordmarkOpacity = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.45, 0.70, curve: Curves.easeOut),
    );

    _wordmarkSlide = Tween<Offset>(
      begin: const Offset(0, 0.6),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.45, 0.72, curve: Curves.easeOutCubic),
      ),
    );

    _progress = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.55, 1.0, curve: Curves.easeInOut),
    );

    _introController.forward().whenComplete(_goToNext);
  }

  /// Al terminar el splash, restaura la sesión persistida (si existe) y decide
  /// el destino: un vendor con sesión válida entra al flujo autenticado; en
  /// caso contrario se muestra el login.
  Future<void> _goToNext() async {
    await Future<void>.delayed(_exitDelay);
    if (!mounted) return;

    VendorSession? session;
    try {
      session = await ref.read(vendorAuthControllerProvider.future);
    } catch (_) {
      session = null;
    }
    if (!mounted) return;

    if (session != null && session.refreshToken.isNotEmpty) {
      // Restauramos el rol de vendedor y dejamos que el guard del router
      // decida entre home (con vínculo activo) y el onboarding de vinculación.
      ref.read(userRoleProvider.notifier).select(UserRole.vendor);
      context.go(AppRoutes.home);
    } else {
      context.go(AppRoutes.login);
    }
  }

  @override
  void dispose() {
    _introController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final logoSize = math.min(size.width * 0.42, 220.0);

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _BackgroundGlow(),
          SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 3),
                // Isotipo con glow pulsante y barrido de luz.
                RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: Listenable.merge(
                      [_introController, _pulseController],
                    ),
                    builder: (context, child) {
                      final pulse = Curves.easeInOut
                          .transform(_pulseController.value);
                      return Opacity(
                        opacity: _logoOpacity.value,
                        child: Transform.scale(
                          scale: 0.6 + 0.4 * _logoScale.value,
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.25 + 0.20 * pulse,
                                  ),
                                  blurRadius: 60 + 30 * pulse,
                                  spreadRadius: 8 + 6 * pulse,
                                ),
                              ],
                            ),
                            child: _LightSweep(
                              progress: _sweep.value,
                              child: child!,
                            ),
                          ),
                        ),
                      );
                    },
                    child: Semantics(
                      label: 'Logo de YosbalTech',
                      image: true,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(32),
                        child: Image.asset(
                          'assets/isotipo.png',
                          width: logoSize,
                          height: logoSize,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 36),
                // Logotipo (wordmark) con slide + fade.
                FadeTransition(
                  opacity: _wordmarkOpacity,
                  child: SlideTransition(
                    position: _wordmarkSlide,
                    child: Semantics(
                      label: 'YosbalTech',
                      child: Image.asset(
                        'assets/nombre_logo.png',
                        width: math.min(size.width * 0.62, 320.0),
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
                const Spacer(flex: 2),
                // Barra de progreso minimalista.
                AnimatedBuilder(
                  animation: _progress,
                  builder: (context, _) => _ProgressLine(
                    value: _progress.value,
                    width: math.min(size.width * 0.4, 180.0),
                  ),
                ),
                const SizedBox(height: 16),
                FadeTransition(
                  opacity: _wordmarkOpacity,
                  child: Text(
                    'Technology that builds solutions',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.lightGray.withValues(alpha: 0.7),
                          letterSpacing: 1.2,
                        ),
                  ),
                ),
                const Spacer(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Resplandor radial fijo detrás del contenido.
class _BackgroundGlow extends StatelessWidget {
  const _BackgroundGlow();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.2),
          radius: 1.1,
          colors: [
            AppColors.darkSurface.withValues(alpha: 0.9),
            AppColors.darkBackground,
          ],
        ),
      ),
    );
  }
}

/// Barrido de luz diagonal que cruza al hijo una sola vez.
class _LightSweep extends StatelessWidget {
  const _LightSweep({required this.progress, required this.child});

  final double progress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (progress <= 0 || progress >= 1) return child;

    return ShaderMask(
      blendMode: BlendMode.srcATop,
      shaderCallback: (bounds) {
        final dx = (progress * 2 - 1) * bounds.width * 1.5;
        return LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.transparent,
            Colors.white.withValues(alpha: 0.35),
            Colors.transparent,
          ],
          stops: const [0.35, 0.5, 0.65],
          transform: _SlideGradientTransform(dx),
        ).createShader(bounds);
      },
      child: child,
    );
  }
}

class _SlideGradientTransform extends GradientTransform {
  const _SlideGradientTransform(this.dx);

  final double dx;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(dx, 0, 0);
  }
}

/// Línea de progreso con degradado de marca.
class _ProgressLine extends StatelessWidget {
  const _ProgressLine({required this.value, required this.width});

  final double value;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: 3,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: Stack(
          children: [
            Container(color: AppColors.darkSurface),
            FractionallySizedBox(
              widthFactor: value.clamp(0.0, 1.0),
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.primary, AppColors.cyan],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
