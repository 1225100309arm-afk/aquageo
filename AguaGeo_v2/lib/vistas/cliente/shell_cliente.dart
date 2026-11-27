import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/tema.dart';
import '../../datos/modelos/notificacion.dart';
import '../../estado/app_scope.dart';
import '../../widgets/iconos.dart';
import 'inicio_vista.dart';
import 'pagos_vista.dart';
import 'perfil_vista.dart';
import 'reportes_vista.dart';
import 'solicitudes_vista.dart';

/// Navegación principal del cliente + banner de notificaciones en tiempo real.
class ShellCliente extends StatefulWidget {
  const ShellCliente({super.key});

  /// Permite cambiar de pestaña desde otras pantallas.
  static void irA(BuildContext context, int indice) =>
      context.findAncestorStateOfType<_ShellClienteState>()?._ir(indice);

  @override
  State<ShellCliente> createState() => _ShellClienteState();
}

class _ShellClienteState extends State<ShellCliente> {
  int _indice = 0;
  StreamSubscription<Notificacion>? _sub;

  void _ir(int i) => setState(() => _indice = i);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sub ??= AppScope.leer(context).nuevas.listen(_mostrarBanner);
  }

  void _mostrarBanner(Notificacion n) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearMaterialBanners();
    messenger.showMaterialBanner(
      MaterialBanner(
        backgroundColor: AppTema.superficie,
        elevation: 3,
        leading: Icon(Iconos.notificacion(n.tipo), color: Iconos.colorNotificacion(n.tipo)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(n.titulo, style: const TextStyle(fontWeight: FontWeight.w800)),
            if (n.cuerpo.isNotEmpty) Text(n.cuerpo, maxLines: 2, overflow: TextOverflow.ellipsis),
          ],
        ),
        actions: [TextButton(onPressed: messenger.hideCurrentMaterialBanner, child: const Text('OK'))],
      ),
    );
    Future<void>.delayed(const Duration(seconds: 5), () {
      if (mounted) messenger.hideCurrentMaterialBanner();
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const paginas = [InicioVista(), PagosVista(), SolicitudesVista(), ReportesVista(), PerfilVista()];
    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutCubic,
        transitionBuilder: (c, a) => FadeTransition(opacity: a, child: c),
        child: KeyedSubtree(key: ValueKey(_indice), child: paginas[_indice]),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(boxShadow: AppTema.sombra),
        child: NavigationBar(
          selectedIndex: _indice,
          onDestinationSelected: _ir,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Inicio'),
            NavigationDestination(
                icon: Icon(Icons.account_balance_wallet_outlined),
                selectedIcon: Icon(Icons.account_balance_wallet_rounded),
                label: 'Pagos'),
            NavigationDestination(
                icon: Icon(Icons.assignment_outlined), selectedIcon: Icon(Icons.assignment_rounded), label: 'Solicitudes'),
            NavigationDestination(
                icon: Icon(Icons.water_damage_outlined), selectedIcon: Icon(Icons.water_damage_rounded), label: 'Reportes'),
            NavigationDestination(icon: Icon(Icons.person_outline_rounded), selectedIcon: Icon(Icons.person_rounded), label: 'Perfil'),
          ],
        ),
      ),
    );
  }
}
