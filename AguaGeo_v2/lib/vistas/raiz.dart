import 'package:flutter/material.dart';

import '../estado/app_scope.dart';
import '../widgets/comunes.dart';
import 'admin/shell_admin.dart';
import 'auth/login_vista.dart';
import 'cliente/shell_cliente.dart';

/// Decide qué mostrar según la sesión: login, cliente o administrador.
class Raiz extends StatelessWidget {
  const Raiz({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      child: s.cargando && s.auth.usuarioActual != null
          ? const Scaffold(key: ValueKey('cargando'), body: Cargando())
          : !s.activa
          ? const LoginVista(key: ValueKey('login'))
          : s.esAdmin
              ? const ShellAdmin(key: ValueKey('admin'))
              : const ShellCliente(key: ValueKey('cliente')),
    );
  }
}
