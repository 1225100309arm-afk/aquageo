import 'package:flutter/material.dart';

import '../../core/errores.dart';
import '../../core/formato.dart';
import '../../core/tema.dart';
import '../../core/transiciones.dart';
import '../../core/validadores.dart';
import '../../datos/modelos/solicitud.dart';
import '../../estado/app_scope.dart';
import '../../servicios/ubicacion_servicio.dart';
import '../../widgets/comunes.dart';
import '../../widgets/iconos.dart';

class SolicitudesVista extends StatelessWidget {
  const SolicitudesVista({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Solicitudes')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(ruta(const NuevaSolicitudVista())),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nueva solicitud'),
      ),
      body: StreamBuilder<List<Solicitud>>(
        stream: s.solicitudes.mias(s.uid),
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text(mensajeError(snap.error!)));
          if (!snap.hasData) return const Cargando();
          final l = [...snap.data!]..sort((a, b) => b.creadoEn.compareTo(a.creadoEn));
          if (l.isEmpty) {
            return const Vacio(
              icono: Icons.assignment_outlined,
              titulo: 'Sin solicitudes',
              texto: 'Pide una pipa, una nueva toma o la reconexión de tu servicio.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 96),
            itemCount: l.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) => _TarjetaSolicitud(l[i]),
          );
        },
      ),
    );
  }
}

class _TarjetaSolicitud extends StatelessWidget {
  const _TarjetaSolicitud(this.sol);
  final Solicitud sol;

  @override
  Widget build(BuildContext context) {
    final color = Iconos.colorSolicitud(sol.estado);
    return Tarjeta(
      onTap: () => mostrarHoja<void>(context, _DetalleSolicitud(sol)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconoTinte(Iconos.solicitud(sol.tipo), color: color),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(sol.tipo.etiqueta, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                    Text('${sol.folio} · ${Formato.relativo(sol.creadoEn)}',
                        style: const TextStyle(color: AppTema.textoSuave, fontSize: 12.5)),
                  ],
                ),
              ),
              ChipEstado(sol.estado.etiqueta, color: color),
            ],
          ),
          const SizedBox(height: 12),
          _LineaTiempo(estado: sol.estado),
          if (sol.estado == EstadoSolicitud.infoRequerida) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppTema.tinte(AppTema.violeta), borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, color: AppTema.violeta),
                  const SizedBox(width: 10),
                  Expanded(child: Text(sol.comentarioAdmin ?? 'Se requiere información adicional.')),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Recibida → Revisión → Resolución.
class _LineaTiempo extends StatelessWidget {
  const _LineaTiempo({required this.estado});
  final EstadoSolicitud estado;

  @override
  Widget build(BuildContext context) {
    final paso = switch (estado) {
      EstadoSolicitud.pendienteRevision || EstadoSolicitud.infoRequerida => 1,
      EstadoSolicitud.aprobada || EstadoSolicitud.rechazada => 2,
      EstadoSolicitud.enProceso => 3,
      EstadoSolicitud.completada => 4,
    };
    final rechazada = estado == EstadoSolicitud.rechazada;
    const etiquetas = ['Enviada', 'Revisión', 'Resolución', 'Servicio'];
    return Row(
      children: [
        for (var i = 0; i < 4; i++) ...[
          Expanded(
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  height: 6,
                  decoration: BoxDecoration(
                    color: i < paso ? (rechazada && i >= 1 ? AppTema.peligro : AppTema.primario) : AppTema.borde,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 4),
                Text(etiquetas[i], style: const TextStyle(fontSize: 10.5, color: AppTema.textoSuave)),
              ],
            ),
          ),
          if (i < 3) const SizedBox(width: 6),
        ],
      ],
    );
  }
}

class _DetalleSolicitud extends StatefulWidget {
  const _DetalleSolicitud(this.sol);
  final Solicitud sol;
  @override
  State<_DetalleSolicitud> createState() => _DetalleSolicitudState();
}

class _DetalleSolicitudState extends State<_DetalleSolicitud> {
  final _respuesta = TextEditingController();
  bool _cargando = false;

  @override
  void dispose() {
    _respuesta.dispose();
    super.dispose();
  }

  Future<void> _responder() async {
    if (_respuesta.text.trim().length < 3) return;
    setState(() => _cargando = true);
    final nav = Navigator.of(context);
    try {
      await AppScope.leer(context).solicitudes.responder(widget.sol.id, _respuesta.text);
      nav.pop();
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.sol;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(s.tipo.etiqueta, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Align(alignment: Alignment.centerLeft, child: ChipEstado(s.estado.etiqueta, color: Iconos.colorSolicitud(s.estado))),
        const SizedBox(height: 12),
        FilaDato('Folio', s.folio),
        FilaDato('Enviada', Formato.fechaHora(s.creadoEn)),
        FilaDato('Última actualización', Formato.fechaHora(s.actualizadoEn)),
        FilaDato('Dirección', s.direccion),
        if (s.notas.isNotEmpty) FilaDato('Notas', s.notas),
        if (s.comentarioAdmin != null) FilaDato('Comentario del administrador', s.comentarioAdmin!),
        if (s.respuestaUsuario != null) FilaDato('Tu respuesta', s.respuestaUsuario!),
        if (s.estado == EstadoSolicitud.infoRequerida) ...[
          const SizedBox(height: 14),
          TextField(
            controller: _respuesta,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Escribe la información solicitada'),
          ),
          const SizedBox(height: 14),
          BotonPrincipal(texto: 'Enviar respuesta', icono: Icons.reply_rounded, cargando: _cargando, onPressed: _responder),
        ],
      ],
    );
  }
}

class NuevaSolicitudVista extends StatefulWidget {
  const NuevaSolicitudVista({super.key});
  @override
  State<NuevaSolicitudVista> createState() => _NuevaSolicitudVistaState();
}

class _NuevaSolicitudVistaState extends State<NuevaSolicitudVista> {
  final _form = GlobalKey<FormState>();
  final _direccion = TextEditingController();
  final _notas = TextEditingController();
  TipoSolicitud _tipo = TipoSolicitud.pipa;
  double? _lat, _lng;
  bool _ubicando = false;
  bool _cargando = false;

  @override
  void dispose() {
    _direccion.dispose();
    _notas.dispose();
    super.dispose();
  }

  Future<void> _ubicar() async {
    setState(() => _ubicando = true);
    try {
      final p = await UbicacionServicio.actual();
      setState(() {
        _lat = p.latitude;
        _lng = p.longitude;
      });
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    } finally {
      if (mounted) setState(() => _ubicando = false);
    }
  }

  Future<void> _enviar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _cargando = true);
    final s = AppScope.leer(context);
    final nav = Navigator.of(context);
    try {
      final sol = await s.solicitudes.crear(
        usuarioId: s.uid,
        tipo: _tipo,
        direccion: _direccion.text,
        notas: _notas.text,
        lat: _lat,
        lng: _lng,
      );
      nav.pop();
      if (mounted) avisar(context, 'Solicitud ${sol.folio} enviada: pendiente de revisión.');
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nueva solicitud')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            const Text('¿Qué necesitas?', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 12),
            for (final t in TipoSolicitud.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppTema.radio),
                    border: Border.all(color: _tipo == t ? AppTema.primario : Colors.transparent, width: 2),
                  ),
                  child: Tarjeta(
                    onTap: () => setState(() => _tipo = t),
                    child: Row(
                      children: [
                        IconoTinte(Iconos.solicitud(t), color: _tipo == t ? AppTema.primario : AppTema.textoSuave),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(t.etiqueta, style: const TextStyle(fontWeight: FontWeight.w800)),
                              Text(t.descripcion, style: const TextStyle(color: AppTema.textoSuave, fontSize: 13)),
                            ],
                          ),
                        ),
                        Icon(_tipo == t ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                            color: _tipo == t ? AppTema.primario : AppTema.textoTenue),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _direccion,
              decoration: const InputDecoration(labelText: 'Dirección completa', prefixIcon: Icon(Icons.home_outlined)),
              validator: (v) => Validadores.requerido(v, min: 5, campo: 'La dirección'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _ubicando ? null : _ubicar,
              icon: _ubicando
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : Icon(_lat == null ? Icons.my_location_rounded : Icons.check_circle_rounded,
                      color: _lat == null ? null : AppTema.exito),
              label: Text(_lat == null ? 'Adjuntar mi ubicación (opcional)' : Formato.coordenada(_lat!, _lng!)),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notas,
              maxLines: 3,
              maxLength: 500,
              decoration: const InputDecoration(labelText: 'Notas para el personal (opcional)'),
            ),
            const SizedBox(height: 8),
            const Text('Tu solicitud quedará “Pendiente de revisión” hasta que un administrador la apruebe. Te avisaremos de cada cambio.',
                style: TextStyle(color: AppTema.textoSuave, fontSize: 12.5)),
            const SizedBox(height: 20),
            BotonPrincipal(texto: 'Enviar solicitud', icono: Icons.send_rounded, cargando: _cargando, onPressed: _enviar),
          ],
        ),
      ),
    );
  }
}
