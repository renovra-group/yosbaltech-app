import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/application/user_role_provider.dart';
import '../../features/auth/application/vendor_auth_provider.dart';
import '../../features/auth/domain/user_role.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/vendor_register_screen.dart';
import '../../features/auth/presentation/vendor_verify_otp_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/legal/presentation/privacy_policy_screen.dart';
import '../../features/legal/presentation/terms_of_use_screen.dart';
import '../../features/map/presentation/map_screen.dart';
import '../../features/messaging/domain/chat_models.dart';
import '../../features/messaging/presentation/chat_room_screen.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../../features/vendor_dashboard/application/selected_company_provider.dart';
import '../../features/vendor_dashboard/presentation/contract_detail_screen.dart';
import '../../features/vendor_dashboard/presentation/select_company_screen.dart';
import '../../features/vendor_links/application/vendor_links_provider.dart';
import '../../features/vendor_links/presentation/vendor_links_screen.dart';
import '../../features/vendor_profile/presentation/vendor_profile_screen.dart';

/// Clave del navegador raíz, usada para navegar fuera del árbol de widgets
/// (p. ej. deep-link al tocar un push de OneSignal).
final rootNavigatorKey = GlobalKey<NavigatorState>();

abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String vendorRegister = '/vendor/register';
  static const String vendorVerify = '/vendor/verify';
  static const String vendorLinks = '/vendor/links';
  static const String vendorSelectCompany = '/vendor/select-company';
  static const String vendorProfile = '/vendor/profile';
  static const String vendorContractDetail = '/vendor/contracts/:contractId';
  static const String vendorContractSiteDetail =
      '/vendor/contracts/:contractId/sites/:siteId';
  static const String home = '/';
  static const String map = '/map';
  static const String chatRoom = '/chat/:conversationId';
  static const String privacyPolicy = '/legal/privacy-policy';
  static const String termsOfUse = '/legal/terms-of-use';

  static String vendorContract(String contractId) {
    return '/vendor/contracts/$contractId';
  }

  static String vendorContractSite(String contractId, String siteId) {
    return '/vendor/contracts/$contractId/sites/${Uri.encodeComponent(siteId)}';
  }

  static String chat(String conversationId) => '/chat/$conversationId';
}

/// Argumentos para la pantalla de verificación de OTP del vendor, pasados como
/// `extra` al navegar desde el registro.
class VendorVerifyArgs {
  const VendorVerifyArgs({required this.vendorAccountId, required this.email});

  final String vendorAccountId;
  final String email;
}

/// Reemplaza la ruta actual (`context.go`) de forma segura tras cerrar el
/// teclado/autofill y esperar un frame.
///
/// Navegar en el mismo frame en que un campo de texto pierde el foco provoca
/// dos errores al desmontar la pantalla:
///   - "A TextEditingController was used after being disposed" (el autofill
///     accede al controller ya liberado).
///   - "A RenderObject was still attached when attempting to deactivate" (la
///     ruta se reemplaza mientras el subárbol sigue adjunto/animando).
/// Diferir la navegación un frame deja que el teclado y el contexto de autofill
/// se desconecten antes de eliminar el subárbol.
void goAfterUnfocus(BuildContext context, String location, {Object? extra}) {
  FocusManager.instance.primaryFocus?.unfocus();
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (context.mounted) context.go(location, extra: extra);
  });
}

/// Página con transición de fade suave, usada entre splash, login y home.
CustomTransitionPage<void> _fadePage(GoRouterState state, Widget child) {
  return CustomTransitionPage(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 450),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      );
    },
  );
}

/// Página con transición de deslizamiento desde la derecha + fade, usada para
/// pantallas de detalle que se apilan (p. ej. la conversación del chat). Las
/// animaciones Hero (avatar del chat) vuelan por encima de esta transición.
CustomTransitionPage<void> _slidePage(GoRouterState state, Widget child) {
  return CustomTransitionPage(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 350),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.15, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.splash,
    redirect: (context, state) async {
      final path = state.uri.path;
      final isHome = path == AppRoutes.home;
      final isSelectCompany = path == AppRoutes.vendorSelectCompany;
      if ((!isHome && !isSelectCompany) ||
          ref.read(userRoleProvider) != UserRole.vendor) {
        return null;
      }

      final session = ref.read(vendorAuthControllerProvider).value;
      if (session == null) return AppRoutes.login;

      try {
        final links = await ref.read(vendorLinksProvider.future);
        final activeLinks = links
            .where((link) => link.isActive)
            .toList(growable: false);
        if (activeLinks.isEmpty) return AppRoutes.vendorLinks;

        final selected = ref.read(selectedCompanyProvider);
        final selectedIsActive =
            selected != null &&
            activeLinks.any(
              (link) =>
                  link.id == selected.id &&
                  link.subscriberId == selected.subscriberId,
            );
        if (isHome && !selectedIsActive) {
          return AppRoutes.vendorSelectCompany;
        }
        return null;
      } catch (_) {
        return AppRoutes.login;
      }
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        pageBuilder: (context, state) => _fadePage(state, const LoginScreen()),
      ),
      GoRoute(
        path: AppRoutes.vendorRegister,
        name: 'vendorRegister',
        pageBuilder: (context, state) =>
            _fadePage(state, const VendorRegisterScreen()),
      ),
      GoRoute(
        path: AppRoutes.vendorVerify,
        name: 'vendorVerify',
        pageBuilder: (context, state) {
          final args = state.extra as VendorVerifyArgs?;
          return _fadePage(
            state,
            VendorVerifyOtpScreen(
              vendorAccountId: args?.vendorAccountId ?? '',
              email: args?.email ?? '',
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.vendorLinks,
        name: 'vendorLinks',
        pageBuilder: (context, state) =>
            _fadePage(state, const VendorLinksScreen()),
      ),
      GoRoute(
        path: AppRoutes.vendorSelectCompany,
        name: 'vendorSelectCompany',
        pageBuilder: (context, state) =>
            _fadePage(state, const SelectCompanyScreen()),
      ),
      GoRoute(
        path: AppRoutes.vendorProfile,
        name: 'vendorProfile',
        pageBuilder: (context, state) =>
            _fadePage(state, const VendorProfileScreen()),
      ),
      GoRoute(
        path: AppRoutes.vendorContractDetail,
        name: 'vendorContractDetail',
        pageBuilder: (context, state) => _fadePage(
          state,
          ContractDetailScreen(
            contractId: state.pathParameters['contractId'] ?? '',
          ),
        ),
        routes: [
          GoRoute(
            path: 'sites/:siteId',
            name: 'vendorContractSite',
            pageBuilder: (context, state) => _fadePage(
              state,
              ContractSiteServicesScreen(
                contractId: state.pathParameters['contractId'] ?? '',
                siteId: Uri.decodeComponent(
                  state.pathParameters['siteId'] ?? '',
                ),
              ),
            ),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.home,
        name: 'home',
        pageBuilder: (context, state) => _fadePage(state, const HomeScreen()),
      ),
      GoRoute(
        path: AppRoutes.chatRoom,
        name: 'chatRoom',
        pageBuilder: (context, state) => _slidePage(
          state,
          ChatRoomScreen(
            conversationId: state.pathParameters['conversationId'] ?? '',
            conversation: state.extra as ChatConversation?,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.map,
        name: 'map',
        builder: (context, state) =>
            MapScreen(location: state.extra as MapLocationArgs?),
      ),
      GoRoute(
        path: AppRoutes.privacyPolicy,
        name: 'privacyPolicy',
        pageBuilder: (context, state) =>
            _fadePage(state, const PrivacyPolicyScreen()),
      ),
      GoRoute(
        path: AppRoutes.termsOfUse,
        name: 'termsOfUse',
        pageBuilder: (context, state) =>
            _fadePage(state, const TermsOfUseScreen()),
      ),
    ],
  );
});
