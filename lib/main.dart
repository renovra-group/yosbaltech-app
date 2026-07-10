import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Carga las variables de entorno (.env.<entorno>) antes de los servicios.
  await AppConfig.load();

  await NotificationService.init();

  runApp(const ProviderScope(child: YosbalTechApp()));
}
