enum Rol { cliente, admin }

class Perfil {
  const Perfil({
    required this.id,
    required this.contrato,
    required this.familia,
    required this.rol,
    this.telefono,
    this.zonaId,
    this.tienePin = false,
  });

  final String id;
  final String contrato;
  final String familia;
  final Rol rol;
  final String? telefono;
  final String? zonaId;
  final bool tienePin;

  bool get esAdmin => rol == Rol.admin;

  String get contratoVisible => 'AG-$contrato';

  String get apellido {
    final f = familia.trim();
    return f.toLowerCase().startsWith('familia ') ? f.substring(8).trim() : f;
  }

  String get saludo => 'Familia $apellido';

  String get inicial => apellido.isEmpty ? 'A' : apellido[0].toUpperCase();

  factory Perfil.desdeMapa(Map<String, dynamic> m) => Perfil(
        id: m['id'] as String,
        contrato: m['contrato'] as String,
        familia: m['familia'] as String,
        rol: m['rol'] == 'admin' ? Rol.admin : Rol.cliente,
        telefono: m['telefono'] as String?,
        zonaId: m['zona_id'] as String?,
        tienePin: m['pin_hash'] != null,
      );
}
