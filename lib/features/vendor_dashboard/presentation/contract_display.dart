import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/vendor_contract_models.dart';
import '../domain/vendor_dashboard_models.dart';

String contractStatusLabel(
  AppLocalizations l10n,
  String status,
  String number,
) {
  final label = switch (status.toUpperCase()) {
    'DRAFT' => l10n.projectStatusDraft,
    'PENDING_APPROVAL' => l10n.projectStatusPendingApproval,
    'ACTIVE' => l10n.projectStatusActive,
    'IN_PROGRESS' => l10n.projectStatusInProgress,
    'ON_HOLD' => l10n.projectStatusOnHold,
    'DONE' || 'COMPLETED' => l10n.projectStatusCompleted,
    'TODO' || 'PENDING' => l10n.projectStatusPending,
    'CANCELLED' || 'CANCELED' => l10n.projectStatusCancelled,
    _ => l10n.projectStatusUnknown,
  };

  if (number.isEmpty) return label;
  return '$label · $number';
}

Color contractAccentColor(String status) {
  return switch (status.toUpperCase()) {
    'DONE' || 'COMPLETED' => AppColors.success,
    'ON_HOLD' => Colors.amberAccent,
    'DRAFT' || 'PENDING_APPROVAL' => AppColors.cyan,
    'CANCELLED' || 'CANCELED' => AppColors.lightGray,
    _ => AppColors.primary,
  };
}

String serviceStatusLabel(AppLocalizations l10n, String status) {
  return switch (status.toUpperCase()) {
    'PENDING' => l10n.contractDetailServiceStatusPending,
    'IN_PROGRESS' => l10n.contractDetailServiceStatusInProgress,
    'DELIVERED' => l10n.contractDetailServiceStatusDelivered,
    'CANCELLED' || 'CANCELED' => l10n.contractDetailServiceStatusCancelled,
    _ => l10n.projectStatusUnknown,
  };
}

Color serviceStatusColor(String status) {
  return switch (status.toUpperCase()) {
    'DELIVERED' => AppColors.success,
    'CANCELLED' || 'CANCELED' => const Color(0xFFEF4444),
    'IN_PROGRESS' => AppColors.primary,
    _ => AppColors.cyan,
  };
}

String dashboardProjectStatusLabel(
  AppLocalizations l10n,
  DashboardProject project,
) {
  return contractStatusLabel(l10n, project.status, project.number);
}

String vendorContractStatusLabel(
  AppLocalizations l10n,
  VendorContract contract,
) {
  return contractStatusLabel(l10n, contract.status, contract.number);
}
