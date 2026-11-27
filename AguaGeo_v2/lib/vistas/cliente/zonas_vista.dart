import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../core/errores.dart';
import '../../core/tema.dart';
import '../../core/transiciones.dart';
import '../../datos/modelos/zona.dart';
import '../../estado/app_scope.dart';
import '../../servicios/ubicacion_servicio.dart';
import '../../widgets/comunes.dart';
import '../../widgets/iconos.dart';
import '../../widgets/mapa_base.dart';

/// Mapa de zonas con filtros por municipio, tipo y cercanía.
/// [alSeleccionar] se usa en el panel de administrador para editar zonas.
class ZonasVista extends StatefulWidget {
  const ZonasVista({super.key, this.zonas, this.acciones, this.alTocarMapa});

  final List<Zona>? zonas;
  final Widget Function(Zona zona)? acciones;
  final void Function(LatLng punto)? alTocarMapa;

  @override
  State<ZonasVista> createState() => _ZonasVistaState();
}

class _ZonasVistaState extends State<ZonasVista> {
  final _mapa = MapController();
  String? _municipio;
  final Set<TipoZona> _tipos = {...TipoZona.values};
  bool _cerca = false;
  Position? _yo;
  Zona? _sel;
  StreamSubscription<Position>? _gps;

  @override
  void dispose() {
    _gps?.cancel();
    super.dispose();
  }

  Future<void> _activarCerca(bool v) async {
    if (!v) {
      _gps?.cancel();
      setState(() => _cerca = false);
      return;
    }
    try {
      final p = await UbicacionServicio.actual();
      setState(() {
        _yo = p;
        _cerca = true;
      });
      _mapa.move(LatLng(p.latitude, p.longitude), 13);
      _gps = UbicacionServicio.seguir().listen((p) => setState(() => _yo = p));
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    }
  }

  double? _distancia(Zona z) =>
      _yo == null ? null : UbicacionServicio.distanciaMetros(_yo!.latitude, _yo!.longitude, z.lat, z.lng);

  @override
  Widget build(BuildContext context) {
    final todas = widget.zonas ?? AppScope.of(context).zonas;
    var lista = todas
        .where((z) => (_municipio == null || z.municipio == _municipio) && _tipos.contains(z.tipo))
        .toList();
    if (_cerca && _yo != null) {
      lista = lista.where((z) => (_distancia(z) ?? 0) <= 10000).toList()
        ..sort((a, b) => _distancia(a)!.compareTo(_distancia(b)!));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Zonas de servicio')),
      body: Column(
        children: [
          SizedBox(
            height: 300,
            child: MapaBase(
              controlador: _mapa,
              zoom: 10.3,
              onTap: widget.alTocarMapa,
              capas: [
                MarkerLayer(markers: [
                  for (final z in lista)
                    Marker(
                      point: LatLng(z.lat, z.lng),
                      width: 50,
                      height: 60,
                      alignment: Alignment.topCenter,
                      child: GestureDetector(
                        onTap: () => setState(() => _sel = z),
                        child: PinMapa(icono: Iconos.zona(z.tipo), color: Iconos.colorZona(z.tipo), seleccionado: _sel?.id == z.id),
                      ),
                    ),
                  if (_yo != null)
                    Marker(point: LatLng(_yo!.latitude, _yo!.longitude), width: 60, height: 60, child: const PuntoUbicacion()),
                ]),
              ],
            ),
          ),
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
              children: [
                FilterChip(
                  avatar: const Icon(Icons.near_me_rounded, size: 18),
                  label: const Text('Cerca de mí'),
                  selected: _cerca,
                  onSelected: _activarCerca,
                ),
                const SizedBox(width: 8),
                for (final m in Zona.municipios) ...[
                  ChoiceChip(
                    label: Text(m),
                    selected: _municipio == m,
                    onSelected: (v) {
                      setState(() => _municipio = v ? m : null);
                      final z = todas.where((z) => z.municipio == m && z.tipo == TipoZona.urbana).firstOrNull;
                      if (v && z != null) _mapa.move(LatLng(z.lat, z.lng), 11.5);
                    },
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              children: [
                for (final t in TipoZona.values) ...[
                  FilterChip(
                    avatar: Icon(Iconos.zona(t), size: 18, color: Iconos.colorZona(t)),
                    label: Text(t.plural),
                    selected: _tipos.contains(t),
                    onSelected: (v) => setState(() => v ? _tipos.add(t) : _tipos.remove(t)),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Expanded(
            child: lista.isEmpty
                ? const Vacio(icono: Icons.travel_explore_rounded, titulo: 'Sin zonas con esos filtros')
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
                    itemCount: lista.length,
                    itemBuilder: (_, i) {
                      final z = lista[i];
                      final d = _distancia(z);
                      return Card(
                        elevation: 0,
                        color: _sel?.id == z.id ? AppTema.tinte(AppTema.primario) : AppTema.superficie,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTema.radioChico)),
                        child: ListTile(
                          onTap: () {
                            setState(() => _sel = z);
                            _mapa.move(LatLng(z.lat, z.lng), 14);
                          },
                          leading: IconoTinte(Iconos.zona(z.tipo), color: Iconos.colorZona(z.tipo), tamano: 40),
                          title: Text(z.nombre, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                              '${z.tipo.etiqueta} · ${z.municipio}${d == null ? '' : ' · ${(d / 1000).toStringAsFixed(1)} km'}${z.activa ? '' : ' · inactiva'}'),
                          trailing: widget.acciones?.call(z),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// Abre el mapa de zonas.
void abrirZonas(BuildContext context) => Navigator.of(context).push(ruta(const ZonasVista()));
