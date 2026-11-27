import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import '../../core/errores.dart';
import '../../core/formato.dart';
import '../../core/tema.dart';
import '../../core/transiciones.dart';
import '../../core/validadores.dart';
import '../../datos/modelos/finanzas.dart';
import '../../datos/modelos/notificacion.dart';
import '../../datos/modelos/zona.dart';
import '../../estado/app_scope.dart';
import '../../widgets/comunes.dart';
import '../../widgets/foto_remota.dart';
import '../../widgets/iconos.dart';
import '../cliente/zonas_vista.dart';

class MasAdminVista extends StatelessWidget {
  const MasAdminVista({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    Widget op(IconData i, Color c, String t, String sub, Widget destino) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Tarjeta(
            onTap: () => Navigator.of(context).push(ruta(destino)),
            child: Row(children: [
              IconoTinte(i, color: c),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t, style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text(sub, style: const TextStyle(color: AppTema.textoSuave, fontSize: 12.5)),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppTema.textoTenue),
            ]),
          ),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('Administración')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
        children: [
          op(Icons.fact_check_rounded, AppTema.alerta, 'Pagos por verificar',
              'Transferencias con comprobante esperando tu confirmación', const _PorVerificar()),
          op(Icons.account_balance_rounded, AppTema.primario, 'Cuenta para recibir pagos',
              'Banco, beneficiario y CLABE que ven los clientes', const _CuentaPagos()),
          op(Icons.map_rounded, AppTema.acento, 'Zonas', 'Mapa, alta y activación de zonas', const _ZonasAdmin()),
          op(Icons.payments_rounded, AppTema.exito, 'Pagos', 'Historial de cobros de todos los clientes', const _PagosAdmin()),
          op(Icons.campaign_rounded, AppTema.alerta, 'Avisos', 'Notificar cortes o mantenimiento', const _Avisos()),
          op(Icons.history_rounded, AppTema.violeta, 'Bitácora', 'Registro de actividad del sistema', const _Bitacora()),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: AppTema.peligro),
            onPressed: () async {
              if (await confirmar(context, titulo: 'Cerrar sesión', mensaje: '¿Salir del panel?', si: 'Salir')) await s.salir();
            },
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
  }
}

class _ZonasAdmin extends StatefulWidget {
  const _ZonasAdmin();
  @override
  State<_ZonasAdmin> createState() => _ZonasAdminState();
}

class _ZonasAdminState extends State<_ZonasAdmin> {
  List<Zona>? _zonas;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _cargar();
  }

  Future<void> _cargar() async {
    final z = await AppScope.leer(context).zonasRepo.todas(soloActivas: false);
    if (mounted) setState(() => _zonas = z);
  }

  Future<void> _nueva(LatLng p) async {
    final nombre = TextEditingController();
    var municipio = Zona.municipios.first;
    var tipo = TipoZona.colonia;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('Nueva zona aquí'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(Formato.coordenada(p.latitude, p.longitude), style: const TextStyle(color: AppTema.textoSuave)),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: municipio,
              items: [for (final m in Zona.municipios) DropdownMenuItem(value: m, child: Text(m))],
              onChanged: (v) => set(() => municipio = v!),
              decoration: const InputDecoration(labelText: 'Municipio'),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<TipoZona>(
              initialValue: tipo,
              items: [for (final t in TipoZona.values) DropdownMenuItem(value: t, child: Text(t.etiqueta))],
              onChanged: (v) => set(() => tipo = v!),
              decoration: const InputDecoration(labelText: 'Tipo'),
            ),
            const SizedBox(height: 10),
            TextField(controller: nombre, decoration: const InputDecoration(labelText: 'Nombre')),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(100, 44)), onPressed: () => Navigator.pop(ctx, true), child: const Text('Crear')),
          ],
        ),
      ),
    );
    if (ok != true || nombre.text.trim().length < 2 || !mounted) return;
    final s = AppScope.leer(context);
    try {
      await s.zonasRepo.crear(municipio: municipio, tipo: tipo, nombre: nombre.text, lat: p.latitude, lng: p.longitude);
      await s.recargarZonas();
      await _cargar();
      if (mounted) avisar(context, 'Zona creada.');
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_zonas == null) return const Scaffold(body: Cargando());
    return ZonasVista(
      zonas: _zonas,
      alTocarMapa: _nueva,
      acciones: (z) => Switch(
        value: z.activa,
        onChanged: (v) async {
          await AppScope.leer(context).zonasRepo.activar(z.id, v);
          await _cargar();
        },
      ),
    );
  }
}

class _PagosAdmin extends StatelessWidget {
  const _PagosAdmin();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pagos')),
      body: FutureBuilder<List<Pago>>(
        future: AppScope.leer(context).admin.pagos(),
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text(mensajeError(snap.error!)));
          if (!snap.hasData) return const Cargando();
          final l = snap.data!;
          if (l.isEmpty) return const Vacio(icono: Icons.payments_outlined, titulo: 'Sin pagos');
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            itemCount: l.length,
            itemBuilder: (_, i) {
              final p = l[i];
              return ListTile(
                leading: IconoTinte(p.metodo == 'caja' ? Icons.point_of_sale_rounded : Icons.credit_card_rounded,
                    color: Iconos.colorPago(p.estado), tamano: 40),
                title: Text('${p.folio} · ${p.familia ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${Formato.fechaHora(p.creadoEn)} · ${p.descripcionMetodo} · ${p.estado.etiqueta}'),
                trailing: Text(Formato.moneda(p.monto), style: const TextStyle(fontWeight: FontWeight.w800)),
              );
            },
          );
        },
      ),
    );
  }
}

class _Avisos extends StatefulWidget {
  const _Avisos();
  @override
  State<_Avisos> createState() => _AvisosState();
}

class _AvisosState extends State<_Avisos> {
  final _titulo = TextEditingController();
  final _cuerpo = TextEditingController();
  Zona? _zona;
  bool _cargando = false;

  @override
  void dispose() {
    _titulo.dispose();
    _cuerpo.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (_titulo.text.trim().length < 3) {
      avisar(context, 'Escribe un título.', error: true);
      return;
    }
    setState(() => _cargando = true);
    try {
      final n = await AppScope.leer(context).admin.enviarAviso(_titulo.text, _cuerpo.text, zonaId: _zona?.id);
      if (mounted) avisar(context, 'Aviso enviado a $n cliente(s).');
      _titulo.clear();
      _cuerpo.clear();
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final zonas = AppScope.of(context).zonas;
    return Scaffold(
      appBar: AppBar(title: const Text('Enviar aviso')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          TextField(controller: _titulo, decoration: const InputDecoration(labelText: 'Título', hintText: 'Corte programado')),
          const SizedBox(height: 12),
          TextField(controller: _cuerpo, maxLines: 4, decoration: const InputDecoration(labelText: 'Mensaje')),
          const SizedBox(height: 12),
          DropdownButtonFormField<Zona?>(
            initialValue: _zona,
            decoration: const InputDecoration(labelText: 'Destinatarios'),
            items: [
              const DropdownMenuItem<Zona?>(value: null, child: Text('Todos los clientes')),
              for (final z in zonas) DropdownMenuItem<Zona?>(value: z, child: Text(z.etiqueta, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (z) => setState(() => _zona = z),
          ),
          const SizedBox(height: 22),
          BotonPrincipal(texto: 'Enviar aviso', icono: Icons.campaign_rounded, cargando: _cargando, onPressed: _enviar),
        ],
      ),
    );
  }
}

class _Bitacora extends StatelessWidget {
  const _Bitacora();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bitácora')),
      body: FutureBuilder<List<EntradaBitacora>>(
        future: AppScope.leer(context).admin.bitacora(),
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text(mensajeError(snap.error!)));
          if (!snap.hasData) return const Cargando();
          final l = snap.data!;
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            itemCount: l.length,
            itemBuilder: (_, i) {
              final b = l[i];
              final icono = switch (b.accion) {
                'insert' => Icons.add_circle_outline_rounded,
                'update' => Icons.edit_note_rounded,
                _ => Icons.delete_outline_rounded,
              };
              final cambio = b.detalle['antes'] != null ? ' · ${b.detalle['antes']} → ${b.detalle['despues']}' : '';
              return ListTile(
                dense: true,
                leading: Icon(icono, color: AppTema.textoSuave),
                title: Text('${b.accion.toUpperCase()} en ${b.tabla}$cambio'),
                subtitle: Text(Formato.fechaHora(b.creadoEn)),
              );
            },
          );
        },
      ),
    );
  }
}


/// Transferencias que esperan confirmación del administrador.
class _PorVerificar extends StatefulWidget {
  const _PorVerificar();
  @override
  State<_PorVerificar> createState() => _PorVerificarState();
}

class _PorVerificarState extends State<_PorVerificar> {
  late Future<List<Pago>> _lista;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _lista = AppScope.leer(context).admin.pagosPorVerificar();
  }

  void _recargar() => setState(() => _lista = AppScope.leer(context).admin.pagosPorVerificar());

  Future<void> _decidir(Pago p, bool aprobar) async {
    String? motivo;
    if (aprobar) {
      if (!await confirmar(context,
          titulo: 'Confirmar pago',
          mensaje: '¿Ya viste ${Formato.moneda(p.monto)} de ${p.familia ?? ''} (AG-${p.contrato ?? ''}) en tu cuenta?',
          si: 'Sí, confirmar')) {
        return;
      }
    } else {
      final c = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Rechazar pago'),
          content: TextField(controller: c, decoration: const InputDecoration(labelText: 'Motivo (lo verá el cliente)')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(100, 44), backgroundColor: AppTema.peligro),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Rechazar'),
            ),
          ],
        ),
      );
      if (ok != true) return;
      motivo = c.text;
    }
    if (!mounted) return;
    try {
      await AppScope.leer(context).admin.verificarPago(p.id, aprobar, motivo: motivo);
      _recargar();
      if (mounted) avisar(context, aprobar ? 'Pago confirmado y cliente notificado.' : 'Pago rechazado.');
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pagos por verificar')),
      body: FutureBuilder<List<Pago>>(
        future: _lista,
        builder: (context, snap) {
          if (snap.hasError) return ErrorConReintento(mensaje: mensajeError(snap.error!), onReintentar: _recargar);
          if (!snap.hasData) return const Cargando();
          final l = snap.data!;
          if (l.isEmpty) {
            return const Vacio(icono: Icons.task_alt_rounded, titulo: 'Todo al día', texto: 'No hay transferencias por revisar.');
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            itemCount: l.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) {
              final p = l[i];
              return Tarjeta(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (p.comprobanteRuta != null) FotoRemota(p.comprobanteRuta!, tamano: 90),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(Formato.moneda(p.monto), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                              Text('${p.familia ?? ''} · AG-${p.contrato ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700)),
                              Text('${p.folio} · ${Formato.fechaHora(p.creadoEn)}',
                                  style: const TextStyle(color: AppTema.textoSuave, fontSize: 12.5)),
                              if (p.referenciaCliente != null)
                                Text('Rastreo: ${p.referenciaCliente}', style: const TextStyle(fontSize: 12.5)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text('Toca la foto para verla en grande. Confirma solo si el dinero ya aparece en tu cuenta.',
                        style: TextStyle(color: AppTema.textoSuave, fontSize: 12)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(foregroundColor: AppTema.peligro),
                            onPressed: () => _decidir(p, false),
                            child: const Text('Rechazar'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            style: FilledButton.styleFrom(backgroundColor: AppTema.exito, minimumSize: const Size.fromHeight(52)),
                            onPressed: () => _decidir(p, true),
                            child: const Text('Confirmar'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// Cuenta bancaria del organismo que ven los clientes al pagar.
class _CuentaPagos extends StatefulWidget {
  const _CuentaPagos();
  @override
  State<_CuentaPagos> createState() => _CuentaPagosState();
}

class _CuentaPagosState extends State<_CuentaPagos> {
  final _form = GlobalKey<FormState>();
  final _banco = TextEditingController();
  final _beneficiario = TextEditingController();
  final _clabe = TextEditingController();
  bool _cargando = true;
  bool _guardando = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_cargando) _cargar();
  }

  Future<void> _cargar() async {
    try {
      final c = await AppScope.leer(context).admin.configPago();
      if (c != null) {
        _banco.text = c.banco;
        _beneficiario.text = c.beneficiario;
        _clabe.text = c.clabe;
      }
    } catch (_) {}
    if (mounted) setState(() => _cargando = false);
  }

  @override
  void dispose() {
    _banco.dispose();
    _beneficiario.dispose();
    _clabe.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _guardando = true);
    try {
      await AppScope.leer(context)
          .admin
          .guardarConfigPago(banco: _banco.text, beneficiario: _beneficiario.text, clabe: _clabe.text);
      if (mounted) avisar(context, 'Cuenta guardada. Los clientes ya la ven en Pagos.');
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cuenta para recibir pagos')),
      body: _cargando
          ? const Cargando()
          : Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                children: [
                  const Text('Estos datos aparecen en la pantalla de Pagos de cada cliente.',
                      style: TextStyle(color: AppTema.textoSuave)),
                  const SizedBox(height: 18),
                  TextFormField(
                    controller: _banco,
                    decoration: const InputDecoration(labelText: 'Banco', prefixIcon: Icon(Icons.account_balance_rounded)),
                    validator: (v) => Validadores.requerido(v, min: 2, campo: 'El banco'),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _beneficiario,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Beneficiario (nombre del titular)', prefixIcon: Icon(Icons.person_outline_rounded)),
                    validator: (v) => Validadores.requerido(v, campo: 'El beneficiario'),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _clabe,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(18)],
                    decoration: const InputDecoration(labelText: 'CLABE (18 dígitos)', prefixIcon: Icon(Icons.pin_rounded)),
                    validator: (v) => Validadores.clabe(v ?? '') ? null : 'CLABE inválida: revisa los 18 dígitos',
                  ),
                  const SizedBox(height: 10),
                  const Tarjeta(
                    color: Color(0xFFF0F9FF),
                    child: Row(
                      children: [
                        Icon(Icons.shield_rounded, color: AppTema.info),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text('Con la CLABE solo te pueden depositar. Nunca compartas tu NIP, contraseñas ni códigos del banco.',
                              style: TextStyle(fontSize: 12.5)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  BotonPrincipal(texto: 'Guardar', icono: Icons.save_rounded, cargando: _guardando, onPressed: _guardar),
                ],
              ),
            ),
    );
  }
}
