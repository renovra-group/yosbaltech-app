import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:yosbaltech_app/app.dart';
import 'package:yosbaltech_app/features/auth/application/user_role_provider.dart';
import 'package:yosbaltech_app/features/auth/domain/user_role.dart';
import 'package:yosbaltech_app/features/home/presentation/widgets/vendor_bottom_nav.dart';
import 'package:yosbaltech_app/l10n/app_localizations.dart';

/// Simula `flutter_secure_storage` para que el arranque no dependa del canal
/// de plataforma: sin sesión persistida, la app pasa el splash y muestra el
/// login. (El splash restaura la sesión guardada antes de navegar).
void _mockSecureStorage() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
    (call) async => call.method == 'readAll' ? <String, String>{} : null,
  );
}

/// Avanza la app más allá del splash animado hasta llegar al login.
Future<void> pumpPastSplash(WidgetTester tester) async {
  _mockSecureStorage();
  await tester.pumpWidget(const ProviderScope(child: YosbalTechApp()));
  // El splash tiene un pulso que se repite; se avanza un tiempo fijo hasta
  // que navega y luego se asienta la transición de fade.
  await tester.pump(const Duration(seconds: 4));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('La app arranca y muestra el login tras el splash',
      (tester) async {
    await pumpPastSplash(tester);

    // Locale por defecto en tests: inglés (idioma plantilla).
    // "Login" aparece como título de sección y como botón.
    expect(find.text('Login'), findsNWidgets(2));
    expect(find.text('Choose your profile'), findsOneWidget);
    expect(find.text('Customer'), findsOneWidget);
    expect(find.text('Vendor'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);
    expect(find.text('Terms of Use (EULA)'), findsOneWidget);
    expect(find.text('Privacy Policy'), findsOneWidget);
  });

  testWidgets('El login valida y navega al home', (tester) async {
    await pumpPastSplash(tester);

    await tester.enterText(
      find.byKey(const Key('login_email')),
      'user@yosbaltech.com',
    );
    await tester.enterText(find.byKey(const Key('login_password')), 'secret');
    // El botón puede quedar bajo el fold en el viewport del test.
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Login'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Login'));
    await tester.pumpAndSettle();

    // El home es el dashboard "Panel" (locale de tests: inglés).
    expect(find.text('Hi, Yosbal'), findsOneWidget);
    expect(find.text('My projects'), findsOneWidget);
    expect(find.text('Residencial Mirador'), findsOneWidget);
  });

  testWidgets('Un correo inválido muestra el error de validación',
      (tester) async {
    await pumpPastSplash(tester);

    await tester.enterText(
      find.byKey(const Key('login_email')),
      'no-es-un-correo',
    );
    await tester.enterText(find.byKey(const Key('login_password')), 'secret');
    // El botón puede quedar bajo el fold en el viewport del test.
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Login'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Login'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email'), findsOneWidget);
  });

  test('userRoleProvider arranca en customer y permite cambiar de rol', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(userRoleProvider), UserRole.customer);

    container.read(userRoleProvider.notifier).select(UserRole.admin);
    expect(container.read(userRoleProvider), UserRole.admin);
  });

  testWidgets('VendorBottomNav muestra los 5 destinos correctamente incluyendo Pagos', (tester) async {
    int tappedIndex = -1;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        home: Scaffold(
          bottomNavigationBar: VendorBottomNav(
            currentIndex: 0,
            onTap: (index) => tappedIndex = index,
          ),
        ),
      ),
    );

    // Debe mostrar los destinos
    expect(find.text('Inicio'), findsOneWidget);
    expect(find.byIcon(Icons.event_note_outlined), findsOneWidget);
    expect(find.byIcon(Icons.payments_outlined), findsOneWidget);
    expect(find.byIcon(Icons.chat_bubble_outline), findsOneWidget);
    expect(find.byIcon(Icons.smart_toy_outlined), findsOneWidget);

    // Al tocar la pestaña de pagos (índice 2), debe invocar onTap con 2
    await tester.tap(find.byIcon(Icons.payments_outlined));
    expect(tappedIndex, 2);
  });
}
