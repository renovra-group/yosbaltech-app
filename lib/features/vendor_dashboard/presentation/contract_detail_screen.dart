import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_feedback.dart';
import '../../../l10n/app_localizations.dart';
import '../../map/presentation/map_screen.dart';
import '../application/evidence_upload_controller.dart';
import '../application/vendor_contract_detail_provider.dart';
import '../domain/vendor_contract_models.dart';
import '../domain/vendor_dashboard_models.dart';
import 'contract_display.dart';

class ContractDetailScreen extends ConsumerWidget {
  const ContractDetailScreen({super.key, required this.contractId});

  final String contractId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final contractState = ref.watch(vendorContractDetailProvider(contractId));

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        backgroundColor: AppColors.darkBackground,
        foregroundColor: AppColors.white,
        title: Text(l10n.contractDetailTitle),
      ),
      body: contractState.when(
        data: (contract) => RefreshIndicator(
          onRefresh: () =>
              ref.refresh(vendorContractDetailProvider(contractId).future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              _ContractHeader(contract: contract),
              const SizedBox(height: 16),
              _CustomerCard(contract: contract),
              if (VendorContractStatusTransitions.isAwaitingDecision(
                contract.status,
              )) ...[
                const SizedBox(height: 16),
                _ContractDecisionCard(contract: contract),
              ],
              const SizedBox(height: 24),
              _SectionTitle(title: l10n.contractDetailClients),
              const SizedBox(height: 8),
              Text(
                l10n.contractDetailClientsHint,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.lightGray.withValues(alpha: 0.78),
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 12),
              if (contract.sites.isEmpty)
                _InfoCard(message: l10n.contractDetailNoDetails)
              else
                for (final site in contract.sites) ...[
                  _ContractSiteCard(
                    site: site,
                    onTap: () => context.push(
                      AppRoutes.vendorContractSite(contract.id, site.id),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
            ],
          ),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => _DetailErrorState(
          message: _dashboardErrorMessage(l10n, error),
          onRetry: () =>
              ref.invalidate(vendorContractDetailProvider(contractId)),
        ),
      ),
    );
  }
}

/// Pantalla de servicios pendientes de un cliente/ubicación del contrato.
class ContractSiteServicesScreen extends ConsumerWidget {
  const ContractSiteServicesScreen({
    super.key,
    required this.contractId,
    required this.siteId,
  });

  final String contractId;
  final String siteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final contractState = ref.watch(vendorContractDetailProvider(contractId));

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        backgroundColor: AppColors.darkBackground,
        foregroundColor: AppColors.white,
        title: Text(l10n.contractDetailPendingServices),
      ),
      body: contractState.when(
        data: (contract) {
          final site = contract.siteById(siteId);
          if (site == null) {
            return _DetailErrorState(
              message: l10n.contractDetailSiteNotFound,
              onRetry: () =>
                  ref.invalidate(vendorContractDetailProvider(contractId)),
            );
          }

          final pending = site.pendingDetails;
          return RefreshIndicator(
            onRefresh: () =>
                ref.refresh(vendorContractDetailProvider(contractId).future),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                _SiteHeaderCard(site: site),
                const SizedBox(height: 20),
                _SectionTitle(title: l10n.contractDetailPendingServices),
                const SizedBox(height: 12),
                if (pending.isEmpty)
                  _InfoCard(message: l10n.contractDetailNoPendingServices)
                else
                  for (final detail in pending) ...[
                    _ServiceDetailCard(contract: contract, detail: detail),
                    const SizedBox(height: 14),
                  ],
                if (site.details.length > pending.length) ...[
                  const SizedBox(height: 8),
                  _SectionTitle(title: l10n.contractDetailOtherServices),
                  const SizedBox(height: 12),
                  for (final detail in site.details.where(
                    (item) => !item.isPendingWork,
                  )) ...[
                    _ServiceDetailCard(contract: contract, detail: detail),
                    const SizedBox(height: 14),
                  ],
                ],
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => _DetailErrorState(
          message: _dashboardErrorMessage(l10n, error),
          onRetry: () =>
              ref.invalidate(vendorContractDetailProvider(contractId)),
        ),
      ),
    );
  }
}

class _ContractSiteCard extends StatelessWidget {
  const _ContractSiteCard({required this.site, required this.onTap});

  final VendorContractSite site;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final subtitle = site.subtitle;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: _SurfaceCard(
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.cyan.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.home_work_rounded,
                  color: AppColors.cyan,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      site.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (subtitle != null && subtitle.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.lightGray.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      l10n.contractDetailSitePendingCount(
                        site.pendingCount,
                        site.totalCount,
                      ),
                      style: textTheme.labelMedium?.copyWith(
                        color: AppColors.cyan,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.lightGray.withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SiteHeaderCard extends StatelessWidget {
  const _SiteHeaderCard({required this.site});

  final VendorContractSite site;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final subtitle = site.subtitle;
    final notes = site.housing?.notes?.trim();

    return _SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            site.title,
            style: textTheme.titleLarge?.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (subtitle != null && subtitle.isNotEmpty) ...[
            const SizedBox(height: 8),
            _InfoRow(icon: Icons.location_on_rounded, text: subtitle),
          ],
          if (notes != null && notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              notes,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.lightGray.withValues(alpha: 0.8),
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            l10n.contractDetailSitePendingCount(
              site.pendingCount,
              site.totalCount,
            ),
            style: textTheme.labelLarge?.copyWith(
              color: AppColors.cyan,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ContractHeader extends StatelessWidget {
  const _ContractHeader({required this.contract});

  final VendorContract contract;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final accent = contractAccentColor(contract.status);

    return _SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      contract.displayName,
                      style: textTheme.headlineSmall?.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _StatusChip(
                      label: vendorContractStatusLabel(l10n, contract),
                      color: accent,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    l10n.contractDetailTotal,
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.lightGray.withValues(alpha: 0.7),
                    ),
                  ),
                  Text(
                    _money(contract.total),
                    style: textTheme.titleLarge?.copyWith(
                      color: AppColors.cyan,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            _dateRange(context, contract),
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.lightGray.withValues(alpha: 0.82),
            ),
          ),
          if (contract.notes?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 12),
            Text(
              contract.notes!.trim(),
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.lightGray,
                height: 1.35,
              ),
            ),
          ],
          if (contract.pdfUrl?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => _launchUri(contract.pdfUrl!),
              icon: const Icon(Icons.picture_as_pdf_rounded),
              label: Text(l10n.contractDetailOpenPdf),
            ),
          ],
        ],
      ),
    );
  }
}

class _CustomerCard extends StatelessWidget {
  const _CustomerCard({required this.contract});

  final VendorContract contract;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final customer = contract.quote?.customer;

    return _SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(title: l10n.contractDetailCustomer),
          const SizedBox(height: 12),
          Text(
            customer?.name.isNotEmpty == true
                ? customer!.name
                : contract.displayName,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          _InfoRow(
            icon: Icons.location_on_rounded,
            text: customer?.address?.trim().isNotEmpty == true
                ? customer!.address!.trim()
                : l10n.contractDetailNoAddress,
          ),
          if (customer?.phone?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 8),
            _InfoRow(
              icon: Icons.phone_rounded,
              text: customer!.phone!.trim(),
              onTap: () => _launchUri('tel:${customer.phone!.trim()}'),
            ),
          ],
          if (customer?.email?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 8),
            _InfoRow(
              icon: Icons.email_rounded,
              text: customer!.email!.trim(),
              onTap: () => _launchUri('mailto:${customer.email!.trim()}'),
            ),
          ],
          if (customer?.hasLocation == true) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => context.push(
                AppRoutes.map,
                extra: MapLocationArgs(
                  latitude: customer!.latitude!,
                  longitude: customer.longitude!,
                  title: customer.name,
                  subtitle: customer.address,
                ),
              ),
              icon: const Icon(Icons.map_rounded),
              label: Text(l10n.contractDetailOpenMap),
            ),
          ],
        ],
      ),
    );
  }
}

class _ContractDecisionCard extends ConsumerStatefulWidget {
  const _ContractDecisionCard({required this.contract});

  final VendorContract contract;

  @override
  ConsumerState<_ContractDecisionCard> createState() =>
      _ContractDecisionCardState();
}

class _ContractDecisionCardState extends ConsumerState<_ContractDecisionCard> {
  bool _isSaving = false;

  Future<void> _update(String status) async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _isSaving = true);
    try {
      await ref
          .read(vendorContractDetailProvider(widget.contract.id).notifier)
          .updateContractStatus(status);
      if (!mounted) return;
      await AppFeedback.success(
        context,
        message: _contractSuccess(l10n, status),
      );
    } catch (error) {
      if (!mounted) return;
      await AppFeedback.error(
        context,
        message: _dashboardErrorMessage(l10n, error),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return _SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(title: l10n.contractStatusDecisionTitle),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isSaving ? null : () => _update('CANCELLED'),
                  icon: const Icon(Icons.close_rounded),
                  label: Text(l10n.contractStatusActionReject),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : () => _update('ACTIVE'),
                  icon: const Icon(Icons.check_rounded),
                  label: Text(l10n.contractStatusActionAccept),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ServiceDetailCard extends ConsumerStatefulWidget {
  const _ServiceDetailCard({required this.contract, required this.detail});

  final VendorContract contract;
  final VendorContractDetail detail;

  @override
  ConsumerState<_ServiceDetailCard> createState() => _ServiceDetailCardState();
}

class _ServiceDetailCardState extends ConsumerState<_ServiceDetailCard> {
  late final TextEditingController _commentsController;
  bool _isSaving = false;

  /// URL de la foto que se está eliminando; alimenta el spinner del carrusel.
  String? _removingImageUrl;

  VendorServiceEvidence get _evidence {
    return widget.detail.evidence ?? const VendorServiceEvidence();
  }

  @override
  void initState() {
    super.initState();
    _commentsController = TextEditingController(
      text: widget.detail.evidence?.comments ?? '',
    );
  }

  @override
  void didUpdateWidget(covariant _ServiceDetailCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextComments = widget.detail.evidence?.comments ?? '';
    if (oldWidget.detail.id != widget.detail.id ||
        oldWidget.detail.evidence?.comments != nextComments) {
      _commentsController.text = nextComments;
    }
  }

  @override
  void dispose() {
    _commentsController.dispose();
    super.dispose();
  }

  Future<void> _updateStatus(String status) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await _confirmAction(
      title: _serviceActionLabel(l10n, status),
      message: widget.detail.product?.name ?? widget.contract.displayName,
    );
    if (!confirmed) return;

    await _runMutation(
      () => ref
          .read(vendorContractDetailProvider(widget.contract.id).notifier)
          .updateServiceStatus(detailId: widget.detail.id, status: status),
      l10n.contractDetailServiceStatusUpdated,
    );
  }

  Future<void> _editPrice() async {
    final l10n = AppLocalizations.of(context)!;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (context) => _PriceSheet(
        title: l10n.contractDetailEditPrice,
        label: l10n.contractDetailUnitPrice,
        initialValue: widget.detail.unitPrice,
        cancelLabel: l10n.contractStatusCancel,
        saveLabel: l10n.contractDetailSavePrice,
        onSave: _savePrice,
      ),
    );
    if (saved != true || !mounted) return;

    await AppFeedback.success(
      context,
      message: l10n.contractDetailPriceUpdated,
    );
  }

  /// Ejecuta la mutación del precio y devuelve `true` si se guardó con éxito.
  /// El feedback de éxito se muestra al cerrar el sheet; aquí solo se maneja
  /// el error para que el usuario pueda reintentar sin perder el valor.
  Future<bool> _savePrice(double unitPrice) async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _isSaving = true);
    try {
      await ref
          .read(vendorContractDetailProvider(widget.contract.id).notifier)
          .updateServicePrice(detailId: widget.detail.id, unitPrice: unitPrice);
      return true;
    } catch (error) {
      if (mounted) {
        await AppFeedback.error(
          context,
          message: _dashboardErrorMessage(l10n, error),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _addImages({required bool before}) async {
    final l10n = AppLocalizations.of(context)!;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _ImageSourceSheet(
        title: l10n.contractDetailAddPhoto,
        cameraLabel: l10n.contractDetailTakePhoto,
        galleryLabel: l10n.contractDetailGallery,
      ),
    );
    if (source == null) return;

    final current = before ? _evidence.beforeImages : _evidence.afterImages;
    try {
      final urls = await ref
          .read(evidenceUploadProvider.notifier)
          .pickAndUpload(
            source: source,
            allowMultiple: source == ImageSource.gallery,
          );
      if (urls.isEmpty) return;
      final next = [...current, ...urls];
      if (next.length > 50) {
        if (!mounted) return;
        await AppFeedback.warning(
          context,
          message: l10n.contractDetailImageLimit,
        );
        return;
      }
      await _saveEvidence(
        beforeImages: before ? next : null,
        afterImages: before ? null : next,
      );
    } catch (error) {
      if (!mounted) return;
      await AppFeedback.error(
        context,
        message: _dashboardErrorMessage(l10n, error),
      );
    }
  }

  Future<void> _removeImage({required bool before, required String url}) async {
    if (_isSaving || _removingImageUrl != null) return;

    final l10n = AppLocalizations.of(context)!;
    final current = before ? _evidence.beforeImages : _evidence.afterImages;
    final next = current.where((imageUrl) => imageUrl != url).toList();

    setState(() {
      _removingImageUrl = url;
      _isSaving = true;
    });
    try {
      await ref
          .read(vendorContractDetailProvider(widget.contract.id).notifier)
          .saveEvidence(
            detailId: widget.detail.id,
            beforeImages: before ? next : null,
            afterImages: before ? null : next,
          );
      if (!mounted) return;
      // Quita el spinner antes del feedback para que el mensaje sea el foco.
      setState(() {
        _removingImageUrl = null;
        _isSaving = false;
      });
      await AppFeedback.success(
        context,
        message: l10n.contractDetailEvidenceSaved,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _removingImageUrl = null;
        _isSaving = false;
      });
      await AppFeedback.error(
        context,
        message: _dashboardErrorMessage(l10n, error),
      );
    } finally {
      if (mounted && (_removingImageUrl != null || _isSaving)) {
        setState(() {
          _removingImageUrl = null;
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _saveComments() {
    return _saveEvidence(comments: _commentsController.text.trim());
  }

  Future<void> _saveEvidence({
    List<String>? beforeImages,
    List<String>? afterImages,
    String? comments,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    await _runMutation(
      () => ref
          .read(vendorContractDetailProvider(widget.contract.id).notifier)
          .saveEvidence(
            detailId: widget.detail.id,
            beforeImages: beforeImages,
            afterImages: afterImages,
            comments: comments,
          ),
      l10n.contractDetailEvidenceSaved,
    );
  }

  Future<void> _openExtraServiceSheet({int? index}) async {
    final l10n = AppLocalizations.of(context)!;
    final catalog = await ref.read(vendorExtraServicesCatalogProvider.future);
    if (!mounted) return;
    if (catalog.isEmpty) {
      await AppFeedback.warning(
        context,
        message: l10n.contractDetailExtraCatalogEmpty,
      );
      return;
    }

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (context) => _ExtraServiceSheet(
        catalog: catalog,
        initialValue: index == null ? null : widget.detail.extraServices[index],
        onSave: (extraService) => _saveExtraService(index, extraService),
      ),
    );
    if (saved != true || !mounted) return;

    await AppFeedback.success(
      context,
      message: index == null
          ? l10n.contractDetailExtraAdded
          : l10n.contractDetailExtraUpdated,
    );
  }

  Future<bool> _saveExtraService(
    int? index,
    VendorContractExtraService extraService,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final current = widget.detail.extraServices;
    if (index == null && current.length >= 20) {
      await AppFeedback.warning(
        context,
        message: l10n.contractDetailExtraLimit,
      );
      return false;
    }

    final next = [...current];
    if (index == null) {
      next.add(extraService);
    } else {
      next[index] = extraService;
    }

    setState(() => _isSaving = true);
    try {
      await ref
          .read(vendorContractDetailProvider(widget.contract.id).notifier)
          .saveEvidence(detailId: widget.detail.id, extraServices: next);
      return true;
    } catch (error) {
      if (mounted) {
        await AppFeedback.error(
          context,
          message: _dashboardErrorMessage(l10n, error),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteExtraService(int index) async {
    final l10n = AppLocalizations.of(context)!;
    final extraService = widget.detail.extraServices[index];
    final confirmed = await _confirmAction(
      title: l10n.contractDetailExtraDeleteTitle,
      message: extraService.displayDescription.isNotEmpty
          ? extraService.displayDescription
          : l10n.contractDetailExtraFallback,
    );
    if (!confirmed) return;

    final next = [...widget.detail.extraServices]..removeAt(index);
    await _runMutation(
      () => ref
          .read(vendorContractDetailProvider(widget.contract.id).notifier)
          .saveEvidence(detailId: widget.detail.id, extraServices: next),
      l10n.contractDetailExtraDeleted,
    );
  }

  Future<void> _runMutation(
    Future<VendorContract> Function() request,
    String successMessage,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _isSaving = true);
    try {
      await request();
      if (!mounted) return;
      await AppFeedback.success(context, message: successMessage);
    } catch (error) {
      if (!mounted) return;
      await AppFeedback.error(
        context,
        message: _dashboardErrorMessage(l10n, error),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<bool> _confirmAction({
    required String title,
    required String message,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final result = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _ConfirmSheet(
        title: title,
        message: message,
        cancelLabel: l10n.contractStatusCancel,
        confirmLabel: title,
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final uploadState = ref.watch(evidenceUploadProvider);
    final catalogState = ref.watch(vendorExtraServicesCatalogProvider);
    final detail = widget.detail;
    final canDocumentEvidence =
        VendorServiceStatusTransitions.canDocumentEvidence(
          widget.contract.status,
        );
    final canEditPrice = VendorServiceStatusTransitions.canEditPrice(
      contractStatus: widget.contract.status,
      detailStatus: detail.status,
    );
    final nextStatuses =
        VendorServiceStatusTransitions.canChange(
          contractStatus: widget.contract.status,
          detailStatus: detail.status,
        )
        ? VendorServiceStatusTransitions.nextStatuses(detail.status)
        : const <String>[];
    final property = detail.detailQuote?.quoteHousing;

    return _SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  detail.product?.name.isNotEmpty == true
                      ? detail.product!.name
                      : l10n.contractDetailServiceFallback,
                  style: textTheme.titleMedium?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _StatusChip(
                label: serviceStatusLabel(l10n, detail.status),
                color: serviceStatusColor(detail.status),
              ),
            ],
          ),
          if (property?.address?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 10),
            _InfoRow(
              icon: Icons.home_work_rounded,
              text: property!.address!.trim(),
            ),
          ],
          if (property?.notes?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 8),
            Text(
              property!.notes!.trim(),
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.lightGray.withValues(alpha: 0.78),
              ),
            ),
          ],
          const SizedBox(height: 16),
          _PriceRow(
            detail: detail,
            canEdit: canEditPrice && !_isSaving,
            onEdit: _editPrice,
            lockedHint: canEditPrice
                ? null
                : l10n.contractDetailPriceLockedHint,
          ),
          if (!detail.isTerminal) ...[
            const SizedBox(height: 18),
            _SectionTitle(title: l10n.contractDetailServiceStatusSection),
            const SizedBox(height: 12),
            if (nextStatuses.isNotEmpty)
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final status in nextStatuses)
                    _ActionChipButton(
                      label: _serviceActionLabel(l10n, status),
                      icon: _serviceActionIcon(status),
                      color: _serviceActionColor(status),
                      onPressed: _isSaving ? null : () => _updateStatus(status),
                    ),
                ],
              )
            else
              _LockedHint(text: l10n.contractDetailServiceStatusLockedHint),
          ],
          const SizedBox(height: 20),
          _SectionTitle(title: l10n.contractDetailEvidenceTitle),
          const SizedBox(height: 12),
          if (!canDocumentEvidence) ...[
            _LockedHint(text: l10n.contractDetailEvidenceLockedHint),
            const SizedBox(height: 12),
          ],
          _EvidenceCarousel(
            title: l10n.contractDetailBefore,
            images: _evidence.beforeImages,
            isBusy:
                uploadState.isUploading || _isSaving || !canDocumentEvidence,
            removingUrl: _removingImageUrl,
            onAdd: () => _addImages(before: true),
            onRemove: (url) => _removeImage(before: true, url: url),
          ),
          const SizedBox(height: 18),
          _EvidenceCarousel(
            title: l10n.contractDetailAfter,
            images: _evidence.afterImages,
            isBusy:
                uploadState.isUploading || _isSaving || !canDocumentEvidence,
            removingUrl: _removingImageUrl,
            onAdd: () => _addImages(before: false),
            onRemove: (url) => _removeImage(before: false, url: url),
          ),
          if (uploadState.isUploading) ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: uploadState.total == 0
                  ? null
                  : uploadState.uploaded / uploadState.total,
            ),
            const SizedBox(height: 6),
            Text(
              l10n.contractDetailUploadProgress(
                uploadState.uploaded,
                uploadState.total,
              ),
              style: textTheme.labelSmall?.copyWith(color: AppColors.cyan),
            ),
          ],
          const SizedBox(height: 16),
          TextField(
            controller: _commentsController,
            maxLines: 4,
            maxLength: 4000,
            enabled: canDocumentEvidence && !_isSaving,
            style: const TextStyle(color: AppColors.white),
            decoration: InputDecoration(
              labelText: l10n.contractDetailCommentsLabel,
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 22),
          _ExtraServicesSection(
            extras: detail.extraServices,
            catalogState: catalogState,
            canEdit:
                canDocumentEvidence && !_isSaving && !uploadState.isUploading,
            onAdd: detail.extraServices.length >= 20
                ? null
                : () => _openExtraServiceSheet(),
            onEdit: (index) => _openExtraServiceSheet(index: index),
            onDelete: _deleteExtraService,
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _isSaving || !canDocumentEvidence
                  ? null
                  : _saveComments,
              icon: const Icon(Icons.save_rounded),
              label: Text(l10n.contractDetailSaveEvidence),
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({
    required this.detail,
    required this.canEdit,
    required this.onEdit,
    this.lockedHint,
  });

  final VendorContractDetail detail;
  final bool canEdit;
  final VoidCallback onEdit;
  final String? lockedHint;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.black.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _MoneyMetric(
                label: l10n.contractDetailQuantity,
                value: _compactNumber(detail.quantity),
              ),
              _MoneyMetric(
                label: l10n.contractDetailUnitPrice,
                value: _money(detail.unitPrice),
              ),
              _MoneyMetric(
                label: l10n.contractDetailSubtotal,
                value: _money(detail.subtotal),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (canEdit)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_rounded, size: 18),
                label: Text(l10n.contractDetailEditPriceButton),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.cyan,
                  side: BorderSide(
                    color: AppColors.cyan.withValues(alpha: 0.55),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            )
          else if (lockedHint != null)
            _LockedHint(text: lockedHint!),
        ],
      ),
    );
  }
}

class _ExtraServicesSection extends StatelessWidget {
  const _ExtraServicesSection({
    required this.extras,
    required this.catalogState,
    required this.canEdit,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  final List<VendorContractExtraService> extras;
  final AsyncValue<List<VendorExtraServiceCatalogItem>> catalogState;
  final bool canEdit;
  final VoidCallback? onAdd;
  final ValueChanged<int> onEdit;
  final ValueChanged<int> onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final catalog = catalogState.maybeWhen(
      data: (items) => items,
      orElse: () => const <VendorExtraServiceCatalogItem>[],
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.black.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _SectionTitle(title: l10n.contractDetailExtrasTitle),
              ),
              if (extras.isNotEmpty) _CountBadge(count: extras.length),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            l10n.contractDetailExtraPriceHint,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.lightGray.withValues(alpha: 0.76),
              height: 1.35,
            ),
          ),
          if (catalogState.isLoading) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ] else if (catalogState.hasError) ...[
            const SizedBox(height: 12),
            _LockedHint(text: l10n.contractDetailExtraCatalogError),
          ],
          const SizedBox(height: 14),
          if (extras.isEmpty)
            _EvidenceEmpty(
              message: l10n.contractDetailNoExtras,
              actionLabel: l10n.contractDetailAddExtra,
              onAdd: canEdit ? onAdd : null,
            )
          else
            for (var index = 0; index < extras.length; index++) ...[
              _ExtraServiceTile(
                extra: extras[index],
                catalog: catalog,
                canEdit: canEdit,
                onEdit: () => onEdit(index),
                onDelete: () => onDelete(index),
              ),
              if (index < extras.length - 1) const SizedBox(height: 10),
            ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: canEdit ? onAdd : null,
              icon: const Icon(Icons.add_rounded),
              label: Text(
                extras.length >= 20
                    ? l10n.contractDetailExtraLimitReached
                    : l10n.contractDetailAddExtra,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExtraServiceTile extends StatelessWidget {
  const _ExtraServiceTile({
    required this.extra,
    required this.catalog,
    required this.canEdit,
    required this.onEdit,
    required this.onDelete,
  });

  final VendorContractExtraService extra;
  final List<VendorExtraServiceCatalogItem> catalog;
  final bool canEdit;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final title = _extraServiceName(extra, catalog, l10n);
    final description = extra.displayDescription;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.darkSurface.withValues(alpha: 0.76),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (description.isNotEmpty && description != title) ...[
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.lightGray.withValues(alpha: 0.82),
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                _money(extra.price),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppColors.cyan,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _EvidenceCountChip(
                icon: Icons.photo_camera_back_rounded,
                label: l10n.contractDetailBefore,
                count: extra.beforeImages.length,
              ),
              _EvidenceCountChip(
                icon: Icons.photo_camera_front_rounded,
                label: l10n.contractDetailAfter,
                count: extra.afterImages.length,
              ),
            ],
          ),
          if (canEdit) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_rounded, size: 18),
                  label: Text(l10n.contractDetailEditExtra),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: Text(l10n.contractDetailDeleteExtra),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFEF4444),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _EvidenceCountChip extends StatelessWidget {
  const _EvidenceCountChip({
    required this.icon,
    required this.label,
    required this.count,
  });

  final IconData icon;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return _GlassChip(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.white),
          const SizedBox(width: 5),
          Text(
            '$label: $count',
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExtraServiceSheet extends ConsumerStatefulWidget {
  const _ExtraServiceSheet({
    required this.catalog,
    required this.initialValue,
    required this.onSave,
  });

  final List<VendorExtraServiceCatalogItem> catalog;
  final VendorContractExtraService? initialValue;
  final Future<bool> Function(VendorContractExtraService extraService) onSave;

  @override
  ConsumerState<_ExtraServiceSheet> createState() => _ExtraServiceSheetState();
}

class _ExtraServiceSheetState extends ConsumerState<_ExtraServiceSheet> {
  late VendorExtraServiceCatalogItem _selected;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late List<String> _beforeImages;
  late List<String> _afterImages;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialValue;
    _selected = _initialCatalogItem(initial);
    _descriptionController = TextEditingController(
      text: initial?.description ?? _selected.name,
    );
    _priceController = TextEditingController(
      text: _priceInputValue(initial?.price ?? _selected.curPrice),
    );
    _beforeImages = [...?initial?.beforeImages];
    _afterImages = [...?initial?.afterImages];
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  VendorExtraServiceCatalogItem _initialCatalogItem(
    VendorContractExtraService? initial,
  ) {
    if (initial != null) {
      for (final item in widget.catalog) {
        if (item.id == initial.extraServiceId) return item;
      }
    }
    return widget.catalog.first;
  }

  Future<void> _addImages({required bool before}) async {
    final l10n = AppLocalizations.of(context)!;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _ImageSourceSheet(
        title: l10n.contractDetailAddPhoto,
        cameraLabel: l10n.contractDetailTakePhoto,
        galleryLabel: l10n.contractDetailGallery,
      ),
    );
    if (source == null) return;

    final current = before ? _beforeImages : _afterImages;
    try {
      final urls = await ref
          .read(evidenceUploadProvider.notifier)
          .pickAndUpload(
            source: source,
            allowMultiple: source == ImageSource.gallery,
          );
      if (urls.isEmpty) return;
      final next = [...current, ...urls];
      if (next.length > 50) {
        if (!mounted) return;
        await AppFeedback.warning(
          context,
          message: l10n.contractDetailImageLimit,
        );
        return;
      }
      setState(() {
        if (before) {
          _beforeImages = next;
        } else {
          _afterImages = next;
        }
      });
    } catch (error) {
      if (!mounted) return;
      await AppFeedback.error(context, message: l10n.dashboardErrorUnknown);
    }
  }

  void _removeImage({required bool before, required String url}) {
    setState(() {
      if (before) {
        _beforeImages = _beforeImages
            .where((imageUrl) => imageUrl != url)
            .toList(growable: false);
      } else {
        _afterImages = _afterImages
            .where((imageUrl) => imageUrl != url)
            .toList(growable: false);
      }
    });
  }

  Future<void> _pickExtraService({required bool isBusy}) async {
    if (isBusy) return;
    final selected = await showModalBottomSheet<VendorExtraServiceCatalogItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ExtraServicePickerSheet(
        catalog: widget.catalog,
        selectedId: _selected.id,
      ),
    );
    if (selected == null || !mounted) return;

    final previousDefault = _selected.name;
    setState(() {
      _selected = selected;
      if (_descriptionController.text.trim().isEmpty ||
          _descriptionController.text.trim() == previousDefault) {
        _descriptionController.text = selected.name;
      }
      _priceController.text = _priceInputValue(selected.curPrice);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final uploadState = ref.watch(evidenceUploadProvider);
    final isBusy = _isSaving || uploadState.isUploading;

    return PopScope(
      canPop: !isBusy,
      child: _BottomSheetShell(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.86,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SectionTitle(
                  title: widget.initialValue == null
                      ? l10n.contractDetailAddExtra
                      : l10n.contractDetailEditExtra,
                ),
                const SizedBox(height: 14),
                _SearchableExtraServiceField(
                  label: l10n.contractDetailExtraServiceLabel,
                  selected: _selected,
                  enabled: !isBusy,
                  onTap: () => _pickExtraService(isBusy: isBusy),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _descriptionController,
                  enabled: !isBusy,
                  maxLength: 500,
                  maxLines: 3,
                  style: const TextStyle(color: AppColors.white),
                  decoration: InputDecoration(
                    labelText: l10n.contractDetailExtraDescriptionLabel,
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _priceController,
                  enabled: !isBusy,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: const TextStyle(color: AppColors.white),
                  decoration: InputDecoration(
                    labelText: l10n.contractDetailExtraPriceLabel,
                    prefixText: r'$ ',
                  ),
                ),
                const SizedBox(height: 8),
                _LockedHint(text: l10n.contractDetailExtraPriceHint),
                const SizedBox(height: 18),
                _EvidenceCarousel(
                  title: l10n.contractDetailBefore,
                  images: _beforeImages,
                  isBusy: isBusy,
                  onAdd: () => _addImages(before: true),
                  onRemove: (url) => _removeImage(before: true, url: url),
                ),
                const SizedBox(height: 18),
                _EvidenceCarousel(
                  title: l10n.contractDetailAfter,
                  images: _afterImages,
                  isBusy: isBusy,
                  onAdd: () => _addImages(before: false),
                  onRemove: (url) => _removeImage(before: false, url: url),
                ),
                if (uploadState.isUploading) ...[
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: uploadState.total == 0
                        ? null
                        : uploadState.uploaded / uploadState.total,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.contractDetailUploadProgress(
                      uploadState.uploaded,
                      uploadState.total,
                    ),
                    style: Theme.of(
                      context,
                    ).textTheme.labelSmall?.copyWith(color: AppColors.cyan),
                  ),
                ],
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: TextButton(
                          onPressed: isBusy
                              ? null
                              : () => Navigator.of(context).pop(false),
                          child: Text(l10n.contractStatusCancel),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 52,
                        child: FilledButton.icon(
                          onPressed: isBusy ? null : _submit,
                          icon: _isSaving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      AppColors.white,
                                    ),
                                  ),
                                )
                              : const Icon(Icons.check_rounded),
                          label: Text(l10n.contractDetailSaveExtra),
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

  Future<void> _submit() async {
    if (_isSaving) return;
    final l10n = AppLocalizations.of(context)!;
    final price = _parseMoney(_priceController.text);
    if (price == null ||
        price < 0 ||
        !_hasMaxTwoDecimals(_priceController.text)) {
      await AppFeedback.warning(
        context,
        message: l10n.contractDetailErrorInvalidPrice,
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);
    final success = await widget.onSave(
      VendorContractExtraService(
        extraServiceId: _selected.id,
        description: _descriptionController.text.trim(),
        beforeImages: _beforeImages,
        afterImages: _afterImages,
        price: price,
      ),
    );
    if (!mounted) return;
    if (success) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _isSaving = false);
    }
  }
}

/// Campo de selección de extra con texto truncado (evita overflow).
class _SearchableExtraServiceField extends StatelessWidget {
  const _SearchableExtraServiceField({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final VendorExtraServiceCatalogItem selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(16),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: enabled
                ? AppColors.lightGray
                : AppColors.lightGray.withValues(alpha: 0.4),
          ),
        ),
        child: Text(
          selected.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: textTheme.bodyLarge?.copyWith(
            color: enabled
                ? AppColors.white
                : AppColors.white.withValues(alpha: 0.45),
            height: 1.25,
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet con búsqueda para elegir un extra del catálogo.
class _ExtraServicePickerSheet extends StatefulWidget {
  const _ExtraServicePickerSheet({
    required this.catalog,
    required this.selectedId,
  });

  final List<VendorExtraServiceCatalogItem> catalog;
  final String selectedId;

  @override
  State<_ExtraServicePickerSheet> createState() =>
      _ExtraServicePickerSheetState();
}

class _ExtraServicePickerSheetState extends State<_ExtraServicePickerSheet> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<VendorExtraServiceCatalogItem> get _filtered {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return widget.catalog;
    return widget.catalog
        .where((item) => item.name.toLowerCase().contains(query))
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final filtered = _filtered;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.72;

    return _BottomSheetShell(
      child: SizedBox(
        height: maxHeight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionTitle(title: l10n.contractDetailExtraServiceLabel),
            const SizedBox(height: 14),
            TextField(
              controller: _searchController,
              autofocus: true,
              textInputAction: TextInputAction.search,
              style: const TextStyle(color: AppColors.white),
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                labelText: l10n.contractDetailExtraSearchLabel,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          l10n.contractDetailExtraSearchEmpty,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: AppColors.lightGray.withValues(
                                  alpha: 0.8,
                                ),
                              ),
                        ),
                      ),
                    )
                  : ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        color: AppColors.white.withValues(alpha: 0.08),
                      ),
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        final isSelected = item.id == widget.selectedId;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          selected: isSelected,
                          selectedTileColor: AppColors.primary.withValues(
                            alpha: 0.12,
                          ),
                          title: Text(
                            item.name,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
                                  color: AppColors.white,
                                  fontWeight: isSelected
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  height: 1.3,
                                ),
                          ),
                          subtitle: item.curPrice == null
                              ? null
                              : Text(
                                  _money(item.curPrice),
                                  style: Theme.of(context).textTheme.labelMedium
                                      ?.copyWith(color: AppColors.cyan),
                                ),
                          trailing: isSelected
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: AppColors.cyan,
                                )
                              : null,
                          onTap: () => Navigator.of(context).pop(item),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LockedHint extends StatelessWidget {
  const _LockedHint({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.lock_outline_rounded,
          size: 16,
          color: AppColors.lightGray.withValues(alpha: 0.7),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.lightGray.withValues(alpha: 0.78),
            ),
          ),
        ),
      ],
    );
  }
}

/// Carrusel horizontal deslizable de evidencia fotográfica.
///
/// Muestra tarjetas grandes con desplazamiento tipo carrusel, indicador de
/// página (puntos), contador de fotos y un visor a pantalla completa con
/// zoom y navegación entre imágenes.
class _EvidenceCarousel extends StatefulWidget {
  const _EvidenceCarousel({
    required this.title,
    required this.images,
    required this.isBusy,
    required this.onAdd,
    required this.onRemove,
    this.removingUrl,
  });

  final String title;
  final List<String> images;
  final bool isBusy;
  final VoidCallback onAdd;
  final ValueChanged<String> onRemove;

  /// URL de la foto en proceso de eliminación (muestra spinner sobre esa tarjeta).
  final String? removingUrl;

  @override
  State<_EvidenceCarousel> createState() => _EvidenceCarouselState();
}

class _EvidenceCarouselState extends State<_EvidenceCarousel> {
  static const double _carouselHeight = 200;
  late final PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.86);
  }

  @override
  void didUpdateWidget(covariant _EvidenceCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Al eliminar una imagen, reajusta la página activa para no salir de rango.
    if (widget.images.isNotEmpty && _currentPage >= widget.images.length) {
      _currentPage = widget.images.length - 1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageController.hasClients) {
          _pageController.jumpToPage(_currentPage);
        }
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _openGallery(int index) {
    showDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierColor: AppColors.black.withValues(alpha: 0.94),
      builder: (context) => _EvidenceGalleryViewer(
        title: widget.title,
        images: widget.images,
        initialIndex: index,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final images = widget.images;
    final currentPage = images.isEmpty
        ? 0
        : _currentPage.clamp(0, images.length - 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      widget.title,
                      style: textTheme.labelLarge?.copyWith(
                        color: AppColors.lightGray,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (images.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    _CountBadge(count: images.length),
                  ],
                ],
              ),
            ),
            TextButton.icon(
              onPressed: widget.isBusy ? null : widget.onAdd,
              icon: const Icon(Icons.add_a_photo_rounded, size: 18),
              label: Text(l10n.contractDetailAddPhoto),
            ),
          ],
        ),
        if (images.isEmpty)
          _EvidenceEmpty(
            message: l10n.contractDetailNoEvidence,
            actionLabel: l10n.contractDetailAddPhoto,
            onAdd: widget.isBusy ? null : widget.onAdd,
          )
        else ...[
          const SizedBox(height: 6),
          SizedBox(
            height: _carouselHeight,
            child: PageView.builder(
              controller: _pageController,
              itemCount: images.length,
              onPageChanged: (index) => setState(() => _currentPage = index),
              itemBuilder: (context, index) {
                final url = images[index];
                final isRemoving = widget.removingUrl == url;
                return _EvidenceCarouselItem(
                  url: url,
                  position: index + 1,
                  total: images.length,
                  isRemoving: isRemoving,
                  onTap: widget.isBusy || isRemoving
                      ? null
                      : () => _openGallery(index),
                  onRemove: widget.isBusy || isRemoving
                      ? null
                      : () => widget.onRemove(url),
                );
              },
            ),
          ),
          if (images.length > 1) ...[
            const SizedBox(height: 12),
            _CarouselDots(count: images.length, current: currentPage),
          ],
        ],
      ],
    );
  }
}

class _EvidenceCarouselItem extends StatelessWidget {
  const _EvidenceCarouselItem({
    required this.url,
    required this.position,
    required this.total,
    required this.isRemoving,
    required this.onTap,
    required this.onRemove,
  });

  final String url;
  final int position;
  final int total;
  final bool isRemoving;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: GestureDetector(
        onTap: onTap,
        child: Hero(
          tag: 'evidence-$url',
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _NetworkPhoto(url: url),
                // Degradado inferior para dar profundidad y legibilidad.
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            AppColors.black.withValues(alpha: 0.45),
                          ],
                          stops: const [0.55, 1],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 10,
                  bottom: 10,
                  child: _GlassChip(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.zoom_out_map_rounded,
                          size: 14,
                          color: AppColors.white,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '$position/$total',
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (onRemove != null)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: _CircleIconButton(
                      icon: Icons.close_rounded,
                      onTap: onRemove!,
                    ),
                  ),
                // Overlay con spinner mientras se elimina esta foto.
                if (isRemoving)
                  Positioned.fill(
                    child: ColoredBox(
                      color: AppColors.black.withValues(alpha: 0.55),
                      child: const Center(
                        child: SizedBox(
                          width: 32,
                          height: 32,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.6,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppColors.white,
                            ),
                          ),
                        ),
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

/// Imagen de red con estados de carga y error para una mejor experiencia.
class _NetworkPhoto extends StatelessWidget {
  const _NetworkPhoto({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return Image.network(
      url,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return ColoredBox(
          color: AppColors.black.withValues(alpha: 0.25),
          child: Center(
            child: SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                value: progress.expectedTotalBytes == null
                    ? null
                    : progress.cumulativeBytesLoaded /
                          progress.expectedTotalBytes!,
                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.cyan),
              ),
            ),
          ),
        );
      },
      errorBuilder: (context, error, stack) => ColoredBox(
        color: AppColors.black.withValues(alpha: 0.3),
        child: Center(
          child: Icon(
            Icons.broken_image_rounded,
            color: AppColors.lightGray.withValues(alpha: 0.6),
            size: 32,
          ),
        ),
      ),
    );
  }
}

/// Placa translúcida reutilizable para superponer sobre las fotos.
class _GlassChip extends StatelessWidget {
  const _GlassChip({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.14)),
      ),
      child: child,
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: AppColors.black.withValues(alpha: 0.62),
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.white.withValues(alpha: 0.16)),
          ),
          child: Icon(icon, size: 16, color: AppColors.white),
        ),
      ),
    );
  }
}

/// Contador de fotos junto al título (p. ej. "3").
class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.cyan.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.cyan.withValues(alpha: 0.4)),
      ),
      child: Text(
        '$count',
        style: const TextStyle(
          color: AppColors.cyan,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Indicador de página tipo puntos para el carrusel.
class _CarouselDots extends StatelessWidget {
  const _CarouselDots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var index = 0; index < count; index++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: index == current ? 20 : 7,
            height: 7,
            decoration: BoxDecoration(
              color: index == current
                  ? AppColors.cyan
                  : AppColors.white.withValues(alpha: 0.24),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
      ],
    );
  }
}

/// Estado vacío del carrusel con acción para agregar la primera foto.
class _EvidenceEmpty extends StatelessWidget {
  const _EvidenceEmpty({
    required this.message,
    required this.actionLabel,
    required this.onAdd,
  });

  final String message;
  final String actionLabel;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: InkWell(
        onTap: onAdd,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 22),
          decoration: BoxDecoration(
            color: AppColors.black.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppColors.white.withValues(alpha: 0.1),
              width: 1.2,
            ),
          ),
          child: Column(
            children: [
              Icon(
                Icons.add_photo_alternate_rounded,
                color: AppColors.cyan.withValues(alpha: 0.85),
                size: 30,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.lightGray.withValues(alpha: 0.75),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                actionLabel,
                style: textTheme.labelMedium?.copyWith(
                  color: AppColors.cyan,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Visor a pantalla completa con navegación entre fotos y zoom.
class _EvidenceGalleryViewer extends StatefulWidget {
  const _EvidenceGalleryViewer({
    required this.title,
    required this.images,
    required this.initialIndex,
  });

  final String title;
  final List<String> images;
  final int initialIndex;

  @override
  State<_EvidenceGalleryViewer> createState() => _EvidenceGalleryViewerState();
}

class _EvidenceGalleryViewerState extends State<_EvidenceGalleryViewer> {
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.images;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.zero,
      child: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: PageView.builder(
                controller: _pageController,
                itemCount: images.length,
                onPageChanged: (index) => setState(() => _currentIndex = index),
                itemBuilder: (context, index) {
                  final url = images[index];
                  return Center(
                    child: Hero(
                      tag: 'evidence-$url',
                      child: InteractiveViewer(
                        minScale: 1,
                        maxScale: 4,
                        child: Image.network(
                          url,
                          fit: BoxFit.contain,
                          loadingBuilder: (context, child, progress) {
                            if (progress == null) return child;
                            return const Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  AppColors.cyan,
                                ),
                              ),
                            );
                          },
                          errorBuilder: (context, error, stack) => Icon(
                            Icons.broken_image_rounded,
                            color: AppColors.lightGray.withValues(alpha: 0.6),
                            size: 48,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Positioned(
              top: 8,
              left: 12,
              right: 12,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (images.length > 1)
                    _GlassChip(
                      child: Text(
                        '${_currentIndex + 1}/${images.length}',
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  const SizedBox(width: 8),
                  _CircleIconButton(
                    icon: Icons.close_rounded,
                    onTap: () => Navigator.of(context).pop(),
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

class _PriceSheet extends StatefulWidget {
  const _PriceSheet({
    required this.title,
    required this.label,
    required this.initialValue,
    required this.cancelLabel,
    required this.saveLabel,
    required this.onSave,
  });

  final String title;
  final String label;
  final double? initialValue;
  final String cancelLabel;
  final String saveLabel;

  /// Persiste el precio y devuelve `true` cuando la operación tuvo éxito.
  /// Mientras se resuelve, el sheet muestra un spinner y bloquea la edición.
  final Future<bool> Function(double unitPrice) onSave;

  @override
  State<_PriceSheet> createState() => _PriceSheetState();
}

class _PriceSheetState extends State<_PriceSheet> {
  late final TextEditingController _controller;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialValue == null
          ? ''
          : _compactNumber(widget.initialValue),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // Evita cerrar el sheet con el gesto de retroceso mientras se guarda.
    return PopScope(
      canPop: !_isSaving,
      child: _BottomSheetShell(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionTitle(title: widget.title),
            const SizedBox(height: 6),
            Text(
              widget.label,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.lightGray),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              enabled: !_isSaving,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              autofocus: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(l10n),
              style: const TextStyle(
                color: AppColors.white,
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
              decoration: InputDecoration(
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(left: 16, right: 8),
                  child: Text(
                    r'$',
                    style: TextStyle(
                      color: AppColors.cyan,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                prefixIconConstraints: const BoxConstraints(minWidth: 0),
                hintText: '0',
                hintStyle: TextStyle(
                  color: AppColors.white.withValues(alpha: 0.25),
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: TextButton(
                      onPressed: _isSaving
                          ? null
                          : () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.lightGray,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(widget.cancelLabel),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 52,
                    child: FilledButton.icon(
                      onPressed: _isSaving ? null : () => _submit(l10n),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.white,
                        disabledBackgroundColor: AppColors.primary.withValues(
                          alpha: 0.6,
                        ),
                        disabledForegroundColor: AppColors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      icon: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  AppColors.white,
                                ),
                              ),
                            )
                          : const Icon(Icons.check_rounded, size: 20),
                      label: Text(
                        widget.saveLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit(AppLocalizations l10n) async {
    if (_isSaving) return;
    final value = double.tryParse(_controller.text.replaceAll(',', '.').trim());
    if (value == null || value < 0) {
      AppFeedback.warning(
        context,
        message: l10n.contractDetailErrorInvalidPrice,
      );
      return;
    }
    // Oculta el teclado para que el spinner sea visible sin interferencias.
    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);
    final success = await widget.onSave(value);
    if (!mounted) return;
    if (success) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _isSaving = false);
    }
  }
}

class _ImageSourceSheet extends StatelessWidget {
  const _ImageSourceSheet({
    required this.title,
    required this.cameraLabel,
    required this.galleryLabel,
  });

  final String title;
  final String cameraLabel;
  final String galleryLabel;

  @override
  Widget build(BuildContext context) {
    return _BottomSheetShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SectionTitle(title: title),
          const SizedBox(height: 12),
          ListTile(
            leading: const Icon(Icons.photo_library_rounded),
            title: Text(galleryLabel),
            onTap: () => Navigator.of(context).pop(ImageSource.gallery),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_rounded),
            title: Text(cameraLabel),
            onTap: () => Navigator.of(context).pop(ImageSource.camera),
          ),
        ],
      ),
    );
  }
}

class _ConfirmSheet extends StatelessWidget {
  const _ConfirmSheet({
    required this.title,
    required this.message,
    required this.cancelLabel,
    required this.confirmLabel,
  });

  final String title;
  final String message;
  final String cancelLabel;
  final String confirmLabel;

  @override
  Widget build(BuildContext context) {
    return _BottomSheetShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SectionTitle(title: title),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.lightGray),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(cancelLabel),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: Text(confirmLabel),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BottomSheetShell extends StatelessWidget {
  const _BottomSheetShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: 12,
          right: 12,
          bottom: 12 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.darkSurface,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.white.withValues(alpha: 0.08)),
            boxShadow: [
              BoxShadow(
                color: AppColors.black.withValues(alpha: 0.35),
                blurRadius: 24,
                offset: const Offset(0, -6),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Indicador de arrastre para reforzar que es un bottom sheet.
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SurfaceCard extends StatelessWidget {
  const _SurfaceCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.07)),
      ),
      child: child,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        color: AppColors.white,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.42)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: color,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text, this.onTap});

  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final child = Row(
      children: [
        Icon(icon, size: 18, color: AppColors.cyan),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.lightGray),
          ),
        ),
      ],
    );
    if (onTap == null) return child;
    return InkWell(onTap: onTap, child: child);
  }
}

class _MoneyMetric extends StatelessWidget {
  const _MoneyMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: AppColors.lightGray.withValues(alpha: 0.62),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _ActionChipButton extends StatelessWidget {
  const _ActionChipButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, color: color),
      label: Text(label),
      style: OutlinedButton.styleFrom(foregroundColor: color),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return _SurfaceCard(
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: AppColors.lightGray),
      ),
    );
  }
}

class _DetailErrorState extends StatelessWidget {
  const _DetailErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: _SurfaceCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: AppColors.cyan,
                size: 42,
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
        ),
      ),
    );
  }
}

String _money(double? value) {
  if (value == null) return '--';
  return NumberFormat.currency(symbol: r'$').format(value);
}

double? _parseMoney(String value) {
  return double.tryParse(value.replaceAll(',', '.').trim());
}

bool _hasMaxTwoDecimals(String value) {
  final normalized = value.replaceAll(',', '.').trim();
  final dotIndex = normalized.indexOf('.');
  if (dotIndex == -1) return true;
  return normalized.length - dotIndex - 1 <= 2;
}

String _compactNumber(double? value) {
  if (value == null) return '--';
  if (value == value.roundToDouble()) return value.toStringAsFixed(0);
  return value.toStringAsFixed(2);
}

String _priceInputValue(double? value) {
  if (value == null) return '';
  return _compactNumber(value);
}

String _extraServiceName(
  VendorContractExtraService extra,
  List<VendorExtraServiceCatalogItem> catalog,
  AppLocalizations l10n,
) {
  for (final item in catalog) {
    if (item.id == extra.extraServiceId && item.name.trim().isNotEmpty) {
      return item.name.trim();
    }
  }
  if (extra.displayDescription.isNotEmpty) return extra.displayDescription;
  return l10n.contractDetailExtraFallback;
}

String _dateRange(BuildContext context, VendorContract contract) {
  final l10n = AppLocalizations.of(context)!;
  final formatter = DateFormat.yMMMd(
    Localizations.localeOf(context).toString(),
  );
  final start = contract.startDate == null
      ? '--'
      : formatter.format(contract.startDate!);
  final end = contract.endDate == null
      ? '--'
      : formatter.format(contract.endDate!);
  return '${l10n.contractDetailDates}: $start - $end';
}

String _serviceActionLabel(AppLocalizations l10n, String status) {
  return switch (status.toUpperCase()) {
    'IN_PROGRESS' => l10n.contractDetailServiceActionStart,
    'DELIVERED' => l10n.contractDetailServiceActionDeliver,
    'CANCELLED' || 'CANCELED' => l10n.contractDetailServiceActionReject,
    _ => l10n.contractStatusActionStart,
  };
}

IconData _serviceActionIcon(String status) {
  return switch (status.toUpperCase()) {
    'IN_PROGRESS' => Icons.play_arrow_rounded,
    'DELIVERED' => Icons.done_all_rounded,
    'CANCELLED' || 'CANCELED' => Icons.close_rounded,
    _ => Icons.arrow_forward_rounded,
  };
}

Color _serviceActionColor(String status) {
  return switch (status.toUpperCase()) {
    'DELIVERED' => AppColors.success,
    'CANCELLED' || 'CANCELED' => const Color(0xFFEF4444),
    _ => AppColors.primary,
  };
}

String _contractSuccess(AppLocalizations l10n, String status) {
  return switch (status) {
    'ACTIVE' => l10n.contractStatusSuccessAccepted,
    'CANCELLED' => l10n.contractStatusSuccessRejected,
    'IN_PROGRESS' => l10n.contractStatusSuccessStarted,
    'COMPLETED' => l10n.contractStatusSuccessCompleted,
    _ => l10n.contractStatusSuccessAccepted,
  };
}

String _dashboardErrorMessage(AppLocalizations l10n, Object error) {
  if (error is VendorDashboardException) {
    return switch (error.type) {
      VendorDashboardErrorType.unauthorized => l10n.errorSessionExpired,
      VendorDashboardErrorType.forbidden => l10n.dashboardErrorForbidden,
      VendorDashboardErrorType.notFound => l10n.dashboardErrorNotFound,
      VendorDashboardErrorType.badRequest =>
        l10n.contractStatusErrorInvalidTransition,
      VendorDashboardErrorType.network => l10n.errorNetwork,
      VendorDashboardErrorType.unknown => l10n.dashboardErrorUnknown,
    };
  }
  return l10n.dashboardErrorUnknown;
}

Future<void> _launchUri(String value) async {
  final uri = Uri.tryParse(value);
  if (uri == null) return;
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}
