import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_feedback.dart';
import '../../../l10n/app_localizations.dart';
import '../../vendor_dashboard/application/vendor_contracts_provider.dart';
import '../domain/payroll_models.dart';

/// Pantalla de nómina y listado de pagos del vendor.
///
/// Se incrusta directamente en el `IndexedStack` de la pantalla principal,
/// por lo que no define su propio `Scaffold` para conservar la barra flotante.
class PayrollScreen extends ConsumerStatefulWidget {
  const PayrollScreen({super.key});

  @override
  ConsumerState<PayrollScreen> createState() => _PayrollScreenState();
}

class _PayrollScreenState extends ConsumerState<PayrollScreen> {
  String _activeFilter = 'all'; // 'all', 'paid', 'pending', 'overdue'

  /// Genera una lista de transacciones simuladas basadas en los contratos reales.
  List<PayrollTransaction> _generateTransactions(WidgetRef ref) {
    final contractsState = ref.watch(vendorContractsProvider);
    final contracts = contractsState.value?.contracts ?? [];

    final now = DateTime.now();
    final list = <PayrollTransaction>[];

    if (contracts.isNotEmpty) {
      for (var i = 0; i < contracts.length; i++) {
        final contract = contracts[i];
        final totalAmount = contract.total ?? 5000.0;

        // Para cada contrato, generamos 1-2 transacciones de pago
        if (i % 2 == 0) {
          // Contrato con un pago completado y uno pendiente
          list.add(
            PayrollTransaction(
              id: 'pay_${contract.id}_1',
              contractId: contract.id,
              contractName: contract.displayName,
              reference: 'FAC-2026-${100 + i}',
              amount: totalAmount * 0.6,
              dueDate: now.subtract(const Duration(days: 15)),
              paymentDate: now.subtract(const Duration(days: 14)),
              status: PayrollStatus.paid,
            ),
          );
          list.add(
            PayrollTransaction(
              id: 'pay_${contract.id}_2',
              contractId: contract.id,
              contractName: contract.displayName,
              reference: 'FAC-2026-${200 + i}',
              amount: totalAmount * 0.4,
              dueDate: now.add(const Duration(days: 12)),
              status: PayrollStatus.pending,
            ),
          );
        } else {
          // Contrato con un único pago (pagado o vencido)
          final isOverdue = i == 1; // Hacer el segundo contrato vencido para variedad
          list.add(
            PayrollTransaction(
              id: 'pay_${contract.id}_1',
              contractId: contract.id,
              contractName: contract.displayName,
              reference: 'FAC-2026-${300 + i}',
              amount: totalAmount,
              dueDate: isOverdue
                  ? now.subtract(const Duration(days: 5))
                  : now.subtract(const Duration(days: 30)),
              paymentDate: isOverdue ? null : now.subtract(const Duration(days: 29)),
              status: isOverdue ? PayrollStatus.overdue : PayrollStatus.paid,
            ),
          );
        }
      }
    } else {
      // Mock de respaldo en caso de no haber contratos cargados
      list.addAll([
        PayrollTransaction(
          id: 'pay_mock_1',
          contractId: 'c1',
          contractName: 'Residencial Mirador - Obra Estructura',
          reference: 'FAC-2026-001',
          amount: 4500.0,
          dueDate: now.subtract(const Duration(days: 20)),
          paymentDate: now.subtract(const Duration(days: 18)),
          status: PayrollStatus.paid,
        ),
        PayrollTransaction(
          id: 'pay_mock_2',
          contractId: 'c1',
          contractName: 'Residencial Mirador - Acabados',
          reference: 'FAC-2026-002',
          amount: 3000.0,
          dueDate: now.add(const Duration(days: 15)),
          status: PayrollStatus.pending,
        ),
        PayrollTransaction(
          id: 'pay_mock_3',
          contractId: 'c2',
          contractName: 'Edificio Central - Cimentación',
          reference: 'FAC-2026-003',
          amount: 8200.0,
          dueDate: now.subtract(const Duration(days: 4)),
          status: PayrollStatus.overdue,
        ),
        PayrollTransaction(
          id: 'pay_mock_4',
          contractId: 'c3',
          contractName: 'Torre Alameda - Pintura Exterior',
          reference: 'FAC-2026-004',
          amount: 2100.0,
          dueDate: now.subtract(const Duration(days: 45)),
          paymentDate: now.subtract(const Duration(days: 45)),
          status: PayrollStatus.paid,
        ),
      ]);
    }

    // Ordenar por fecha de vencimiento descendente
    list.sort((a, b) => b.dueDate.compareTo(a.dueDate));
    return list;
  }

  PayrollSummary _calculateSummary(List<PayrollTransaction> transactions) {
    double paid = 0.0;
    double pending = 0.0;
    DateTime? nextDate;
    double nextAmount = 0.0;

    final now = DateTime.now();

    for (final tx in transactions) {
      if (tx.status == PayrollStatus.paid) {
        paid += tx.amount;
      } else {
        pending += tx.amount;
        if (tx.status == PayrollStatus.pending && tx.dueDate.isAfter(now)) {
          if (nextDate == null || tx.dueDate.isBefore(nextDate)) {
            nextDate = tx.dueDate;
            nextAmount = tx.amount;
          }
        }
      }
    }

    return PayrollSummary(
      totalPaid: paid,
      pendingAmount: pending,
      nextPaymentDate: nextDate,
      nextPaymentAmount: nextAmount,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;

    final allTransactions = _generateTransactions(ref);
    final summary = _calculateSummary(allTransactions);

    // Filtrado
    final filteredTransactions = allTransactions.where((tx) {
      if (_activeFilter == 'paid') return tx.status == PayrollStatus.paid;
      if (_activeFilter == 'pending') return tx.status == PayrollStatus.pending;
      if (_activeFilter == 'overdue') return tx.status == PayrollStatus.overdue;
      return true;
    }).toList();

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () => ref.read(vendorContractsProvider.notifier).refresh(),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Encabezado de la pantalla
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.payrollHeaderTitle,
                      style: textTheme.headlineSmall?.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.payrollHeaderSubtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.lightGray.withValues(alpha: 0.7),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),

            // Resumen de Métricas
            SliverToBoxAdapter(
              child: _PayrollSummaryWidget(summary: summary),
            ),

            // Filtros rápidos
            SliverToBoxAdapter(
              child: _FilterBarWidget(
                activeFilter: _activeFilter,
                onFilterChanged: (filter) => setState(() => _activeFilter = filter),
              ),
            ),

            // Lista de pagos
            if (filteredTransactions.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 48,
                          color: AppColors.lightGray.withValues(alpha: 0.3),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l10n.payrollEmptyState,
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.lightGray.withValues(alpha: 0.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final tx = filteredTransactions[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: _TransactionCard(
                          transaction: tx,
                          onTap: () => _showTransactionDetails(context, tx),
                        ),
                      );
                    },
                    childCount: filteredTransactions.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showTransactionDetails(BuildContext context, PayrollTransaction tx) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => _TransactionDetailsSheet(transaction: tx),
    );
  }
}

/// Widget para las tarjetas de métricas financieras.
class _PayrollSummaryWidget extends StatelessWidget {
  const _PayrollSummaryWidget({required this.summary});

  final PayrollSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final formatCurrency = NumberFormat.simpleCurrency(decimalDigits: 2);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Row(
        children: [
          // Total Cobrado
          _StatCard(
            title: l10n.payrollStatTotalPaid,
            value: formatCurrency.format(summary.totalPaid),
            icon: Icons.check_circle_outline,
            accentColor: AppColors.success,
          ),
          const SizedBox(width: 12),
          // Pendiente
          _StatCard(
            title: l10n.payrollStatPending,
            value: formatCurrency.format(summary.pendingAmount),
            icon: Icons.hourglass_empty_outlined,
            accentColor: AppColors.cyan,
          ),
          const SizedBox(width: 12),
          // Próximo Pago
          _StatCard(
            title: l10n.payrollStatNext,
            value: summary.nextPaymentDate != null
                ? '${formatCurrency.format(summary.nextPaymentAmount)}\n(${DateFormat('d MMM').format(summary.nextPaymentDate!)})'
                : '--',
            icon: Icons.calendar_today_outlined,
            accentColor: AppColors.primary,
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.accentColor,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: 152,
      height: 110,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.05),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.lightGray.withValues(alpha: 0.6),
                  fontWeight: FontWeight.w600,
                ),
              ),
              Icon(
                icon,
                size: 16,
                color: accentColor,
              ),
            ],
          ),
          const Spacer(),
          Text(
            value,
            style: textTheme.titleMedium?.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.bold,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Barra de filtros rápidos de nómina.
class _FilterBarWidget extends StatelessWidget {
  const _FilterBarWidget({
    required this.activeFilter,
    required this.onFilterChanged,
  });

  final String activeFilter;
  final ValueChanged<String> onFilterChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    final filters = [
      ('all', l10n.payrollFilterAll),
      ('paid', l10n.payrollFilterPaid),
      ('pending', l10n.payrollFilterPending),
      ('overdue', l10n.payrollFilterOverdue),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Row(
        children: [
          for (final filter in filters)
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: _FilterChip(
                label: filter.$2,
                isActive: activeFilter == filter.$1,
                onTap: () => onFilterChanged(filter.$1),
              ),
            ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primary : AppColors.darkSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? AppColors.primary : AppColors.white.withValues(alpha: 0.08),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isActive ? AppColors.white : AppColors.lightGray.withValues(alpha: 0.8),
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

/// Tarjeta de transacción individual en el listado.
class _TransactionCard extends StatelessWidget {
  const _TransactionCard({
    required this.transaction,
    required this.onTap,
  });

  final PayrollTransaction transaction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final formatCurrency = NumberFormat.simpleCurrency(decimalDigits: 2);

    final (statusColor, statusBg, statusTextKey) = switch (transaction.status) {
      PayrollStatus.paid => (
          AppColors.success,
          AppColors.success.withValues(alpha: 0.1),
          'payrollFilterPaid',
        ),
      PayrollStatus.pending => (
          AppColors.cyan,
          AppColors.cyan.withValues(alpha: 0.1),
          'payrollFilterPending',
        ),
      PayrollStatus.overdue => (
          const Color(0xFFEF4444),
          const Color(0xFFEF4444).withValues(alpha: 0.1),
          'payrollFilterOverdue',
        ),
    };

    final l10n = AppLocalizations.of(context)!;
    final statusText = switch (transaction.status) {
      PayrollStatus.paid => l10n.payrollFilterPaid,
      PayrollStatus.pending => l10n.payrollFilterPending,
      PayrollStatus.overdue => l10n.payrollFilterOverdue,
    };

    final dateLabel = transaction.status == PayrollStatus.paid
        ? '${l10n.payrollDetailPaymentDate}: ${DateFormat('dd/MM/yyyy').format(transaction.paymentDate!)}'
        : '${l10n.payrollDetailDueDate}: ${DateFormat('dd/MM/yyyy').format(transaction.dueDate)}';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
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
                            transaction.contractName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyLarge?.copyWith(
                              color: AppColors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${l10n.payrollDetailReference}: ${transaction.reference}',
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.lightGray.withValues(alpha: 0.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      formatCurrency.format(transaction.amount),
                      style: textTheme.titleMedium?.copyWith(
                        color: transaction.status == PayrollStatus.paid
                            ? AppColors.success
                            : AppColors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      dateLabel,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.lightGray.withValues(alpha: 0.7),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: statusColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            statusText,
                            style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ],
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

/// Bottom Sheet elegante para los detalles de la transacción.
class _TransactionDetailsSheet extends StatelessWidget {
  const _TransactionDetailsSheet({required this.transaction});

  final PayrollTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final formatCurrency = NumberFormat.simpleCurrency(decimalDigits: 2);

    final statusColor = switch (transaction.status) {
      PayrollStatus.paid => AppColors.success,
      PayrollStatus.pending => AppColors.cyan,
      PayrollStatus.overdue => const Color(0xFFEF4444),
    };

    final statusText = switch (transaction.status) {
      PayrollStatus.paid => l10n.payrollFilterPaid,
      PayrollStatus.pending => l10n.payrollFilterPending,
      PayrollStatus.overdue => l10n.payrollFilterOverdue,
    };

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Barra de agarre para BottomSheet
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.lightGray.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            l10n.payrollDetailTitle,
            style: textTheme.titleLarge?.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),

          // Tarjeta de Monto Principal
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.darkBackground,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.white.withValues(alpha: 0.05),
              ),
            ),
            child: Column(
              children: [
                Text(
                  l10n.payrollDetailAmount,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.lightGray.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  formatCurrency.format(transaction.amount),
                  style: textTheme.headlineMedium?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Detalles descriptivos
          _DetailRow(
            label: l10n.payrollDetailContract,
            value: transaction.contractName,
          ),
          const _DetailSeparator(),
          _DetailRow(
            label: l10n.payrollDetailReference,
            value: transaction.reference,
          ),
          const _DetailSeparator(),
          _DetailRow(
            label: l10n.payrollDetailStatus,
            value: statusText,
            valueColor: statusColor,
          ),
          const _DetailSeparator(),
          _DetailRow(
            label: l10n.payrollDetailDueDate,
            value: DateFormat('dd/MM/yyyy').format(transaction.dueDate),
          ),
          if (transaction.status == PayrollStatus.paid && transaction.paymentDate != null) ...[
            const _DetailSeparator(),
            _DetailRow(
              label: l10n.payrollDetailPaymentDate,
              value: DateFormat('dd/MM/yyyy').format(transaction.paymentDate!),
            ),
          ],
          const SizedBox(height: 32),

          // Botón de descargar recibo
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                AppFeedback.success(
                  context,
                  message: '${l10n.payrollDetailInvoiceAction}: ${transaction.reference}.pdf',
                );
              },
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: Text(l10n.payrollDetailInvoiceAction),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(26),
                ),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.lightGray.withValues(alpha: 0.6),
            ),
          ),
          const Spacer(),
          Expanded(
            flex: 2,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: textTheme.bodyMedium?.copyWith(
                color: valueColor ?? AppColors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailSeparator extends StatelessWidget {
  const _DetailSeparator();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: Divider(
        color: AppColors.white.withValues(alpha: 0.05),
        height: 1,
      ),
    );
  }
}
