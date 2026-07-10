import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/auth_error_messages.dart';
import '../../vendor_links/application/vendor_links_provider.dart';
import '../../vendor_links/domain/vendor_link_models.dart';
import '../application/selected_company_provider.dart';

/// Pantalla para elegir la empresa/tenant que alimentará el dashboard.
class SelectCompanyScreen extends ConsumerWidget {
  const SelectCompanyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final links = ref.watch(vendorLinksProvider);

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(vendorLinksProvider.future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            children: [
              _Header(
                title: l10n.vendorSelectCompanyTitle,
                subtitle: l10n.vendorSelectCompanySubtitle,
              ),
              const SizedBox(height: 24),
              links.when(
                skipLoadingOnRefresh: true,
                data: (items) {
                  final activeLinks = items
                      .where((link) => link.isActive)
                      .toList(growable: false);

                  if (activeLinks.length == 1) {
                    _selectAfterFrame(context, ref, activeLinks.first);
                    return const _LoadingState();
                  }

                  if (activeLinks.isEmpty) {
                    return _EmptyState(
                      title: l10n.vendorSelectCompanyEmptyTitle,
                      message: l10n.vendorSelectCompanyEmptyMessage,
                    );
                  }

                  return Column(
                    children: [
                      for (final link in activeLinks)
                        Padding(
                          key: ValueKey(link.id),
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _CompanyCard(
                            link: link,
                            onTap: () => _select(context, ref, link),
                          ),
                        ),
                    ],
                  );
                },
                loading: () => const _LoadingState(),
                error: (error, stack) => _ErrorState(
                  message: authErrorMessage(l10n, error),
                  retryLabel: l10n.vendorLinksRetryButton,
                  onRetry: () => ref.invalidate(vendorLinksProvider),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _select(BuildContext context, WidgetRef ref, VendorLink link) {
    ref.read(selectedCompanyProvider.notifier).select(link);
    goAfterUnfocus(context, AppRoutes.home);
  }

  void _selectAfterFrame(BuildContext context, WidgetRef ref, VendorLink link) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      ref.read(selectedCompanyProvider.notifier).select(link);
      goAfterUnfocus(context, AppRoutes.home);
    });
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.subtitle});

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
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.apartment_rounded,
                color: AppColors.white,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: textTheme.headlineSmall?.copyWith(
                color: AppColors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.lightGray.withValues(alpha: 0.76),
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompanyCard extends StatelessWidget {
  const _CompanyCard({required this.link, required this.onTap});

  final VendorLink link;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final companyName =
        link.subscriber?.companyName ?? l10n.vendorLinksCompanyFallback;

    return Material(
      color: AppColors.darkSurface,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.white.withValues(alpha: 0.08)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.storefront_outlined,
                  color: AppColors.cyan,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      companyName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.vendorSelectCompanyActiveLabel,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.lightGray.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.chevron_right_rounded, color: AppColors.white),
            ],
          ),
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
  const _EmptyState({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return _SurfaceCard(
      child: Column(
        children: [
          const Icon(Icons.link_off_rounded, size: 44, color: AppColors.cyan),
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
  const _ErrorState({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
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
          OutlinedButton(onPressed: onRetry, child: Text(retryLabel)),
        ],
      ),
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
      ),
      child: Padding(padding: const EdgeInsets.all(18), child: child),
    );
  }
}
