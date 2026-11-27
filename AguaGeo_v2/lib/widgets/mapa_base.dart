import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../core/tema.dart';

/// Centro aproximado entre Dolores Hidalgo y San Miguel de Allende.
const centroRegion = LatLng(21.035, -100.84);

/// Mapa de OpenStreetMap con estilo de la app.
class MapaBase extends StatelessWidget {
  const MapaBase({
    super.key,
    required this.capas,
    this.controlador,
    this.centro = centroRegion,
    this.zoom = 11,
    this.onTap,
    this.interactivo = true,
  });

  final List<Widget> capas;
  final MapController? controlador;
  final LatLng centro;
  final double zoom;
  final void Function(LatLng punto)? onTap;
  final bool interactivo;

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: controlador,
      options: MapOptions(
        initialCenter: centro,
        initialZoom: zoom,
        minZoom: 5,
        maxZoom: 19,
        interactionOptions: InteractionOptions(
          flags: interactivo ? InteractiveFlag.all & ~InteractiveFlag.rotate : InteractiveFlag.none,
        ),
        onTap: onTap == null ? null : (_, p) => onTap!(p),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'mx.aquageo.app',
          maxZoom: 19,
        ),
        ...capas,
        const RichAttributionWidget(
          alignment: AttributionAlignment.bottomLeft,
          attributions: [TextSourceAttribution('© OpenStreetMap')],
        ),
      ],
    );
  }
}

/// Marcador tipo "pin" con ícono.
class PinMapa extends StatelessWidget {
  const PinMapa({super.key, required this.icono, this.color = AppTema.primario, this.seleccionado = false});

  final IconData icono;
  final Color color;
  final bool seleccionado;

  @override
  Widget build(BuildContext context) {
    final d = seleccionado ? 46.0 : 38.0;
    return AnimatedScale(
      duration: const Duration(milliseconds: 200),
      scale: seleccionado ? 1.1 : 1,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: d,
            height: d,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [BoxShadow(color: color.withValues(alpha: 0.45), blurRadius: 12, offset: const Offset(0, 4))],
            ),
            child: Icon(icono, color: Colors.white, size: d * 0.48),
          ),
          Container(width: 3, height: 8, color: color),
        ],
      ),
    );
  }
}

/// Punto azul pulsante para "mi ubicación".
class PuntoUbicacion extends StatefulWidget {
  const PuntoUbicacion({super.key});
  @override
  State<PuntoUbicacion> createState() => _PuntoUbicacionState();
}

class _PuntoUbicacionState extends State<PuntoUbicacion> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 20 + 40 * _c.value,
            height: 20 + 40 * _c.value,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTema.info.withValues(alpha: 0.35 * (1 - _c.value)),
            ),
          ),
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: AppTema.info,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [BoxShadow(color: Color(0x553B82F6), blurRadius: 8)],
            ),
          ),
        ],
      ),
    );
  }
}
