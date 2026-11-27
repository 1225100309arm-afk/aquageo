import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../core/errores.dart';
import '../../core/formato.dart';
import '../../core/tema.dart';
import '../../core/transiciones.dart';
import '../../core/validadores.dart';
import '../../datos/modelos/reporte.dart';
import '../../datos/modelos/zona.dart';
import '../../estado/app_scope.dart';
import '../../servicios/camara_servicio.dart';
import '../../servicios/ubicacion_servicio.dart';
import '../../widgets/comunes.dart';
import '../../widgets/foto_remota.dart';
import '../../widgets/iconos.dart';
import '../../widgets/mapa_base.dart';

class ReportesVista extends StatefulWidget {
  const ReportesVista({super.key});
  @override
  State<ReportesVista> createState() => _ReportesVistaState();
}

class _ReportesVistaState extends State<ReportesVista> {
  late Future<List<Reporte>> _lista;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _cargar();
  }

  void _cargar() {
    final s = AppScope.leer(context);
    _lista = s.reportes.mios(s.uid);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reportes de fugas')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTema.peligro,
        foregroundColor: Colors.white,
        onPressed: () async {
          final r = await Navigator.of(context).push<Reporte>(ruta(const NuevoReporteVista()));
          if (r != null) setState(_cargar);
        },
        icon: const Icon(Icons.add_a_photo_rounded),
        label: const Text('Reportar fuga'),
      ),
      body: FutureBuilder<List<Reporte>>(
        future: _lista,
        builder: (context, snap) {
          if (snap.hasError) {
            return ErrorConReintento(mensaje: mensajeError(snap.error!), onReintentar: () => setState(_cargar));
          }
          if (!snap.hasData) return const Cargando();
          final l = snap.data!;
          if (l.isEmpty) {
            return const Vacio(
              icono: Icons.water_drop_outlined,
              titulo: 'Sin reportes',
              texto: '¿Viste una fuga? Repórtala con foto y tu ubicación exacta.',
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              setState(_cargar);
              await _lista;
            },
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 96),
              itemCount: l.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) => TarjetaReporte(reporte: l[i]),
            ),
          );
        },
      ),
    );
  }
}

/// Tarjeta con mini-mapa, fotos y estado. Se reutiliza en el panel de administrador.
class TarjetaReporte extends StatelessWidget {
  const TarjetaReporte({super.key, required this.reporte, this.acciones});
  final Reporte reporte;
  final Widget? acciones;

  @override
  Widget build(BuildContext context) {
    final r = reporte;
    final color = Iconos.colorReporte(r.estado);
    return Tarjeta(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(AppTema.radio)),
            child: SizedBox(
              height: 130,
              child: MapaBase(
                interactivo: false,
                centro: LatLng(r.lat, r.lng),
                zoom: 16,
                capas: [
                  MarkerLayer(markers: [
                    Marker(
                      point: LatLng(r.lat, r.lng),
                      width: 46,
                      height: 56,
                      alignment: Alignment.topCenter,
                      child: PinMapa(icono: Icons.water_drop_rounded, color: color),
                    ),
                  ]),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(r.folio, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                    ),
                    ChipEstado(r.estado.etiqueta, color: color),
                  ],
                ),
                if (r.familia != null)
                  Text('${r.familia} · AG-${r.contrato}', style: const TextStyle(color: AppTema.textoSuave, fontSize: 12.5)),
                const SizedBox(height: 6),
                Text(r.descripcion),
                const SizedBox(height: 6),
                Text('${Formato.fechaHora(r.creadoEn)} · ${Formato.coordenada(r.lat, r.lng)}',
                    style: const TextStyle(color: AppTema.textoSuave, fontSize: 12)),
                if (r.notaAdmin != null) ...[
                  const SizedBox(height: 6),
                  Text('Nota: ${r.notaAdmin}', style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
                if (r.fotos.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 72,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: r.fotos.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, i) => FotoRemota(r.fotos[i], tamano: 72),
                    ),
                  ),
                ],
                if (acciones != null) ...[const SizedBox(height: 12), acciones!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Reporte con GPS en tiempo real, cámara y vista previa antes de enviar.
class NuevoReporteVista extends StatefulWidget {
  const NuevoReporteVista({super.key});
  @override
  State<NuevoReporteVista> createState() => _NuevoReporteVistaState();
}

class _NuevoReporteVistaState extends State<NuevoReporteVista> {
  static const _maxFotos = 5;
  final _mapa = MapController();
  final _descripcion = TextEditingController();
  final List<Uint8List> _fotos = [];
  StreamSubscription<Position>? _gps;
  Position? _posicion;
  LatLng? _puntoManual;
  bool _seguir = true;
  String? _errorGps;
  bool _enviando = false;
  int _paso = 0; // 0 = capturar, 1 = vista previa

  LatLng? get _punto =>
      _puntoManual ?? (_posicion == null ? null : LatLng(_posicion!.latitude, _posicion!.longitude));

  @override
  void initState() {
    super.initState();
    _gps = UbicacionServicio.seguir().listen(
      (p) {
        setState(() {
          _posicion = p;
          _errorGps = null;
        });
        if (_paso == 0 && _seguir && _puntoManual == null) _mapa.move(LatLng(p.latitude, p.longitude), 17);
      },
      onError: (Object e) => setState(() => _errorGps = mensajeError(e)),
    );
  }

  @override
  void dispose() {
    _gps?.cancel();
    _descripcion.dispose();
    super.dispose();
  }

  Future<void> _tomarFoto() async {
    if (_fotos.length >= _maxFotos) return;
    try {
      final f = await CamaraServicio.tomarFoto();
      if (f != null) setState(() => _fotos.add(f));
    } catch (e) {
      if (mounted) avisar(context, 'No se pudo abrir la cámara. Revisa el permiso en Ajustes.', error: true);
    }
  }

  Future<void> _galeria() async {
    final fs = await CamaraServicio.elegirDeGaleria(limite: _maxFotos - _fotos.length);
    setState(() => _fotos.addAll(fs));
  }

  Zona? _zonaCercana(LatLng p) {
    final zonas = AppScope.leer(context).zonas;
    Zona? mejor;
    var d = double.infinity;
    for (final z in zonas) {
      final dz = UbicacionServicio.distanciaMetros(p.latitude, p.longitude, z.lat, z.lng);
      if (dz < d) {
        d = dz;
        mejor = z;
      }
    }
    return d < 15000 ? mejor : null;
  }

  void _revisar() {
    if (_punto == null) {
      avisar(context, 'Esperando tu ubicación…', error: true);
      return;
    }
    if (Validadores.requerido(_descripcion.text, min: 5) != null) {
      avisar(context, 'Describe la fuga (mínimo 5 letras).', error: true);
      return;
    }
    if (_fotos.isEmpty) {
      avisar(context, 'Agrega al menos una foto como evidencia.', error: true);
      return;
    }
    setState(() => _paso = 1);
  }

  Future<void> _enviar() async {
    setState(() => _enviando = true);
    final s = AppScope.leer(context);
    final nav = Navigator.of(context);
    final p = _punto!;
    try {
      final r = await s.reportes.crear(
        usuarioId: s.uid,
        descripcion: _descripcion.text,
        lat: p.latitude,
        lng: p.longitude,
        precisionM: _puntoManual == null ? _posicion?.accuracy : null,
        zonaId: _zonaCercana(p)?.id,
        fotos: _fotos,
      );
      nav.pop(r);
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final punto = _punto;
    return Scaffold(
      appBar: AppBar(title: Text(_paso == 0 ? 'Reportar fuga' : 'Revisa tu reporte')),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: _paso == 0 ? _captura(punto) : _vistaPrevia(punto!),
      ),
    );
  }

  Widget _captura(LatLng? punto) {
    return ListView(
      key: const ValueKey('captura'),
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppTema.radio),
          child: SizedBox(
            height: 290,
            child: Stack(
              children: [
                MapaBase(
                  controlador: _mapa,
                  zoom: 16,
                  onTap: (p) => setState(() {
                    _puntoManual = p;
                    _seguir = false;
                  }),
                  capas: [
                    if (_posicion != null) ...[
                      CircleLayer(circles: [
                        CircleMarker(
                          point: LatLng(_posicion!.latitude, _posicion!.longitude),
                          radius: _posicion!.accuracy,
                          useRadiusInMeter: true,
                          color: AppTema.info.withValues(alpha: 0.12),
                          borderColor: AppTema.info.withValues(alpha: 0.4),
                          borderStrokeWidth: 1,
                        ),
                      ]),
                      MarkerLayer(markers: [
                        Marker(
                          point: LatLng(_posicion!.latitude, _posicion!.longitude),
                          width: 60,
                          height: 60,
                          child: const PuntoUbicacion(),
                        ),
                      ]),
                    ],
                    if (_puntoManual != null)
                      MarkerLayer(markers: [
                        Marker(
                          point: _puntoManual!,
                          width: 46,
                          height: 56,
                          alignment: Alignment.topCenter,
                          child: const PinMapa(icono: Icons.water_drop_rounded, color: AppTema.peligro, seleccionado: true),
                        ),
                      ]),
                  ],
                ),
                Positioned(
                  right: 10,
                  top: 10,
                  child: FloatingActionButton.small(
                    heroTag: 'centrar',
                    backgroundColor: Colors.white,
                    onPressed: () {
                      setState(() {
                        _puntoManual = null;
                        _seguir = true;
                      });
                      if (_posicion != null) _mapa.move(LatLng(_posicion!.latitude, _posicion!.longitude), 17);
                    },
                    child: const Icon(Icons.my_location_rounded, color: AppTema.primario),
                  ),
                ),
                if (_posicion == null && _errorGps == null)
                  const Center(
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(14),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                          SizedBox(width: 10),
                          Text('Buscando tu ubicación…'),
                        ]),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (_errorGps != null)
          Tarjeta(
            color: const Color(0xFFFEF2F2),
            child: Row(children: [
              const Icon(Icons.location_off_rounded, color: AppTema.peligro),
              const SizedBox(width: 10),
              Expanded(child: Text(_errorGps!)),
              TextButton(onPressed: UbicacionServicio.abrirAjustes, child: const Text('Ajustes')),
            ]),
          )
        else
          Row(
            children: [
              Icon(_puntoManual == null ? Icons.gps_fixed_rounded : Icons.push_pin_rounded,
                  size: 18, color: _puntoManual == null ? AppTema.exito : AppTema.peligro),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  punto == null
                      ? 'Ubicación en tiempo real'
                      : _puntoManual == null
                          ? 'En vivo: ${Formato.coordenada(punto.latitude, punto.longitude)} (±${_posicion!.accuracy.toStringAsFixed(0)} m)'
                          : 'Marcado a mano: ${Formato.coordenada(punto.latitude, punto.longitude)}',
                  style: const TextStyle(color: AppTema.textoSuave, fontSize: 12.5),
                ),
              ),
            ],
          ),
        const SizedBox(height: 4),
        const Text('Toca el mapa si la fuga está en otro punto.', style: TextStyle(color: AppTema.textoTenue, fontSize: 12)),
        const SizedBox(height: 16),
        TextField(
          controller: _descripcion,
          maxLines: 3,
          maxLength: 500,
          decoration: const InputDecoration(labelText: '¿Qué está pasando?', hintText: 'Ej. Fuga fuerte en la banqueta frente al número 25'),
        ),
        const SizedBox(height: 8),
        TituloSeccion('Evidencias (${_fotos.length}/$_maxFotos)'),
        SizedBox(
          height: 100,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              if (_fotos.length < _maxFotos) ...[
                _BotonFoto(icono: Icons.photo_camera_rounded, texto: 'Cámara', onTap: _tomarFoto),
                const SizedBox(width: 10),
                _BotonFoto(icono: Icons.photo_library_rounded, texto: 'Galería', onTap: _galeria),
                const SizedBox(width: 10),
              ],
              for (var i = 0; i < _fotos.length; i++) ...[
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppTema.radioChico),
                      child: Image.memory(_fotos[i], width: 100, height: 100, fit: BoxFit.cover),
                    ),
                    Positioned(
                      right: 4,
                      top: 4,
                      child: InkWell(
                        onTap: () => setState(() => _fotos.removeAt(i)),
                        child: const CircleAvatar(radius: 13, backgroundColor: Colors.black54,
                            child: Icon(Icons.close_rounded, size: 16, color: Colors.white)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 10),
              ],
            ],
          ),
        ),
        const SizedBox(height: 22),
        BotonPrincipal(texto: 'Revisar antes de enviar', icono: Icons.visibility_rounded, onPressed: _revisar),
      ],
    );
  }

  Widget _vistaPrevia(LatLng punto) {
    return ListView(
      key: const ValueKey('previa'),
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
      children: [
        Tarjeta(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppTema.radioChico),
                child: SizedBox(
                  height: 160,
                  child: MapaBase(
                    interactivo: false,
                    centro: punto,
                    zoom: 17,
                    capas: [
                      MarkerLayer(markers: [
                        Marker(
                          point: punto,
                          width: 46,
                          height: 56,
                          alignment: Alignment.topCenter,
                          child: const PinMapa(icono: Icons.water_drop_rounded, color: AppTema.peligro),
                        ),
                      ]),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilaDato('Ubicación', Formato.coordenada(punto.latitude, punto.longitude)),
              FilaDato('Zona', _zonaCercana(punto)?.etiqueta ?? 'Fuera de zonas registradas'),
              FilaDato('Fotos', '${_fotos.length}'),
              const SizedBox(height: 6),
              Text(_descripcion.text.trim()),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                children: [
                  for (final f in _fotos)
                    ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(f, fit: BoxFit.cover)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        BotonPrincipal(texto: 'Enviar reporte', icono: Icons.send_rounded, cargando: _enviando, onPressed: _enviar),
        const SizedBox(height: 10),
        OutlinedButton(onPressed: _enviando ? null : () => setState(() => _paso = 0), child: const Text('Editar')),
      ],
    );
  }
}

class _BotonFoto extends StatelessWidget {
  const _BotonFoto({required this.icono, required this.texto, required this.onTap});
  final IconData icono;
  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppTema.radioChico),
      onTap: onTap,
      child: Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          color: AppTema.tinte(AppTema.primario),
          borderRadius: BorderRadius.circular(AppTema.radioChico),
          border: Border.all(color: AppTema.primario.withValues(alpha: 0.3)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icono, color: AppTema.primario, size: 30),
            const SizedBox(height: 6),
            Text(texto, style: const TextStyle(color: AppTema.primario, fontWeight: FontWeight.w700, fontSize: 12.5)),
          ],
        ),
      ),
    );
  }
}
