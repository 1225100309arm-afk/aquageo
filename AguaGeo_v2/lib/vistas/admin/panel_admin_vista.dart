import 'package:flutter/material.dart';

import '../../core/errores.dart';
import '../../core/formato.dart';
import '../../core/tema.dart';
import '../../datos/modelos/notificacion.dart';
import '../../estado/app_scope.dart';
import '../../widgets/comunes.dart';
import 'shell_admin.dart';

class PanelAdminVista extends StatefulWidget {
  const PanelAdminVista({super.key});
  @override
  State<PanelAdminVista> createState() => _PanelAdminVistaState();
}

class _PanelAdminVistaState extends State<PanelAdminVista> {
  late Future<ResumenAdmin> _resumen;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resumen = AppScope.leer(context).admin.resumen();
  }

  void _recargar() => setState(() => _resumen = AppScope.leer(context).admin.resumen());

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {
        _recargar();
        await _resumen;
      },
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          EncabezadoOla(
            gradiente: AppTema.gradienteAdmin,
            alto: 150,
            child: const Padding(
              padding: EdgeInsets.fromLTRB(22, 16, 22, 0),
              child: Row(
                children: [
                  IconoTinte(Icons.admin_panel_settings_rounded, color: Colors.white, tamano: 48),
                  SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Panel de control', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                      Text('Organismo operador de agua', style: TextStyle(color: Colors.white70)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
            child: FutureBuilder<ResumenAdmin>(
              future: _resumen,
              builder: (context, snap) {
                if (snap.hasError) return ErrorConReintento(mensaje: mensajeError(snap.error!), onReintentar: _recargar);
                if (!snap.hasData) return const Padding(padding: EdgeInsets.all(40), child: Cargando());
                final r = snap.data!;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Tarjeta(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Cobranza', style: TextStyle(color: AppTema.textoSuave, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 6),
                          Text(Formato.moneda(r.recaudado), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
                          Text('recaudado · ${Formato.moneda(r.porCobrar)} por cobrar',
                              style: const TextStyle(color: AppTema.textoSuave)),
                          const SizedBox(height: 14),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: r.avanceCobranza),
                              duration: const Duration(milliseconds: 900),
                              builder: (_, v, __) => LinearProgressIndicator(
                                value: v,
                                minHeight: 10,
                                backgroundColor: AppTema.borde,
                                color: AppTema.exito,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text('${(r.avanceCobranza * 100).toStringAsFixed(0)}% cobrado',
                              style: const TextStyle(fontWeight: FontWeight.w700, color: AppTema.exito)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.45,
                      children: [
                        _Kpi('Solicitudes por revisar', '${r.solicitudesRevision}', Icons.fact_check_rounded, AppTema.alerta,
                            () => ShellAdmin.irA(context, 1)),
                        _Kpi('Fugas abiertas', '${r.reportesAbiertos}', Icons.water_damage_rounded, AppTema.peligro,
                            () => ShellAdmin.irA(context, 2)),
                        _Kpi('Clientes', '${r.clientes}', Icons.groups_rounded, AppTema.info, () => ShellAdmin.irA(context, 3)),
                        _Kpi('Con adeudo', '${r.conAdeudo}', Icons.money_off_rounded, AppTema.violeta, () => ShellAdmin.irA(context, 3)),
                        _Kpi('Pagos confirmados', '${r.pagos}', Icons.verified_rounded, AppTema.exito, () => ShellAdmin.irA(context, 4)),
                        _Kpi('Transferencias', '${r.transferencias}', Icons.swap_horiz_rounded, AppTema.acento, () => ShellAdmin.irA(context, 4)),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi(this.titulo, this.valor, this.icono, this.color, this.onTap);
  final String titulo;
  final String valor;
  final IconData icono;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tarjeta(
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconoTinte(icono, color: color, tamano: 36),
          Text(valor, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          Text(titulo, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppTema.textoSuave, fontSize: 12.5)),
        ],
      ),
    );
  }
}
