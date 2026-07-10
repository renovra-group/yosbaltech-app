import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/user_role.dart';

/// Mantiene el rol seleccionado en el login para que el resto de la app
/// pueda leerlo (permisos, navegación condicional, etc.).
class UserRoleNotifier extends Notifier<UserRole> {
  @override
  UserRole build() => UserRole.customer;

  void select(UserRole role) => state = role;
}

final userRoleProvider = NotifierProvider<UserRoleNotifier, UserRole>(
  UserRoleNotifier.new,
);
