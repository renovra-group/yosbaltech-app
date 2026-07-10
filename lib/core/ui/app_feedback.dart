import 'package:flutter/material.dart';

import '../router/app_router.dart';
import '../theme/app_colors.dart';
import '../../l10n/app_localizations.dart';

/// Tipo visual del feedback global de la app.
enum AppFeedbackType { success, error, warning, info }

/// API global para mostrar mensajes de respuesta con modal e icono.
///
/// Uso típico desde cualquier pantalla:
/// ```dart
/// AppFeedback.success(context, message: l10n.contractDetailPriceUpdated);
/// AppFeedback.error(context, message: authErrorMessage(l10n, error));
/// ```
///
/// También se puede invocar sin `BuildContext` (p. ej. desde `app.dart`)
/// mediante [showGlobal], que usa [rootNavigatorKey].
abstract final class AppFeedback {
  static Future<void> success(
    BuildContext context, {
    required String message,
    String? title,
    bool autoDismiss = true,
  }) {
    return show(
      context,
      type: AppFeedbackType.success,
      message: message,
      title: title,
      autoDismiss: autoDismiss,
    );
  }

  static Future<void> error(
    BuildContext context, {
    required String message,
    String? title,
  }) {
    return show(
      context,
      type: AppFeedbackType.error,
      message: message,
      title: title,
    );
  }

  static Future<void> warning(
    BuildContext context, {
    required String message,
    String? title,
  }) {
    return show(
      context,
      type: AppFeedbackType.warning,
      message: message,
      title: title,
    );
  }

  static Future<void> info(
    BuildContext context, {
    required String message,
    String? title,
    bool autoDismiss = true,
  }) {
    return show(
      context,
      type: AppFeedbackType.info,
      message: message,
      title: title,
      autoDismiss: autoDismiss,
    );
  }

  /// Muestra el modal usando el navigator raíz (sin `BuildContext` local).
  static Future<void> showGlobal({
    required AppFeedbackType type,
    required String message,
    String? title,
    bool autoDismiss = false,
  }) {
    final context = rootNavigatorKey.currentContext;
    if (context == null || !context.mounted) return Future.value();
    return show(
      context,
      type: type,
      message: message,
      title: title,
      autoDismiss: autoDismiss,
    );
  }

  static Future<void> show(
    BuildContext context, {
    required AppFeedbackType type,
    required String message,
    String? title,
    bool autoDismiss = false,
  }) {
    if (!context.mounted) return Future.value();

    return showGeneralDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: AppColors.black.withValues(alpha: 0.55),
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return _AppFeedbackDialog(
          type: type,
          title: title,
          message: message,
          autoDismiss: autoDismiss,
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}

class _AppFeedbackDialog extends StatefulWidget {
  const _AppFeedbackDialog({
    required this.type,
    required this.message,
    this.title,
    this.autoDismiss = false,
  });

  final AppFeedbackType type;
  final String message;
  final String? title;
  final bool autoDismiss;

  @override
  State<_AppFeedbackDialog> createState() => _AppFeedbackDialogState();
}

class _AppFeedbackDialogState extends State<_AppFeedbackDialog> {
  @override
  void initState() {
    super.initState();
    if (widget.autoDismiss) {
      Future<void>.delayed(const Duration(milliseconds: 1800), () {
        if (!mounted) return;
        Navigator.of(context, rootNavigator: true).maybePop();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final style = _FeedbackStyle.fromType(widget.type);
    final title = widget.title ?? style.defaultTitle(l10n);

    return Center(
      child: Material(
        color: Colors.transparent,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.darkSurface,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: AppColors.white.withValues(alpha: 0.08),
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.black.withValues(alpha: 0.4),
                    blurRadius: 32,
                    offset: const Offset(0, 16),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Icono circular con color según el tipo.
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: style.color.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: style.color.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Icon(style.icon, size: 36, color: style.color),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.message,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.lightGray,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        onPressed: () =>
                            Navigator.of(context, rootNavigator: true).pop(),
                        style: FilledButton.styleFrom(
                          backgroundColor: style.color,
                          foregroundColor: AppColors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: Text(l10n.feedbackOk),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeedbackStyle {
  const _FeedbackStyle({
    required this.color,
    required this.icon,
    required this.defaultTitle,
  });

  final Color color;
  final IconData icon;
  final String Function(AppLocalizations l10n) defaultTitle;

  static _FeedbackStyle fromType(AppFeedbackType type) {
    return switch (type) {
      AppFeedbackType.success => _FeedbackStyle(
        color: AppColors.success,
        icon: Icons.check_rounded,
        defaultTitle: (l10n) => l10n.feedbackSuccessTitle,
      ),
      AppFeedbackType.error => _FeedbackStyle(
        color: const Color(0xFFEF4444),
        icon: Icons.error_outline_rounded,
        defaultTitle: (l10n) => l10n.feedbackErrorTitle,
      ),
      AppFeedbackType.warning => _FeedbackStyle(
        color: const Color(0xFFF59E0B),
        icon: Icons.warning_amber_rounded,
        defaultTitle: (l10n) => l10n.feedbackWarningTitle,
      ),
      AppFeedbackType.info => _FeedbackStyle(
        color: AppColors.cyan,
        icon: Icons.info_outline_rounded,
        defaultTitle: (l10n) => l10n.feedbackInfoTitle,
      ),
    };
  }
}
