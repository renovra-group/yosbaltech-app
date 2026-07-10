import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_feedback.dart';
import '../../../l10n/app_localizations.dart';
import '../application/vendor_contracts_provider.dart';
import '../domain/vendor_contract_models.dart';
import '../domain/vendor_dashboard_models.dart';
import 'contract_display.dart';
import 'vendor_contract_card.dart';

/// Tarjeta de contrato con [Dismissible] para cambiar de estado (§6.4).
///
/// Gestos (solo estados accionables por el vendor):
/// - Deslizar a la izquierda (endToStart): aceptar / iniciar / completar
/// - Deslizar a la derecha (startToEnd): rechazar (`PENDING_APPROVAL`)
///
/// `DRAFT` y `CANCELLED` no admiten cambio de estado desde la app.
class DismissibleContractCard extends ConsumerWidget {
  const DismissibleContractCard({
    super.key,
    required this.contract,
    this.onTap,
  });

  final VendorContract contract;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final canChange = VendorContractStatusTransitions.canChange(
      contract.status,
    );
    // Solo `PENDING_APPROVAL` admite rechazo. Un contrato aceptado (ACTIVE) o
    // en progreso ya no se puede rechazar.
    final canReject =
        VendorContractStatusTransitions.rejectStatus(contract.status) != null;

    final card = VendorContractCard(contract: contract, onTap: onTap);

    if (!canChange) {
      return card;
    }

    return Dismissible(
      key: ValueKey('contract-status-${contract.id}-${contract.status}'),
      direction: canReject
          ? DismissDirection.horizontal
          : DismissDirection.endToStart,
      confirmDismiss: (direction) =>
          _confirmAndUpdate(context, ref, l10n, direction),
      background: canReject
          ? _SwipeBackground(
              alignment: Alignment.centerLeft,
              color: const Color(0xFFEF4444),
              icon: Icons.close_rounded,
              label: l10n.contractStatusActionReject,
            )
          : const SizedBox.shrink(),
      secondaryBackground: _SwipeBackground(
        alignment: Alignment.centerRight,
        color: _forwardColor(contract.status),
        icon: _forwardIcon(contract.status),
        label: _forwardLabel(l10n, contract.status),
      ),
      child: card,
    );
  }

  Future<bool> _confirmAndUpdate(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    DismissDirection direction,
  ) async {
    final forwardStatus = VendorContractStatusTransitions.forwardStatus(
      contract.status,
    );
    final rejectStatus = VendorContractStatusTransitions.rejectStatus(
      contract.status,
    );
    final awaiting = VendorContractStatusTransitions.isAwaitingDecision(
      contract.status,
    );

    // Acción primaria según el gesto (define el título del sheet).
    final primary = direction == DismissDirection.startToEnd
        ? rejectStatus
        : forwardStatus;
    if (primary == null) return false;

    final title = awaiting
        ? l10n.contractStatusDecisionTitle
        : _dialogTitle(l10n, primary);

    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => _ContractStatusSheet(
        title: title,
        contractName: contract.displayName,
        statusLabel: vendorContractStatusLabel(l10n, contract),
        statusColor: contractAccentColor(contract.status),
        awaiting: awaiting,
        forwardStatus: forwardStatus,
        forwardLabel: forwardStatus != null
            ? _dialogConfirm(l10n, forwardStatus)
            : '',
        forwardColor: _forwardColor(contract.status),
        forwardIcon: _forwardIcon(contract.status),
        rejectStatus: awaiting ? rejectStatus : null,
        rejectLabel: l10n.contractStatusActionReject,
        cancelLabel: l10n.contractStatusCancel,
      ),
    );

    if (chosen == null || !context.mounted) return false;

    try {
      await ref
          .read(vendorContractsProvider.notifier)
          .updateStatus(contractId: contract.id, status: chosen);

      if (context.mounted) {
        await AppFeedback.success(
          context,
          message: _successMessage(l10n, chosen),
        );
      }
      // No removemos el ítem: el estado se actualiza in-place.
      return false;
    } catch (error) {
      if (context.mounted) {
        await AppFeedback.error(
          context,
          message: _errorMessage(l10n, error),
        );
      }
      return false;
    }
  }

  static Color _forwardColor(String status) {
    return switch (status.toUpperCase()) {
      'PENDING_APPROVAL' => AppColors.success,
      'ACTIVE' => AppColors.primary,
      'IN_PROGRESS' => AppColors.cyan,
      _ => AppColors.primary,
    };
  }

  static IconData _forwardIcon(String status) {
    return switch (status.toUpperCase()) {
      'PENDING_APPROVAL' => Icons.check_rounded,
      'ACTIVE' => Icons.play_arrow_rounded,
      'IN_PROGRESS' => Icons.done_all_rounded,
      _ => Icons.arrow_forward_rounded,
    };
  }

  static String _forwardLabel(AppLocalizations l10n, String status) {
    return switch (status.toUpperCase()) {
      'PENDING_APPROVAL' => l10n.contractStatusActionAccept,
      'ACTIVE' => l10n.contractStatusActionStart,
      'IN_PROGRESS' => l10n.contractStatusActionComplete,
      _ => l10n.contractStatusActionAccept,
    };
  }

  static String _dialogTitle(AppLocalizations l10n, String nextStatus) {
    return switch (nextStatus) {
      'ACTIVE' => l10n.contractStatusConfirmAcceptTitle,
      'CANCELLED' => l10n.contractStatusConfirmRejectTitle,
      'IN_PROGRESS' => l10n.contractStatusConfirmStartTitle,
      'COMPLETED' => l10n.contractStatusConfirmCompleteTitle,
      _ => l10n.contractStatusConfirmAcceptTitle,
    };
  }

  static String _dialogConfirm(AppLocalizations l10n, String nextStatus) {
    return switch (nextStatus) {
      'ACTIVE' => l10n.contractStatusActionAccept,
      'CANCELLED' => l10n.contractStatusActionReject,
      'IN_PROGRESS' => l10n.contractStatusActionStart,
      'COMPLETED' => l10n.contractStatusActionComplete,
      _ => l10n.contractStatusActionAccept,
    };
  }

  static String _successMessage(AppLocalizations l10n, String nextStatus) {
    return switch (nextStatus) {
      'ACTIVE' => l10n.contractStatusSuccessAccepted,
      'CANCELLED' => l10n.contractStatusSuccessRejected,
      'IN_PROGRESS' => l10n.contractStatusSuccessStarted,
      'COMPLETED' => l10n.contractStatusSuccessCompleted,
      _ => l10n.contractStatusSuccessAccepted,
    };
  }

  static String _errorMessage(AppLocalizations l10n, Object error) {
    if (error is VendorDashboardException) {
      return switch (error.type) {
        VendorDashboardErrorType.unauthorized => l10n.errorSessionExpired,
        VendorDashboardErrorType.forbidden => l10n.dashboardErrorForbidden,
        VendorDashboardErrorType.notFound => l10n.dashboardErrorNotFound,
        VendorDashboardErrorType.badRequest =>
          l10n.contractStatusErrorInvalidTransition,
        VendorDashboardErrorType.network => l10n.errorNetwork,
        VendorDashboardErrorType.unknown => l10n.contractStatusErrorUnknown,
      };
    }
    return l10n.contractStatusErrorUnknown;
  }
}

/// Hoja modal de confirmación de cambio de estado con estética de marca.
///
/// Muestra el contrato, su estado actual y botones grandes y diferenciados
/// para aceptar/avanzar y (cuando aplica) rechazar.
class _ContractStatusSheet extends StatelessWidget {
  const _ContractStatusSheet({
    required this.title,
    required this.contractName,
    required this.statusLabel,
    required this.statusColor,
    required this.awaiting,
    required this.forwardStatus,
    required this.forwardLabel,
    required this.forwardColor,
    required this.forwardIcon,
    required this.rejectStatus,
    required this.rejectLabel,
    required this.cancelLabel,
  });

  static const _danger = Color(0xFFEF4444);

  final String title;
  final String contractName;
  final String statusLabel;
  final Color statusColor;
  final bool awaiting;
  final String? forwardStatus;
  final String forwardLabel;
  final Color forwardColor;
  final IconData forwardIcon;
  final String? rejectStatus;
  final String rejectLabel;
  final String cancelLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.darkSurface,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.white.withValues(alpha: 0.08)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 22),
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.assignment_rounded,
                    color: statusColor,
                    size: 30,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: textTheme.headlineSmall?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  contractName,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                _StatusChip(label: statusLabel, color: statusColor),
                const SizedBox(height: 26),
                if (forwardStatus != null)
                  _SheetActionButton(
                    label: forwardLabel,
                    icon: forwardIcon,
                    filled: true,
                    color: forwardColor,
                    onPressed: () => Navigator.of(context).pop(forwardStatus),
                  ),
                if (awaiting && rejectStatus != null) ...[
                  const SizedBox(height: 12),
                  _SheetActionButton(
                    label: rejectLabel,
                    icon: Icons.close_rounded,
                    filled: false,
                    color: _danger,
                    onPressed: () => Navigator.of(context).pop(rejectStatus),
                  ),
                ],
                const SizedBox(height: 6),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.lightGray.withValues(alpha: 0.8),
                    minimumSize: const Size.fromHeight(44),
                  ),
                  child: Text(cancelLabel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Chip con el estado actual del contrato.
class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Botón de acción a todo lo ancho: relleno (avanzar) o contorno (rechazar).
class _SheetActionButton extends StatelessWidget {
  const _SheetActionButton({
    required this.label,
    required this.icon,
    required this.filled,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool filled;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 20, color: filled ? AppColors.white : color),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            color: filled ? AppColors.white : color,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ],
    );

    return Semantics(
      button: true,
      label: label,
      child: SizedBox(
        width: double.infinity,
        height: 54,
        child: Material(
          color: filled ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(16),
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: filled
                    ? null
                    : Border.all(
                        color: color.withValues(alpha: 0.7),
                        width: 1.5,
                      ),
              ),
              child: Center(child: child),
            ),
          ),
        ),
      ),
    );
  }
}

class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({
    required this.alignment,
    required this.color,
    required this.icon,
    required this.label,
  });

  final Alignment alignment;
  final Color color;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: alignment == Alignment.centerLeft
            ? [
                Icon(icon, color: AppColors.white),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ]
            : [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(icon, color: AppColors.white),
              ],
      ),
    );
  }
}
