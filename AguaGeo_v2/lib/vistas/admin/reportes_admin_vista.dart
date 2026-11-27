import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/errores.dart';
import '../../core/tema.dart';
import '../../core/transiciones.dart';
import '../../datos/modelos/reporte.dart';
import '../../estado/app_scope.dart';
import '../../widgets/comunes.dart';
import '../../widgets/iconos.dart';
import '../../widgets/mapa_base.dart';
import '../cliente/reportes_vista.dart';

/// Todas las fugas en un mapa + lista para cambiar su estado.
class ReportesAdminVista extends StatefulWidget {
  const ReportesAdminVista({super.key});
  @override
  State<ReportesAdminVista> createState() => _ReportesAdminVistaState();
}

class _ReportesAdminVistaState extends State<ReportesAdminVista> {
  final _mapa = MapController();
  late Future<List<Reporte>> _lista;
  bool _soloAbiertos = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _cargar();
  }

  void _cargar() => _lista = AppScope.leer(context).reportes.todos();

  Future<void> _cambiar(Reporte r, EstadoReporte e) async {
    final nota = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Marcar como "${e.etiqueta}"'),
        content: TextField(controller: nota, decoration: const InputDecoration(labelText: 'Nota para el usuario (opcional)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(100, 44)), onPressed: () => Navigator.pop(ctx, true), child: const Text('Guardar')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await AppScope.leer(context).reportes.cambiarEstado(r.id, e, nota: nota.text);
      setState(_cargar);
      if (mounted) avisar(context, 'Reporte actualizado y usuario notificado.');
    } catch (err) {
      if (mounted) avisar(context, mensajeError(err), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fugas reportadas'),
        actions: [
          FilterChip(
            label: const Text('Solo abiertas'),
            selected: _soloAbiertos,
            onSelected: (v) => setState(() => _soloAbiertos = v),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: FutureBuilder<List<Reporte>>(
        future: _lista,
        builder: (context, snap) {
          if (snap.hasError) return ErrorConReintento(mensaje: mensajeError(snap.error!), onReintentar: () => setState(_cargar));
          if (!snap.hasData) return const Cargando();
          final l = snap.data!.where((r) => !_soloAbiertos || r.estado != EstadoReporte.atendido).toList();
          return Column(
            children: [
              SizedBox(
                height: 260,
                child: MapaBase(
                  controlador: _mapa,
                  zoom: 10.5,
                  capas: [
                    MarkerLayer(markers: [
                      for (final r in l)
                        Marker(
                          point: LatLng(r.lat, r.lng),
                          width: 46,
                          height: 56,
                          alignment: Alignment.topCenter,
                          child: PinMapa(icono: Icons.water_drop_rounded, color: Iconos.colorReporte(r.estado)),
                        ),
                    ]),
                  ],
                ),
              ),
              Expanded(
                child: l.isEmpty
                    ? const Vacio(icono: Icons.check_circle_outline_rounded, titulo: 'Sin fugas abiertas')
                    : RefreshIndicator(
                        onRefresh: () async {
                          setState(_cargar);
                          await _lista;
                        },
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                          itemCount: l.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (_, i) {
                            final r = l[i];
                            return GestureDetector(
                              onLongPress: () => _mapa.move(LatLng(r.lat, r.lng), 16),
                              child: TarjetaReporte(
                                reporte: r,
                                acciones: Row(
                                  children: [
                                    TextButton.icon(
                                      onPressed: () => _mapa.move(LatLng(r.lat, r.lng), 16),
                                      icon: const Icon(Icons.center_focus_strong_rounded, size: 18),
                                      label: const Text('Ver'),
                                    ),
                                    const Spacer(),
                                    if (r.estado == EstadoReporte.recibido)
                                      FilledButton.tonal(
                                        style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                                        onPressed: () => _cambiar(r, EstadoReporte.enAtencion),
                                        child: const Text('En atención'),
                                      ),
                                    if (r.estado != EstadoReporte.atendido) ...[
                                      const SizedBox(width: 8),
                                      FilledButton(
                                        style: FilledButton.styleFrom(minimumSize: const Size(0, 40), backgroundColor: AppTema.exito),
                                        onPressed: () => _cambiar(r, EstadoReporte.atendido),
                                        child: const Text('Atendido'),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
