import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_feedback.dart';
import '../../../l10n/app_localizations.dart';
import '../application/vendor_auth_provider.dart';
import 'auth_error_messages.dart';

/// Pantalla de verificación del OTP (`POST /vendor-auth/verify-email`).
///
/// Recibe el `vendorAccountId` y el email del registro; al verificar el código
/// obtiene los tokens (auto-login) y navega al onboarding de vinculación.
/// Permite reenviar el código con un cooldown de 60 s (ver guía §2.3).
class VendorVerifyOtpScreen extends ConsumerStatefulWidget {
  const VendorVerifyOtpScreen({
    super.key,
    required this.vendorAccountId,
    required this.email,
  });

  final String vendorAccountId;
  final String email;

  @override
  ConsumerState<VendorVerifyOtpScreen> createState() =>
      _VendorVerifyOtpScreenState();
}

class _VendorVerifyOtpScreenState extends ConsumerState<VendorVerifyOtpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();

  bool _verifying = false;
  bool _resending = false;
  int _cooldown = 0;
  Timer? _cooldownTimer;
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  static const _resendCooldownSeconds = 60;

  @override
  void initState() {
    super.initState();
    // Tras llegar del registro ya se envió un OTP; arrancamos el cooldown.
    _startCooldown();
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldown = _resendCooldownSeconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_cooldown <= 1) {
        timer.cancel();
        if (mounted) setState(() => _cooldown = 0);
      } else {
        if (mounted) setState(() => _cooldown -= 1);
      }
    });
  }

  Future<void> _verify() async {
    final l10n = AppLocalizations.of(context)!;
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) {
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }

    setState(() => _verifying = true);
    try {
      await ref
          .read(vendorAuthControllerProvider.notifier)
          .verifyEmail(
            vendorAccountId: widget.vendorAccountId,
            code: _codeController.text.trim(),
          );
      if (!mounted) return;
      // No reseteamos _verifying: la pantalla se desmonta al navegar.
      goAfterUnfocus(context, AppRoutes.vendorLinks);
    } catch (error) {
      if (!mounted) return;
      await AppFeedback.error(
        context,
        message: authErrorMessage(l10n, error),
      );
      setState(() => _verifying = false);
    }
  }

  Future<void> _resend() async {
    final l10n = AppLocalizations.of(context)!;
    if (_cooldown > 0 || _resending) return;

    setState(() => _resending = true);
    try {
      await ref
          .read(vendorAuthControllerProvider.notifier)
          .resendOtp(vendorAccountId: widget.vendorAccountId);
      if (!mounted) return;
      await AppFeedback.success(context, message: l10n.otpResent);
      _startCooldown();
    } catch (error) {
      if (!mounted) return;
      await AppFeedback.error(
        context,
        message: authErrorMessage(l10n, error),
      );
    } finally {
      if (mounted) setState(() => _resending = false);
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
                  l10n.verifyEmailTitle,
                  style: textTheme.titleLarge?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.verifyEmailSubtitle(widget.email),
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.lightGray.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 28),
                TextFormField(
                  key: const Key('verify_otp_code'),
                  controller: _codeController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  maxLength: 6,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(
                    letterSpacing: 8,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                  onFieldSubmitted: (_) => _verify(),
                  decoration: InputDecoration(
                    labelText: l10n.otpLabel,
                    counterText: '',
                  ),
                  validator: (value) {
                    final code = value?.trim() ?? '';
                    if (code.isEmpty) return l10n.otpRequired;
                    if (code.length != 6) return l10n.otpInvalidLength;
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _verifying ? null : _verify,
                  child: _verifying
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: AppColors.white,
                          ),
                        )
                      : Text(l10n.verifyButton),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: (_cooldown > 0 || _resending) ? null : _resend,
                  child: Text(
                    _cooldown > 0
                        ? l10n.resendOtpCooldown(_cooldown)
                        : l10n.resendOtpButton,
                    style: TextStyle(
                      color: _cooldown > 0
                          ? AppColors.lightGray.withValues(alpha: 0.5)
                          : AppColors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
