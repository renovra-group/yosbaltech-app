import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_feedback.dart';
import '../../../l10n/app_localizations.dart';
import '../application/user_role_provider.dart';
import '../application/vendor_auth_provider.dart';
import '../domain/user_role.dart';
import 'auth_error_messages.dart';
import 'widgets/role_selector.dart';

/// Pantalla de inicio de sesión.
///
/// Sigue la referencia de diseño: todo sobre el fondo oscuro de marca, con
/// el isotipo y saludo arriba, el selector de rol (Customer / Vendor /
/// Admin), título "Login" centrado, campos tipo píldora, botón píldora,
/// "Forgot Password?" centrado y el footer legal (EULA / Privacy Policy).
///
/// Por ahora solo valida localmente y navega al home; la autenticación
/// real se integrará cuando exista backend.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _submitting = false;
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  // Validación ligera de formato de correo.
  static final _emailRegExp = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$');

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) {
      // A partir del primer intento fallido se revalida mientras escribe.
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }

    final role = ref.read(userRoleProvider);
    // Customer/Admin: aún sin backend, navegan directo al home (flujo local).
    if (role != UserRole.vendor) {
      goAfterUnfocus(context, AppRoutes.home);
      return;
    }

    // Vendor: login real contra el backend (`/vendor-auth/login`).
    final l10n = AppLocalizations.of(context)!;
    setState(() => _submitting = true);
    try {
      await ref
          .read(vendorAuthControllerProvider.notifier)
          .login(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
      if (!mounted) return;
      // No reseteamos _submitting: la pantalla se va a desmontar al navegar.
      // El router decidirá entre vinculación, selección de empresa o dashboard.
      goAfterUnfocus(context, AppRoutes.home);
    } catch (error) {
      if (!mounted) return;
      await AppFeedback.error(
        context,
        message: authErrorMessage(l10n, error),
      );
      setState(() => _submitting = false);
    }
  }

  void _showComingSoon() {
    // TODO: recuperación de contraseña y documentos legales reales.
    final l10n = AppLocalizations.of(context)!;
    AppFeedback.info(context, message: l10n.comingSoon);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final selectedRole = ref.watch(userRoleProvider);
    // Con el teclado abierto compactamos el header para ganar espacio.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      body: SafeArea(
        // Todo el contenido se desplaza junto: así el proceso de login dispone
        // de toda la altura y el footer legal deja de "robar" espacio fijo.
        // Con LayoutBuilder + ConstrainedBox + IntrinsicHeight el footer queda
        // anclado al fondo cuando sobra espacio y se desplaza cuando no cabe.
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _LoginHeader(l10n: l10n, compact: keyboardOpen),
                      Form(
                        key: _formKey,
                        autovalidateMode: _autovalidateMode,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              l10n.chooseProfile,
                              textAlign: TextAlign.center,
                              style: textTheme.titleMedium?.copyWith(
                                color: AppColors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 14),
                            RoleSelector(
                              selected: selectedRole,
                              onChanged: ref
                                  .read(userRoleProvider.notifier)
                                  .select,
                            ),
                            const SizedBox(height: 32),
                            Text(
                              l10n.loginTitle,
                              textAlign: TextAlign.center,
                              style: textTheme.titleLarge?.copyWith(
                                color: AppColors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 20),
                            TextFormField(
                              key: const Key('login_email'),
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                              decoration: InputDecoration(
                                labelText: l10n.emailLabel,
                              ),
                              validator: (value) {
                                final email = value?.trim() ?? '';
                                if (email.isEmpty) return l10n.emailRequired;
                                if (!_emailRegExp.hasMatch(email)) {
                                  return l10n.emailInvalid;
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              key: const Key('login_password'),
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [AutofillHints.password],
                              onFieldSubmitted: (_) => _submit(),
                              decoration: InputDecoration(
                                labelText: l10n.passwordLabel,
                                suffixIcon: IconButton(
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return l10n.passwordRequired;
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 24),
                            FilledButton(
                              onPressed: _submitting ? null : _submit,
                              child: _submitting
                                  ? const SizedBox(
                                      height: 22,
                                      width: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: AppColors.white,
                                      ),
                                    )
                                  : Text(l10n.loginButton),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: _showComingSoon,
                              child: Text(
                                l10n.forgotPassword,
                                style: const TextStyle(
                                  color: AppColors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            // Opciones específicas del rol vendedor: social
                            // login (placeholder) y acceso al registro.
                            if (selectedRole == UserRole.vendor) ...[
                              const SizedBox(height: 8),
                              _OrDivider(label: l10n.orDivider),
                              const SizedBox(height: 16),
                              _SocialButton(
                                assetIcon: 'assets/icons/google.png',
                                label: l10n.continueWithGoogle,
                                onPressed: _submitting ? null : _showComingSoon,
                              ),
                              const SizedBox(height: 12),
                              _SocialButton(
                                icon: Icons.apple,
                                label: l10n.continueWithApple,
                                onPressed: _submitting ? null : _showComingSoon,
                              ),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    l10n.noAccountPrompt,
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: AppColors.lightGray.withValues(
                                        alpha: 0.7,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: _submitting
                                        ? null
                                        : () => context.go(
                                            AppRoutes.vendorRegister,
                                          ),
                                    child: Text(
                                      l10n.signUpLink,
                                      style: const TextStyle(
                                        color: AppColors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      // Empuja el footer al fondo cuando el contenido no llena
                      // la pantalla; con poco espacio, todo se desplaza.
                      const SizedBox(height: 16),
                      const Spacer(),
                      _LegalFooter(
                        l10n: l10n,
                        onTermsTap: () => context.push(AppRoutes.termsOfUse),
                        onPrivacyTap: () =>
                            context.push(AppRoutes.privacyPolicy),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Header del login: isotipo centrado con glow sutil y saludo debajo.
///
/// En modo [compact] (teclado abierto) reduce el isotipo y los espacios para
/// dejar más área visible al formulario. Las transiciones se animan.
class _LoginHeader extends StatelessWidget {
  const _LoginHeader({required this.l10n, this.compact = false});

  final AppLocalizations l10n;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    const animDuration = Duration(milliseconds: 250);
    final logoSize = compact ? 56.0 : 96.0;

    return AnimatedPadding(
      duration: animDuration,
      curve: Curves.easeOut,
      padding: EdgeInsets.only(
        top: compact ? 16 : 36,
        bottom: compact ? 20 : 32,
      ),
      child: Column(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.35),
                  blurRadius: 32,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: animDuration,
                curve: Curves.easeOut,
                width: logoSize,
                height: logoSize,
                child: Image.asset('assets/isotipo.png', fit: BoxFit.contain),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.loginWelcome,
            textAlign: TextAlign.center,
            style: textTheme.headlineSmall?.copyWith(color: AppColors.white),
          ),
          // El subtítulo se oculta en compacto para ahorrar altura.
          AnimatedSize(
            duration: animDuration,
            curve: Curves.easeOut,
            child: compact
                ? const SizedBox(width: double.infinity)
                : _HeaderSubtitle(l10n: l10n, textTheme: textTheme),
          ),
        ],
      ),
    );
  }
}

/// Subtítulo del header ("Inicia sesión para continuar"), extraído para poder
/// mostrarlo/ocultarlo con [AnimatedSize] sin duplicar estilos.
class _HeaderSubtitle extends StatelessWidget {
  const _HeaderSubtitle({required this.l10n, required this.textTheme});

  final AppLocalizations l10n;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 6),
        Text(
          l10n.loginSubtitle,
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.lightGray.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }
}

/// Separador con etiqueta ("o") entre el login por correo y el social login.
class _OrDivider extends StatelessWidget {
  const _OrDivider({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final lineColor = AppColors.lightGray.withValues(alpha: 0.25);
    return Row(
      children: [
        Expanded(child: Divider(color: lineColor)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: AppColors.lightGray.withValues(alpha: 0.7),
            ),
          ),
        ),
        Expanded(child: Divider(color: lineColor)),
      ],
    );
  }
}

/// Botón de proveedor social (Google/Apple). Por ahora es un placeholder:
/// muestra "Próximamente" hasta que el backend soporte OAuth.
class _SocialButton extends StatelessWidget {
  const _SocialButton({
    this.icon,
    this.assetIcon,
    required this.label,
    required this.onPressed,
  }) : assert(
         icon != null || assetIcon != null,
         'Se requiere icon o assetIcon',
       );

  /// Icono Material (p. ej. Apple).
  final IconData? icon;

  /// Ruta a un asset que reemplaza el icono Material (p. ej. logo de Google,
  /// que conserva sus colores originales).
  final String? assetIcon;

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.white,
        side: BorderSide(color: AppColors.lightGray.withValues(alpha: 0.3)),
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      icon: assetIcon != null
          ? Image.asset(assetIcon!, width: 22, height: 22)
          : Icon(icon, size: 24),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}

/// Footer legal: "Terms of Use (EULA) · Privacy Policy", subrayados como
/// en la referencia de diseño.
class _LegalFooter extends StatelessWidget {
  const _LegalFooter({
    required this.l10n,
    required this.onTermsTap,
    required this.onPrivacyTap,
  });

  final AppLocalizations l10n;
  final VoidCallback onTermsTap;
  final VoidCallback onPrivacyTap;

  @override
  Widget build(BuildContext context) {
    final linkStyle = Theme.of(context).textTheme.labelMedium?.copyWith(
      color: AppColors.white,
      fontWeight: FontWeight.w600,
      decoration: TextDecoration.underline,
      decorationColor: AppColors.white,
    );

    final separatorStyle = TextStyle(
      color: AppColors.lightGray.withValues(alpha: 0.7),
    );

    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 16),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 6,
        children: [
          InkWell(
            onTap: onTermsTap,
            child: Text(l10n.termsOfUse, style: linkStyle),
          ),
          Text('·', style: separatorStyle),
          InkWell(
            onTap: onPrivacyTap,
            child: Text(l10n.privacyPolicy, style: linkStyle),
          ),
        ],
      ),
    );
  }
}
