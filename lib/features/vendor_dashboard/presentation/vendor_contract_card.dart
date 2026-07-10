import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/vendor_contract_models.dart';
import 'contract_display.dart';

/// Tarjeta enriquecida de un contrato del vendor, con la línea de diseño
/// oscura de la marca: barra de acento por estado, ícono de servicio, número,
/// chip de estado, servicios, direcciones (concatenadas), monto, fechas y el
/// cliente. Toda la tarjeta es accionable vía [onTap].
class VendorContractCard extends StatelessWidget {
  const VendorContractCard({super.key, required this.contract, this.onTap});

  final VendorContract contract;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final accent = contractAccentColor(contract.status);
    final statusLabel = contractStatusLabel(l10n, contract.status, '');
    final addresses = contract.serviceAddresses;
    final services = contract.serviceNames;
    final customer = contract.quote?.customer;
    final progress = contract.progress;

    return Semantics(
      button: true,
      label: '${contract.displayName} · $statusLabel',
      child: Material(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4, color: accent),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: AppColors.white.withValues(alpha: 0.06),
                      ),
                      borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(20),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Header(
                          accent: accent,
                          number: contract.number,
                          title: contract.displayName,
                          statusLabel: statusLabel,
                        ),
                        if (services.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          _IconLine(
                            icon: Icons.handyman_rounded,
                            text: services,
                            color: AppColors.lightGray.withValues(alpha: 0.85),
                          ),
                        ],
                        if (addresses.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          _IconLine(
                            icon: Icons.location_on_rounded,
                            text: addresses,
                            color: AppColors.cyan,
                            maxLines: 2,
                          ),
                        ],
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _Metric(
                                label: l10n.contractDetailTotal,
                                value: _money(contract.total),
                                valueColor: accent,
                              ),
                            ),
                            Expanded(
                              child: _Metric(
                                label: l10n.contractDetailDates,
                                value: _dateRange(locale, contract),
                              ),
                            ),
                          ],
                        ),
                        if (progress > 0) ...[
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: progress,
                                    minHeight: 6,
                                    color: accent,
                                    backgroundColor: AppColors.white
                                        .withValues(alpha: 0.08),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                '${(progress * 100).round()}%',
                                style: textTheme.labelMedium?.copyWith(
                                  color: accent,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (customer != null) ...[
                          const SizedBox(height: 14),
                          Divider(
                            height: 1,
                            color: AppColors.white.withValues(alpha: 0.07),
                          ),
                          const SizedBox(height: 12),
                          _CustomerRow(customer: customer, accent: accent),
                        ],
                      ],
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

class _Header extends StatelessWidget {
  const _Header({
    required this.accent,
    required this.number,
    required this.title,
    required this.statusLabel,
  });

  final Color accent;
  final String number;
  final String title;
  final String statusLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            Icons.home_repair_service_rounded,
            color: accent,
            size: 24,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (number.isNotEmpty)
                    Flexible(
                      child: Text(
                        '#$number',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelMedium?.copyWith(
                          color: AppColors.lightGray.withValues(alpha: 0.65),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  if (number.isNotEmpty) const SizedBox(width: 8),
                  _StatusChip(label: statusLabel, color: accent),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleMedium?.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _IconLine extends StatelessWidget {
  const _IconLine({
    required this.icon,
    required this.text,
    required this.color,
    this.maxLines = 1,
  });

  final IconData icon;
  final String text;
  final Color color;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 15, color: color),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.lightGray.withValues(alpha: 0.9),
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    this.valueColor = AppColors.white,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: textTheme.labelSmall?.copyWith(
            color: AppColors.lightGray.withValues(alpha: 0.55),
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.titleSmall?.copyWith(
            color: valueColor,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _CustomerRow extends StatelessWidget {
  const _CustomerRow({required this.customer, required this.accent});

  final VendorContractCustomer customer;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final subtitle = _location(customer);
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.cyan.withValues(alpha: 0.18),
            shape: BoxShape.circle,
          ),
          child: Text(
            _initials(customer.name),
            style: textTheme.labelMedium?.copyWith(
              color: AppColors.cyan,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                customer.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.lightGray.withValues(alpha: 0.65),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Icon(
          Icons.chevron_right_rounded,
          color: AppColors.lightGray.withValues(alpha: 0.5),
        ),
      ],
    );
  }
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) {
    final first = parts.first;
    return first.substring(0, first.length >= 2 ? 2 : 1).toUpperCase();
  }
  return (parts.first[0] + parts[1][0]).toUpperCase();
}

String? _location(VendorContractCustomer customer) {
  final city = customer.city?.name.trim();
  final state = customer.city?.stateCode?.trim();
  if (city != null && city.isNotEmpty) {
    if (state != null && state.isNotEmpty) return '$city, $state';
    return city;
  }
  final address = customer.address?.trim();
  if (address != null && address.isNotEmpty) return address;
  return null;
}

String _money(double? value) {
  if (value == null) return '--';
  return NumberFormat.currency(symbol: r'$').format(value);
}

String _dateRange(String locale, VendorContract contract) {
  final formatter = DateFormat('dd/MM/yyyy', locale);
  final start = contract.startDate;
  final end = contract.endDate;
  if (start != null && end != null) {
    if (start.year == end.year &&
        start.month == end.month &&
        start.day == end.day) {
      return formatter.format(start);
    }
    return '${formatter.format(start)} – ${formatter.format(end)}';
  }
  if (start != null) return formatter.format(start);
  if (end != null) return formatter.format(end);
  return '--';
}
