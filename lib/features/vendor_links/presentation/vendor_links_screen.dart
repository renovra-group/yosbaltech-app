import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_feedback.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/auth_error_messages.dart';
import '../application/vendor_links_provider.dart';
import '../domain/vendor_link_models.dart';

/// Paso obligatorio para que el vendor solicite o acepte activación con una
/// empresa Yosbal antes de entrar al panel operativo.
class VendorLinksScreen extends ConsumerStatefulWidget {
  const VendorLinksScreen({super.key});

  @override
  ConsumerState<VendorLinksScreen> createState() => _VendorLinksScreenState();
}

class _VendorLinksScreenState extends ConsumerState<VendorLinksScreen> {
  final _searchController = TextEditingController();
  Timer? _searchDebounce;
  String _search = '';

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _search = value.trim());
    });
  }

  Future<void> _requestAccess(SubscriberDirectoryItem item) async {
    final l10n = AppLocalizations.of(context)!;
    final message = await _showMessageDialog(item.companyName);
    if (message == null) return;

    try {
      await ref
          .read(vendorLinksControllerProvider.notifier)
          .request(subscriberId: item.id, message: message);
      if (!mounted) return;
      await AppFeedback.success(
        context,
        message: l10n.vendorLinksRequestSent,
      );
    } catch (error) {
      if (!mounted) return;
      await _showError(error);
    }
  }

  Future<void> _acceptInvite(VendorLink link) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await ref.read(vendorLinksControllerProvider.notifier).accept(link.id);
      if (!mounted) return;
      await AppFeedback.success(
        context,
        message: l10n.vendorLinksInviteAccepted,
      );
    } catch (error) {
      if (!mounted) return;
      await _showError(error);
    }
  }

  Future<void> _cancelInvite(VendorLink link) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await ref.read(vendorLinksControllerProvider.notifier).cancel(link.id);
      if (!mounted) return;
      await AppFeedback.success(
        context,
        message: l10n.vendorLinksInviteCancelled,
      );
    } catch (error) {
      if (!mounted) return;
      await _showError(error);
    }
  }

  Future<String?> _showMessageDialog(String companyName) {
    // El diálogo es un StatefulWidget dueño de su TextEditingController:
    // liberarlo con `.whenComplete` lo destruía mientras la animación de
    // cierre del diálogo seguía renderizando el TextField (crash "used after
    // being disposed" + "RenderObject was still attached").
    return showDialog<String>(
      context: context,
      builder: (context) => _RequestMessageDialog(companyName: companyName),
    );
  }

  Future<void> _showError(Object error) {
    final l10n = AppLocalizations.of(context)!;
    return AppFeedback.error(
      context,
      message: authErrorMessage(l10n, error),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final hasActiveLink = ref.watch(hasActiveLinkProvider);
    final vendorLinks = ref.watch(vendorLinksProvider);
    final pendingRequestCount = vendorLinks.maybeWhen(
      data: (links) =>
          links.where((link) => link.status == LinkStatus.pending).length,
      orElse: () => 0,
    );

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.darkBackground,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: AppColors.white,
          title: Text(l10n.vendorLinksTitle),
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.vendorLinksCompaniesTab),
              Tab(text: l10n.vendorLinksInvitesTab),
            ],
          ),
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
                child: TabBarView(
                  children: [
                    _CompaniesTab(
                      searchController: _searchController,
                      search: _search,
                      onSearchChanged: _onSearchChanged,
                      onRequestAccess: _requestAccess,
                    ),
                    _InvitesTab(
                      onAccept: _acceptInvite,
                      onCancel: _cancelInvite,
                    ),
                  ],
                ),
              ),
              _EnterHomeBar(
                hasActiveLink: hasActiveLink,
                pendingRequestCount: pendingRequestCount,
                onEnter: () => goAfterUnfocus(context, AppRoutes.home),
                onRetry: () {
                  ref
                    ..invalidate(vendorLinksProvider)
                    ..invalidate(hasActiveLinkProvider);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Diálogo de solicitud de acceso con mensaje opcional.
///
/// Dueño de su propio [TextEditingController]: se libera en [dispose], que
/// Flutter invoca después de que termina la animación de cierre del diálogo.
class _RequestMessageDialog extends StatefulWidget {
  const _RequestMessageDialog({required this.companyName});

  final String companyName;

  @override
  State<_RequestMessageDialog> createState() => _RequestMessageDialogState();
}

class _RequestMessageDialogState extends State<_RequestMessageDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.vendorLinksRequestDialogTitle(widget.companyName)),
      content: TextField(
        controller: _controller,
        maxLength: 500,
        maxLines: 4,
        decoration: InputDecoration(
          labelText: l10n.vendorLinksRequestMessageLabel,
          alignLabelWithHint: true,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: Text(l10n.vendorLinksCancelButton),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(l10n.vendorLinksSendRequestButton),
        ),
      ],
    );
  }
}

class _CompaniesTab extends ConsumerWidget {
  const _CompaniesTab({
    required this.searchController,
    required this.search,
    required this.onSearchChanged,
    required this.onRequestAccess,
  });

  final TextEditingController searchController;
  final String search;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<SubscriberDirectoryItem> onRequestAccess;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final directory = ref.watch(subscribersDirectoryProvider(search));

    return RefreshIndicator(
      onRefresh: () => ref.refresh(subscribersDirectoryProvider(search).future),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
        children: [
          _VendorOnboardingHeader(
            title: l10n.vendorLinksDirectoryTitle,
            subtitle: l10n.vendorLinksDirectorySubtitle,
          ),
          const SizedBox(height: 20),
          TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: l10n.vendorLinksSearchLabel,
              prefixIcon: const Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 20),
          directory.when(
            data: (items) {
              if (items.isEmpty) {
                return _EmptyState(
                  icon: Icons.domain_disabled_outlined,
                  title: l10n.vendorLinksNoCompaniesTitle,
                  message: l10n.vendorLinksNoCompaniesMessage,
                );
              }
              return Column(
                children: [
                  for (final item in items)
                    Padding(
                      key: ValueKey(item.id),
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _SubscriberCard(
                        item: item,
                        onRequestAccess: () => onRequestAccess(item),
                      ),
                    ),
                ],
              );
            },
            loading: () => const _LoadingState(),
            error: (error, stack) => _ErrorState(
              message: authErrorMessage(l10n, error),
              onRetry: () =>
                  ref.invalidate(subscribersDirectoryProvider(search)),
            ),
          ),
        ],
      ),
    );
  }
}

class _InvitesTab extends ConsumerWidget {
  const _InvitesTab({required this.onAccept, required this.onCancel});

  final ValueChanged<VendorLink> onAccept;
  final ValueChanged<VendorLink> onCancel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final invites = ref.watch(pendingVendorInvitesProvider);

    return RefreshIndicator(
      onRefresh: () => ref.refresh(pendingVendorInvitesProvider.future),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
        children: [
          _VendorOnboardingHeader(
            title: l10n.vendorLinksInvitesTitle,
            subtitle: l10n.vendorLinksInvitesSubtitle,
          ),
          const SizedBox(height: 20),
          invites.when(
            data: (links) {
              if (links.isEmpty) {
                return _EmptyState(
                  icon: Icons.mark_email_unread_outlined,
                  title: l10n.vendorLinksNoInvitesTitle,
                  message: l10n.vendorLinksNoInvitesMessage,
                );
              }
              return Column(
                children: [
                  for (final link in links)
                    Padding(
                      key: ValueKey(link.id),
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _InviteCard(
                        link: link,
                        onAccept: () => onAccept(link),
                        onCancel: () => onCancel(link),
                      ),
                    ),
                ],
              );
            },
            loading: () => const _LoadingState(),
            error: (error, stack) => _ErrorState(
              message: authErrorMessage(l10n, error),
              onRetry: () => ref.invalidate(pendingVendorInvitesProvider),
            ),
          ),
        ],
      ),
    );
  }
}

class _VendorOnboardingHeader extends StatelessWidget {
  const _VendorOnboardingHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.24),
            AppColors.cyan.withValues(alpha: 0.10),
          ],
        ),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.08)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.storefront_outlined,
                color: AppColors.white,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.titleMedium?.copyWith(
                      color: AppColors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.lightGray.withValues(alpha: 0.74),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubscriberCard extends StatelessWidget {
  const _SubscriberCard({required this.item, required this.onRequestAccess});

  final SubscriberDirectoryItem item;
  final VoidCallback onRequestAccess;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return _SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _CompanyAvatar(icon: Icons.apartment_outlined),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  item.companyName,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _StatusChip(status: item.linkStatus),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: item.canRequest
                ? FilledButton(
                    onPressed: onRequestAccess,
                    child: Text(l10n.vendorLinksRequestAccessButton),
                  )
                : OutlinedButton(
                    onPressed: null,
                    child: Text(_statusLabel(l10n, item.linkStatus)),
                  ),
          ),
        ],
      ),
    );
  }
}

class _InviteCard extends StatelessWidget {
  const _InviteCard({
    required this.link,
    required this.onAccept,
    required this.onCancel,
  });

  final VendorLink link;
  final VoidCallback onAccept;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final companyName =
        link.subscriber?.companyName ?? l10n.vendorLinksCompanyFallback;
    return _SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _CompanyAvatar(icon: Icons.mail_outline),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      companyName,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.vendorLinksInvitePendingLabel,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.lightGray.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (link.message != null && link.message!.trim().isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              link.message!,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.lightGray),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onCancel,
                  child: Text(l10n.vendorLinksRejectButton),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: onAccept,
                  child: Text(l10n.vendorLinksAcceptButton),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Barra inferior que resuelve el estado de acceso del vendor.
///
/// Estados claros: verificando (solo carga inicial), bloqueado (sin vínculo),
/// listo (puede entrar) y error (con reintento). Evita spinners infinitos en el
/// botón y deja visible el mensaje de bloqueo.
class _EnterHomeBar extends StatelessWidget {
  const _EnterHomeBar({
    required this.hasActiveLink,
    required this.pendingRequestCount,
    required this.onEnter,
    required this.onRetry,
  });

  final AsyncValue<bool> hasActiveLink;
  final int pendingRequestCount;
  final VoidCallback onEnter;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        border: Border(
          top: BorderSide(color: AppColors.white.withValues(alpha: 0.08)),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: _content(context),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return hasActiveLink.when(
      // Mantiene el estado bloqueado/listo visible mientras refresca en segundo
      // plano, sin volver a mostrar un spinner en el botón.
      skipLoadingOnRefresh: true,
      loading: () => _FooterLoadingState(
        key: const ValueKey('vendor_bar_loading'),
        message: l10n.vendorLinksVerifying,
      ),
      error: (_, _) => _FooterErrorState(
        key: const ValueKey('vendor_bar_error'),
        message: l10n.vendorLinksVerifyError,
        retryLabel: l10n.vendorLinksRetryButton,
        onRetry: onRetry,
      ),
      data: (canEnter) {
        if (canEnter) {
          return _FooterReadyState(
            key: const ValueKey('vendor_bar_ready'),
            message: l10n.vendorLinksReadyMessage,
            buttonLabel: l10n.vendorLinksEnterButton,
            onEnter: onEnter,
          );
        }
        return _FooterBlockedState(
          key: const ValueKey('vendor_bar_blocked'),
          title: l10n.vendorLinksBlockedTitle,
          hint: l10n.vendorLinksBlockedHint,
          pendingRequestsLabel: pendingRequestCount > 0
              ? l10n.vendorLinksPendingRequests(pendingRequestCount)
              : null,
          buttonLabel: l10n.vendorLinksEnterButton,
        );
      },
    );
  }
}

/// Carga inicial: indicador compacto, sin simular un botón colgado.
class _FooterLoadingState extends StatelessWidget {
  const _FooterLoadingState({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(
          height: 18,
          width: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2.2,
            color: AppColors.cyan,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.lightGray.withValues(alpha: 0.82),
            ),
          ),
        ),
      ],
    );
  }
}

/// Sin vínculo activo: tarjeta informativa + botón deshabilitado legible.
class _FooterBlockedState extends StatelessWidget {
  const _FooterBlockedState({
    required this.title,
    required this.hint,
    required this.buttonLabel,
    this.pendingRequestsLabel,
    super.key,
  });

  final String title;
  final String hint;
  final String? pendingRequestsLabel;
  final String buttonLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.cyan.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.cyan.withValues(alpha: 0.22)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.link_off_rounded,
                    size: 20,
                    color: AppColors.cyan,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: textTheme.titleSmall?.copyWith(
                          color: AppColors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        hint,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.lightGray.withValues(alpha: 0.78),
                          height: 1.35,
                        ),
                      ),
                      if (pendingRequestsLabel != null) ...[
                        const SizedBox(height: 8),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.white.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            child: Text(
                              pendingRequestsLabel!,
                              style: textTheme.labelSmall?.copyWith(
                                color: AppColors.cyan,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: null,
          icon: Icon(
            Icons.lock_outline_rounded,
            size: 18,
            color: AppColors.lightGray.withValues(alpha: 0.45),
          ),
          label: Text(buttonLabel),
          style: OutlinedButton.styleFrom(
            disabledForegroundColor: AppColors.lightGray.withValues(
              alpha: 0.55,
            ),
            side: BorderSide(
              color: AppColors.lightGray.withValues(alpha: 0.22),
            ),
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ],
    );
  }
}

/// Vínculo activo: confirmación + CTA principal habilitado.
class _FooterReadyState extends StatelessWidget {
  const _FooterReadyState({
    required this.message,
    required this.buttonLabel,
    required this.onEnter,
    super.key,
  });

  final String message;
  final String buttonLabel;
  final VoidCallback onEnter;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(
              Icons.check_circle_outline,
              size: 20,
              color: AppColors.success,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.lightGray.withValues(alpha: 0.86),
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: onEnter,
          icon: const Icon(Icons.arrow_forward_rounded, size: 18),
          label: Text(buttonLabel),
        ),
      ],
    );
  }
}

/// Error de verificación con reintento explícito.
class _FooterErrorState extends StatelessWidget {
  const _FooterErrorState({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
    super.key,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 20,
              color: Colors.orangeAccent,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.lightGray.withValues(alpha: 0.82),
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh, size: 18),
          label: Text(retryLabel),
        ),
      ],
    );
  }
}

class _SurfaceCard extends StatelessWidget {
  const _SurfaceCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Padding(padding: const EdgeInsets.all(18), child: child),
    );
  }
}

class _CompanyAvatar extends StatelessWidget {
  const _CompanyAvatar({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(icon, color: AppColors.cyan),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final LinkStatus? status;

  @override
  Widget build(BuildContext context) {
    if (status == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _statusColor(status!).withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: _statusColor(status!).withValues(alpha: 0.34),
        ),
      ),
      child: Text(
        _statusLabel(l10n, status),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: _statusColor(status!),
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 42),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return _SurfaceCard(
      child: Column(
        children: [
          Icon(icon, size: 44, color: AppColors.cyan),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.lightGray.withValues(alpha: 0.72),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return _SurfaceCard(
      child: Column(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            size: 42,
            color: AppColors.cyan,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.lightGray),
          ),
          const SizedBox(height: 14),
          OutlinedButton(
            onPressed: onRetry,
            child: Text(l10n.vendorLinksRetryButton),
          ),
        ],
      ),
    );
  }
}

Color _statusColor(LinkStatus status) {
  return switch (status) {
    LinkStatus.active => AppColors.success,
    LinkStatus.pending => AppColors.cyan,
    LinkStatus.suspended => Colors.amberAccent,
    LinkStatus.rejected => Colors.orangeAccent,
    LinkStatus.revoked => AppColors.lightGray,
    LinkStatus.unknown => AppColors.lightGray,
  };
}

String _statusLabel(AppLocalizations l10n, LinkStatus? status) {
  return switch (status) {
    LinkStatus.active => l10n.vendorLinksStatusActive,
    LinkStatus.pending => l10n.vendorLinksStatusPending,
    LinkStatus.suspended => l10n.vendorLinksStatusSuspended,
    LinkStatus.rejected => l10n.vendorLinksStatusRejected,
    LinkStatus.revoked => l10n.vendorLinksStatusCancelled,
    LinkStatus.unknown => l10n.vendorLinksStatusUnknown,
    null => l10n.vendorLinksStatusNone,
  };
}
