import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_config.dart';
import 'core/router/app_router.dart';
import 'core/services/notification_service.dart';
import 'core/theme/app_theme.dart';
import 'core/ui/app_feedback.dart';
import 'features/notifications/application/notifications_provider.dart';
import 'features/notifications/domain/vendor_link_notification.dart';
import 'l10n/app_localizations.dart';

class YosbalTechApp extends ConsumerStatefulWidget {
  const YosbalTechApp({super.key});

  @override
  ConsumerState<YosbalTechApp> createState() => _YosbalTechAppState();
}

class _YosbalTechAppState extends ConsumerState<YosbalTechApp> {
  @override
  void initState() {
    super.initState();
    // Registra el deep-link de push: al tocar una notificación navega a la
    // pantalla de vinculaciones y refresca las listas. Drena también cualquier
    // click recibido durante el arranque en frío.
    NotificationService.registerOpenHandler(_handleNotificationOpen);
  }

  void _handleNotificationOpen(String? action, String? linkId) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(appRouterProvider).go(AppRoutes.vendorLinks);
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);

    // Escucha los eventos en vivo (WebSocket) para avisar con el modal global.
    ref.listen<VendorLinkNotification?>(notificationsControllerProvider, (
      previous,
      next,
    ) {
      if (next == null) return;
      AppFeedback.showGlobal(
        type: AppFeedbackType.info,
        title: next.body.isNotEmpty ? next.title : null,
        message: next.body.isNotEmpty ? next.body : next.title,
      );
    });

    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      // i18n: inglés como idioma predeterminado (plantilla) y español.
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      // El branding de YosbalTech es oscuro; se fuerza el tema dark.
      themeMode: ThemeMode.dark,
      routerConfig: router,
    );
  }
}
