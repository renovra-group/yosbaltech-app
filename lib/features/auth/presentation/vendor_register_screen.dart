import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_feedback.dart';
import '../../../l10n/app_localizations.dart';
import '../application/vendor_auth_provider.dart';
import 'auth_error_messages.dart';

/// Pantalla de auto-registro del vendor (`POST /vendor-auth/register`).
///
/// Recoge los datos del contacto, crea la cuenta (que dispara el envío del OTP)
/// y navega a la verificación de email con el `vendorAccountId`.
class VendorRegisterScreen extends ConsumerStatefulWidget {
  const VendorRegisterScreen({super.key});

  @override
  ConsumerState<VendorRegisterScreen> createState() =>
      _VendorRegisterScreenState();
}

class _VendorRegisterScreenState extends ConsumerState<VendorRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();

  bool _obscurePassword = true;
  bool _submitting = false;
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  static final _emailRegExp = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$');

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context)!;
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) {
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }

    setState(() => _submitting = true);
    try {
      final result = await ref
          .read(vendorAuthControllerProvider.notifier)
          .register(
            email: _emailController.text.trim(),
            password: _passwordController.text,
            contactFirstName: _firstNameController.text.trim(),
            contactLastName: _lastNameController.text.trim(),
            phone: _phoneController.text.trim(),
          );
      if (!mounted) return;
      await AppFeedback.success(context, message: l10n.registrationSuccess);
      if (!mounted) return;
      // No reseteamos _submitting: la pantalla se desmonta al navegar.
      goAfterUnfocus(
        context,
        AppRoutes.vendorVerify,
        extra: VendorVerifyArgs(
          vendorAccountId: result.vendorAccountId,
          email: result.email,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      await AppFeedback.error(
        context,
        message: authErrorMessage(l10n, error),
      );
      setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.white,
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Form(
            key: _formKey,
            autovalidateMode: _autovalidateMode,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.vendorRegisterTitle,
                  style: textTheme.titleLarge?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.vendorRegisterSubtitle,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.lightGray.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 20),
                _ManualRegisterInfoCard(l10n: l10n),
                const SizedBox(height: 24),
                TextFormField(
                  key: const Key('register_email'),
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  decoration: InputDecoration(labelText: l10n.emailLabel),
                  validator: (value) {
                    final email = value?.trim() ?? '';
                    if (email.isEmpty) return l10n.emailRequired;
                    if (!_emailRegExp.hasMatch(email)) return l10n.emailInvalid;
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('register_password'),
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  decoration: InputDecoration(
                    labelText: l10n.passwordLabel,
                    suffixIcon: IconButton(
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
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
                    if (value.length < 8) return l10n.passwordMinLength;
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: const Key('register_first_name'),
                        controller: _firstNameController,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.words,
                        autofillHints: const [AutofillHints.givenName],
                        decoration: InputDecoration(
                          labelText: l10n.contactFirstNameLabel,
                        ),
                        validator: (value) =>
                            (value == null || value.trim().isEmpty)
                            ? l10n.contactFirstNameRequired
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        key: const Key('register_last_name'),
                        controller: _lastNameController,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.words,
                        autofillHints: const [AutofillHints.familyName],
                        decoration: InputDecoration(
                          labelText: l10n.contactLastNameLabel,
                        ),
                        validator: (value) =>
                            (value == null || value.trim().isEmpty)
                            ? l10n.contactLastNameRequired
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('register_phone'),
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.telephoneNumber],
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(labelText: l10n.phoneLabel),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? l10n.phoneRequired
                      : null,
                ),
                const SizedBox(height: 28),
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
                      : Text(l10n.registerButton),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      l10n.haveAccountPrompt,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.lightGray.withValues(alpha: 0.7),
                      ),
                    ),
                    TextButton(
                      onPressed: _submitting
                          ? null
                          : () => context.go(AppRoutes.login),
                      child: Text(
                        l10n.signInLink,
                        style: const TextStyle(
                          color: AppColors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ManualRegisterInfoCard extends StatelessWidget {
  const _ManualRegisterInfoCard({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.08)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.person_add_alt_1_outlined,
                    color: AppColors.cyan,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.vendorRegisterManualFlowTitle,
                    style: textTheme.titleSmall?.copyWith(
                      color: AppColors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              l10n.vendorRegisterManualFlowDescription,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.lightGray.withValues(alpha: 0.74),
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
