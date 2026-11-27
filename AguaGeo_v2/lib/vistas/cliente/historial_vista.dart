import 'package:flutter/material.dart';

import '../../core/errores.dart';
import '../../core/formato.dart';
import '../../core/tema.dart';
import '../../core/transiciones.dart';
import '../../datos/modelos/finanzas.dart';
import '../../datos/modelos/reporte.dart';
import '../../datos/modelos/solicitud.dart';
import '../../estado/app_scope.dart';
import '../../widgets/comunes.dart';
import '../../widgets/iconos.dart';
import 'comprobante_vista.dart';

/// Un movimiento del historial del cliente (pago, solicitud o reporte).
class _Movimiento {
  const _Movimiento({
    required this.tipo,
    required this.icono,
    required this.color,
    required this.titulo,
    required this.detalle,
    required this.fecha,
    this.monto,
    this.pago,
  });
  final String tipo;
  final IconData icono;
  final Color color;
  final String titulo;
  final String detalle;
  final DateTime fecha;
  final double? monto;
  final Pago? pago;
}

/// Historial completo del cliente: pagos, solicitudes y reportes en orden de fecha.
class HistorialVista extends StatefulWidget {
  const HistorialVista({super.key});
  @override
  State<HistorialVista> createState() => _HistorialVistaState();
}

class _HistorialVistaState extends State<HistorialVista> {
  late Future<List<_Movimiento>> _datos;
  String _filtro = 'Todo';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _datos = _cargar();
  }

  Future<List<_Movimiento>> _cargar() async {
    final s = AppScope.leer(context);
    final pagos = await s.cuenta.pagos(s.uid);
    final solicitudes = await s.solicitudes.mias(s.uid).first;
    final reportes = await s.reportes.mios(s.uid);
    final lista = <_Movimiento>[
      for (final p in pagos)
        _Movimiento(
          tipo: 'Pagos',
          icono: Icons.payments_rounded,
          color: Iconos.colorPago(p.estado),
          titulo: '${p.folio} · ${p.descripcionMetodo}',
          detalle: p.estado.etiqueta,
          fecha: p.creadoEn,
          monto: p.monto,
          pago: p,
        ),
      for (final x in solicitudes)
        _Movimiento(
          tipo: 'Solicitudes',
          icono: Iconos.solicitud(x.tipo),
          color: Iconos.colorSolicitud(x.estado),
          titulo: '${x.folio} · ${x.tipo.etiqueta}',
          detalle: x.estado.etiqueta,
          fecha: x.creadoEn,
        ),
      for (final r in reportes)
        _Movimiento(
          tipo: 'Reportes',
          icono: Icons.report_rounded,
          color: Iconos.colorReporte(r.estado),
          titulo: '${r.folio} · Reporte',
          detalle: r.estado.etiqueta,
          fecha: r.creadoEn,
        ),
    ]..sort((a, b) => b.fecha.compareTo(a.fecha));
    return lista;
  }

  void _refrescar() => setState(() => _datos = _cargar());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mi historial')),
      body: FutureBuilder<List<_Movimiento>>(
        future: _datos,
        builder: (context, snap) {
          if (snap.hasError) return ErrorConReintento(mensaje: mensajeError(snap.error!), onReintentar: _refrescar);
          if (!snap.hasData) return const Cargando();
          final todos = snap.data!;
          final lista = _filtro == 'Todo' ? todos : todos.where((m) => m.tipo == _filtro).toList();
          final pagado = todos
              .where((m) => m.pago != null && m.pago!.estado == EstadoPago.confirmado)
              .fold<double>(0, (s, m) => s + (m.monto ?? 0));
          return RefreshIndicator(
            onRefresh: () async => _refrescar(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: AppTema.gradiente,
                    borderRadius: BorderRadius.circular(AppTema.radio),
                    boxShadow: AppTema.sombraBoton,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.history_rounded, color: Colors.white, size: 36),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Total pagado', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
                            Text(Formato.moneda(pagado),
                                style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
                            Text('${todos.length} movimientos', style: const TextStyle(color: Colors.white70)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final f in const ['Todo', 'Pagos', 'Solicitudes', 'Reportes'])
                      ChoiceChip(
                        label: Text(f),
                        selected: _filtro == f,
                        onSelected: (_) => setState(() => _filtro = f),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (lista.isEmpty)
                  const Tarjeta(child: Text('Todavía no hay movimientos.', style: TextStyle(color: AppTema.textoSuave)))
                else
                  for (final m in lista)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Tarjeta(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        onTap: m.pago == null
                            ? null
                            : () => Navigator.of(context).push(ruta(ComprobanteVista.pago(m.pago!))),
                        child: Row(
                          children: [
                            IconoTinte(m.icono, color: m.color, tamano: 42),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(m.titulo, style: const TextStyle(fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 2),
                                  Text('${Formato.fechaHora(m.fecha)} · ${m.detalle}',
                                      style: const TextStyle(color: AppTema.textoSuave, fontSize: 12.5)),
                                ],
                              ),
                            ),
                            if (m.monto != null)
                              Text(Formato.moneda(m.monto!), style: const TextStyle(fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}
