import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';

/// Perfil con el que un usuario ingresa a la app.
enum UserRole {
  customer(Icons.person_outline, assetIcon: 'assets/icons/customer.png'),
  vendor(Icons.storefront_outlined, assetIcon: 'assets/icons/paint.png'),
  admin(Icons.admin_panel_settings_outlined, assetIcon: 'assets/icons/administrator.png');

  const UserRole(this.icon, {this.assetIcon});

  /// Icono representativo del rol en el selector.
  final IconData icon;

  /// Ruta opcional a un asset personalizado que reemplaza el icono Material.
  final String? assetIcon;

  /// Etiqueta localizada del rol.
  String label(AppLocalizations l10n) {
    return switch (this) {
      UserRole.customer => l10n.roleCustomer,
      UserRole.vendor => l10n.roleVendor,
      UserRole.admin => l10n.roleAdmin,
    };
  }
}
