import 'package:flutter/material.dart';

import '../../core/tema.dart';
import 'clientes_admin_vista.dart';
import 'mas_admin_vista.dart';
import 'panel_admin_vista.dart';
import 'reportes_admin_vista.dart';
import 'solicitudes_admin_vista.dart';

class ShellAdmin extends StatefulWidget {
  const ShellAdmin({super.key});

  static void irA(BuildContext context, int i) => context.findAncestorStateOfType<_ShellAdminState>()?._ir(i);

  @override
  State<ShellAdmin> createState() => _ShellAdminState();
}

class _ShellAdminState extends State<ShellAdmin> {
  int _i = 0;
  void _ir(int i) => setState(() => _i = i);

  @override
  Widget build(BuildContext context) {
    const paginas = [PanelAdminVista(), SolicitudesAdminVista(), ReportesAdminVista(), ClientesAdminVista(), MasAdminVista()];
    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        child: KeyedSubtree(key: ValueKey(_i), child: paginas[_i]),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(boxShadow: AppTema.sombra),
        child: NavigationBar(
          selectedIndex: _i,
          onDestinationSelected: _ir,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard_rounded), label: 'Panel'),
            NavigationDestination(icon: Icon(Icons.fact_check_outlined), selectedIcon: Icon(Icons.fact_check_rounded), label: 'Solicitudes'),
            NavigationDestination(icon: Icon(Icons.water_damage_outlined), selectedIcon: Icon(Icons.water_damage_rounded), label: 'Reportes'),
            NavigationDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups_rounded), label: 'Clientes'),
            NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view_rounded), label: 'Más'),
          ],
        ),
      ),
    );
  }
}
