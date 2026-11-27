import '_json.dart';

enum TipoZona { urbana, colonia, comunidad, rancheria }

extension TipoZonaX on TipoZona {
  String get etiqueta => switch (this) {
        TipoZona.urbana => 'Zona urbana',
        TipoZona.colonia => 'Colonia',
        TipoZona.comunidad => 'Comunidad',
        TipoZona.rancheria => 'Ranchería',
      };

  String get plural => switch (this) {
        TipoZona.urbana => 'Zona urbana',
        TipoZona.colonia => 'Colonias',
        TipoZona.comunidad => 'Comunidades',
        TipoZona.rancheria => 'Rancherías',
      };
}

class Zona {
  const Zona({
    required this.id,
    required this.municipio,
    required this.tipo,
    required this.nombre,
    required this.lat,
    required this.lng,
    this.activa = true,
  });

  final String id;
  final String municipio;
  final TipoZona tipo;
  final String nombre;
  final double lat;
  final double lng;
  final bool activa;

  String get etiqueta => '$nombre · $municipio';

  static const municipios = ['Dolores Hidalgo', 'San Miguel de Allende'];

  factory Zona.desdeMapa(Map<String, dynamic> m) => Zona(
        id: m['id'] as String,
        municipio: m['municipio'] as String,
        tipo: TipoZona.values.byName(m['tipo'] as String),
        nombre: m['nombre'] as String,
        lat: aDouble(m['lat']),
        lng: aDouble(m['lng']),
        activa: m['activa'] as bool? ?? true,
      );
}
