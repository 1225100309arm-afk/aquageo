import 'package:flutter/material.dart';

import '../../core/errores.dart';
import '../../core/formato.dart';
import '../../core/tema.dart';
import '../../core/transiciones.dart';
import '../../datos/modelos/solicitud.dart';
import '../../estado/app_scope.dart';
import '../../widgets/comunes.dart';
import '../../widgets/iconos.dart';

/// Bandeja de solicitudes: aprobar, rechazar o pedir información.
class SolicitudesAdminVista extends StatefulWidget {
  const SolicitudesAdminVista({super.key});
  @override
  State<SolicitudesAdminVista> createState() => _SolicitudesAdminVistaState();
}

class _SolicitudesAdminVistaState extends State<SolicitudesAdminVista> {
  EstadoSolicitud? _filtro = EstadoSolicitud.pendienteRevision;
  late Future<List<Solicitud>> _lista;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _cargar();
  }

  void _cargar() => _lista = AppScope.leer(context).solicitudes.todas(estado: _filtro);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Revisión de solicitudes')),
      body: Column(
        children: [
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              children: [
                for (final e in <EstadoSolicitud?>[null, ...EstadoSolicitud.values]) ...[
                  ChoiceChip(
                    label: Text(e?.etiqueta ?? 'Todas'),
                    selected: _filtro == e,
                    onSelected: (_) => setState(() {
                      _filtro = e;
                      _cargar();
                    }),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Solicitud>>(
              future: _lista,
              builder: (context, snap) {
                if (snap.hasError) {
                  return ErrorConReintento(mensaje: mensajeError(snap.error!), onReintentar: () => setState(_cargar));
                }
                if (!snap.hasData) return const Cargando();
                final l = snap.data!;
                if (l.isEmpty) return const Vacio(icono: Icons.inbox_rounded, titulo: 'Nada pendiente', texto: 'No hay solicitudes con ese estado.');
                return RefreshIndicator(
                  onRefresh: () async {
                    setState(_cargar);
                    await _lista;
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: l.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final s = l[i];
                      final color = Iconos.colorSolicitud(s.estado);
                      return Tarjeta(
                        onTap: () async {
                          final cambio = await Navigator.of(context).push<bool>(ruta(_RevisarSolicitud(s)));
                          if (cambio == true) setState(_cargar);
                        },
                        child: Row(
                          children: [
                            IconoTinte(Iconos.solicitud(s.tipo), color: color),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${s.tipo.etiqueta} · ${s.folio}', style: const TextStyle(fontWeight: FontWeight.w800)),
                                  Text('${s.familia ?? ''} · AG-${s.contrato ?? ''}',
                                      style: const TextStyle(color: AppTema.textoSuave, fontSize: 12.5)),
                                  Text(Formato.relativo(s.creadoEn), style: const TextStyle(color: AppTema.textoTenue, fontSize: 12)),
                                ],
                              ),
                            ),
                            ChipEstado(s.estado.etiqueta, color: color),
                          ],
                        ),
                      );
                    },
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

class _RevisarSolicitud extends StatefulWidget {
  const _RevisarSolicitud(this.sol);
  final Solicitud sol;
  @override
  State<_RevisarSolicitud> createState() => _RevisarSolicitudState();
}

class _RevisarSolicitudState extends State<_RevisarSolicitud> {
  final _comentario = TextEditingController();
  bool _cargando = false;

  @override
  void dispose() {
    _comentario.dispose();
    super.dispose();
  }

  Future<void> _aplicar(EstadoSolicitud estado) async {
    if ((estado == EstadoSolicitud.rechazada || estado == EstadoSolicitud.infoRequerida) &&
        _comentario.text.trim().isEmpty) {
      avisar(context, 'Escribe un comentario para el usuario.', error: true);
      return;
    }
    setState(() => _cargando = true);
    final nav = Navigator.of(context);
    try {
      await AppScope.leer(context).solicitudes.revisar(widget.sol.id, estado, _comentario.text);
      if (mounted) avisar(context, 'Solicitud ${estado.etiqueta.toLowerCase()}. El usuario fue notificado.');
      nav.pop(true);
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.sol;
    final abierta = s.estado.abierta;
    return Scaffold(
      appBar: AppBar(title: Text(s.folio)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
        children: [
          Tarjeta(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  IconoTinte(Iconos.solicitud(s.tipo), color: Iconos.colorSolicitud(s.estado)),
                  const SizedBox(width: 12),
                  Expanded(child: Text(s.tipo.etiqueta, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
                  ChipEstado(s.estado.etiqueta, color: Iconos.colorSolicitud(s.estado)),
                ]),
                const SizedBox(height: 10),
                FilaDato('Cliente', '${s.familia ?? ''} (AG-${s.contrato ?? ''})'),
                FilaDato('Enviada', Formato.fechaHora(s.creadoEn)),
                FilaDato('Dirección', s.direccion),
                if (s.lat != null) FilaDato('Ubicación', Formato.coordenada(s.lat!, s.lng!)),
                if (s.notas.isNotEmpty) FilaDato('Notas', s.notas),
                if (s.comentarioAdmin != null) FilaDato('Comentario previo', s.comentarioAdmin!),
                if (s.respuestaUsuario != null) FilaDato('Respuesta del usuario', s.respuestaUsuario!, fuerte: true),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _comentario,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Comentario para el usuario',
              helperText: 'Obligatorio al rechazar o pedir información',
            ),
          ),
          const SizedBox(height: 18),
          if (abierta) ...[
            BotonPrincipal(
              texto: 'Aprobar',
              icono: Icons.check_circle_rounded,
              gradiente: AppTema.gradienteExito,
              cargando: _cargando,
              onPressed: () => _aplicar(EstadoSolicitud.aprobada),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _cargando ? null : () => _aplicar(EstadoSolicitud.infoRequerida),
              icon: const Icon(Icons.help_outline_rounded, color: AppTema.violeta),
              label: const Text('Solicitar información adicional'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: AppTema.peligro),
              onPressed: _cargando ? null : () => _aplicar(EstadoSolicitud.rechazada),
              icon: const Icon(Icons.cancel_rounded),
              label: const Text('Rechazar'),
            ),
          ] else if (s.estado == EstadoSolicitud.aprobada)
            BotonPrincipal(
              texto: 'Marcar en proceso',
              icono: Icons.engineering_rounded,
              cargando: _cargando,
              onPressed: () => _aplicar(EstadoSolicitud.enProceso),
            )
          else if (s.estado == EstadoSolicitud.enProceso)
            BotonPrincipal(
              texto: 'Marcar completada',
              icono: Icons.task_alt_rounded,
              gradiente: AppTema.gradienteExito,
              cargando: _cargando,
              onPressed: () => _aplicar(EstadoSolicitud.completada),
            ),
        ],
      ),
    );
  }
}
