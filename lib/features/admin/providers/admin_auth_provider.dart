import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AdminRole { none, admin, counterManager }

class AdminAuthNotifier extends Notifier<AdminRole> {
  @override
  AdminRole build() => AdminRole.none;

  void login(AdminRole role) => state = role;
  void logout() => state = AdminRole.none;
}

final isAdminAuthProvider = NotifierProvider<AdminAuthNotifier, AdminRole>(() {
  return AdminAuthNotifier();
});
