import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/errores.dart';
import '../../core/formato.dart';
import '../../core/tema.dart';
import '../../core/transiciones.dart';
import '../../datos/modelos/finanzas.dart';
import '../../estado/app_scope.dart';
import '../../servicios/apps_banco.dart';
import '../../servicios/camara_servicio.dart';
import '../../servicios/procesador_pagos.dart';
import '../../widgets/comunes.dart';
import '../../widgets/iconos.dart';
import 'comprobante_vista.dart';
import 'historial_vista.dart';

class PagosVista extends StatefulWidget {
  const PagosVista({super.key});
  @override
  State<PagosVista> createState() => _PagosVistaState();
}

/// Cambia a true cuando tengas el token de Mercado Pago en Supabase.
const bool _mostrarTarjeta = false;

class _DatosPagos {
  const _DatosPagos(this.facturas, this.pagos, this.config);
  final List<Factura> facturas;
  final List<Pago> pagos;
  final ConfigPago? config;
  bool get transferenciaEnRevision =>
      pagos.any((p) => p.esTransferencia && p.estado == EstadoPago.pendiente);
  List<Factura> get pendientes => facturas.where((f) => !f.pagada).toList();
  double get saldo => pendientes.fold(0, (s, f) => s + f.monto);
}

class _PagosVistaState extends State<PagosVista> {
  late Future<_DatosPagos> _datos;
  late final AppLifecycleListener _ciclo;
  bool _abriendoMp = false;

  @override
  void initState() {
    super.initState();
    // Al volver de Mercado Pago, se recargan los datos para ver el pago reflejado.
    _ciclo = AppLifecycleListener(onResume: () {
      if (mounted) _refrescar();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _datos = _cargar();
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  Future<_DatosPagos> _cargar() async {
    final s = AppScope.leer(context);
    final r = await Future.wait([s.cuenta.facturas(s.uid), s.cuenta.pagos(s.uid), s.cuenta.configPago()]);
    return _DatosPagos(r[0] as List<Factura>, r[1] as List<Pago>, r[2] as ConfigPago?);
  }

  void _refrescar() => setState(() => _datos = _cargar());

  Future<void> _pagarMercadoPago() async {
    setState(() => _abriendoMp = true);
    try {
      final url = await AppScope.leer(context).cuenta.crearCobroMercadoPago(ProcesadorPagos.nuevaClave());
      final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!ok) throw const ErrorApp('No se pudo abrir Mercado Pago.');
      if (mounted) avisar(context, 'Al terminar regresa a AquaGeo: tu pago se reflejará en unos segundos.');
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    } finally {
      if (mounted) setState(() => _abriendoMp = false);
    }
  }

  Future<void> _pagarTransferencia(_DatosPagos d) async {
    if (d.config == null) {
      avisar(context, 'El organismo aún no registra su cuenta bancaria.', error: true);
      return;
    }
    final p = await mostrarHoja<Pago>(context, _EnviarComprobante(config: d.config!, saldo: d.saldo));
    if (p == null || !mounted) return;
    _refrescar();
    avisar(context, 'Comprobante enviado. Te avisaremos cuando se confirme.');
  }

  void _pagarVentanilla() {
    final ref = AppScope.leer(context).perfil!.contratoVisible;
    mostrarHoja<void>(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const IconoTinte(Icons.storefront_rounded, color: AppTema.acento, tamano: 52),
          const SizedBox(height: 14),
          const Text('Pago en ventanilla', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text('Acude a las oficinas del organismo y paga en efectivo. Da tu referencia:',
              style: TextStyle(color: AppTema.textoSuave)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(color: AppTema.tinte(AppTema.primario), borderRadius: BorderRadius.circular(AppTema.radio)),
            child: Text(ref,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: 2, color: AppTema.primario)),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: ref));
              avisar(context, 'Referencia copiada.');
            },
            icon: const Icon(Icons.copy_rounded),
            label: const Text('Copiar referencia'),
          ),
          const SizedBox(height: 8),
          const Text('Tu pago se verá aquí en cuanto el cajero lo registre.',
              textAlign: TextAlign.center, style: TextStyle(color: AppTema.textoSuave, fontSize: 12.5)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pagos y recibos')),
      body: FutureBuilder<_DatosPagos>(
        future: _datos,
        builder: (context, snap) {
          if (snap.hasError) return ErrorConReintento(mensaje: mensajeError(snap.error!), onReintentar: _refrescar);
          if (!snap.hasData) return const Cargando();
          final d = snap.data!;
          return RefreshIndicator(
            onRefresh: () async => _refrescar(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: d.saldo > 0 ? AppTema.gradiente : AppTema.gradienteExito,
                    borderRadius: BorderRadius.circular(AppTema.radio),
                    boxShadow: AppTema.sombraBoton,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(d.saldo > 0 ? 'Total a pagar' : 'Estás al corriente',
                          style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      Text(Formato.moneda(d.saldo),
                          style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Text('Referencia: ${AppScope.of(context).perfil!.contratoVisible}',
                          style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
                      if (d.transferenciaEnRevision) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(12)),
                          child: const Row(
                            children: [
                              Icon(Icons.hourglass_top_rounded, color: Colors.white),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text('Tu transferencia está en revisión. Te avisaremos al confirmarla.',
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (d.saldo > 0 && !d.transferenciaEnRevision) ...[
                  const SizedBox(height: 18),
                  const TituloSeccion('¿Cómo quieres pagar?'),
                  // Pago con tarjeta/OXXO (Mercado Pago): listo en el código, oculto
                  // hasta configurar el token. Para activarlo, pon esto en true.
                  if (_mostrarTarjeta)
                    _OpcionPago(
                      icono: Icons.credit_card_rounded,
                      color: AppTema.info,
                      titulo: 'Tarjeta u OXXO',
                      detalle: 'Crédito, débito, efectivo en OXXO · Mercado Pago',
                      etiqueta: 'Al instante',
                      cargando: _abriendoMp,
                      onTap: _pagarMercadoPago,
                    ),
                  _OpcionPago(
                    icono: Icons.account_balance_rounded,
                    color: AppTema.primario,
                    titulo: 'Transferencia',
                    detalle: 'Desde la app de tu banco: BBVA, Nu, Mercado Pago…',
                    etiqueta: 'Sin comisión',
                    onTap: () => _pagarTransferencia(d),
                  ),
                  _OpcionPago(
                    icono: Icons.storefront_rounded,
                    color: AppTema.acento,
                    titulo: 'En ventanilla',
                    detalle: 'En efectivo en las oficinas con tu referencia',
                    onTap: _pagarVentanilla,
                  ),
                ],
                if (d.config != null) ...[
                  const SizedBox(height: 18),
                  const TituloSeccion('Datos para transferencia'),
                  _DatosTransferencia(config: d.config!, referencia: AppScope.of(context).perfil!.contratoVisible),
                ],
                const SizedBox(height: 18),
                const TituloSeccion('Recibos'),
                if (d.facturas.isEmpty)
                  const Tarjeta(child: Text('No tienes recibos.'))
                else
                  Tarjeta(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      children: [
                        for (final f in d.facturas)
                          ListTile(
                            leading: IconoTinte(Icons.receipt_long_rounded,
                                color: f.pagada ? AppTema.exito : (f.vencida ? AppTema.peligro : AppTema.alerta), tamano: 40),
                            title: Text(f.periodo, style: const TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: Text(f.pagada
                                ? 'Pagado'
                                : '${f.consumoM3 > 0 ? '${f.consumoM3.toStringAsFixed(1)} m³ · ' : ''}Vence ${Formato.fecha(f.vence)}'),
                            trailing: Text(Formato.moneda(f.monto), style: const TextStyle(fontWeight: FontWeight.w800)),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Expanded(child: TituloSeccion('Historial de pagos')),
                    TextButton.icon(
                      onPressed: () => Navigator.of(context).push(ruta(const HistorialVista())),
                      icon: const Icon(Icons.history_rounded, size: 18),
                      label: const Text('Ver todo'),
                    ),
                  ],
                ),
                if (d.pagos.isEmpty)
                  const Tarjeta(child: Text('Todavía no hay pagos.', style: TextStyle(color: AppTema.textoSuave)))
                else
                  Tarjeta(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      children: [
                        for (final p in d.pagos)
                          ListTile(
                            onTap: () => Navigator.of(context).push(ruta(ComprobanteVista.pago(p))),
                            leading: IconoTinte(Icons.payments_rounded, color: Iconos.colorPago(p.estado), tamano: 40),
                            title: Text('${p.folio} · ${p.descripcionMetodo}', style: const TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: Text('${Formato.fechaHora(p.creadoEn)} · ${p.estado.etiqueta}'),
                            trailing: Text(Formato.moneda(p.monto), style: const TextStyle(fontWeight: FontWeight.w800)),
                          ),
                      ],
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

/// Botón grande de una forma de pago.
class _OpcionPago extends StatelessWidget {
  const _OpcionPago({
    required this.icono,
    required this.color,
    required this.titulo,
    required this.detalle,
    required this.onTap,
    this.etiqueta,
    this.cargando = false,
  });

  final IconData icono;
  final Color color;
  final String titulo;
  final String detalle;
  final String? etiqueta;
  final bool cargando;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Tarjeta(
        onTap: cargando ? null : onTap,
        child: Row(
          children: [
            IconoTinte(icono, color: color),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(child: Text(titulo, style: const TextStyle(fontWeight: FontWeight.w800))),
                      if (etiqueta != null) ...[
                        const SizedBox(width: 8),
                        ChipEstado(etiqueta!, color: AppTema.exito),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(detalle, style: const TextStyle(color: AppTema.textoSuave, fontSize: 12.5)),
                ],
              ),
            ),
            cargando
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))
                : const Icon(Icons.chevron_right_rounded, color: AppTema.textoTenue),
          ],
        ),
      ),
    );
  }
}

/// Datos bancarios del organismo, con botón para copiar.
class _DatosTransferencia extends StatelessWidget {
  const _DatosTransferencia({required this.config, required this.referencia});
  final ConfigPago config;
  final String referencia;

  @override
  Widget build(BuildContext context) {
    Widget fila(String etiqueta, String valor, {String? copiar}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(etiqueta, style: const TextStyle(color: AppTema.textoSuave, fontSize: 12)),
                    Text(valor, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                  ],
                ),
              ),
              if (copiar != null)
                IconButton(
                  tooltip: 'Copiar',
                  icon: const Icon(Icons.copy_rounded, color: AppTema.primario),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: copiar));
                    avisar(context, '$etiqueta copiado.');
                  },
                ),
            ],
          ),
        );
    return Tarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          fila('Banco', config.banco),
          fila('Beneficiario', config.beneficiario),
          fila('CLABE', Formato.clabe(config.clabe), copiar: config.clabe),
          fila('Referencia / concepto', referencia, copiar: referencia),
          const SizedBox(height: 8),
          const Text(
            'Escribe tu referencia en el concepto de la transferencia y luego sube tu comprobante.',
            style: TextStyle(color: AppTema.textoSuave, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}

/// El cliente adjunta la foto de su comprobante de transferencia.
class _EnviarComprobante extends StatefulWidget {
  const _EnviarComprobante({required this.config, required this.saldo});
  final ConfigPago config;
  final double saldo;
  @override
  State<_EnviarComprobante> createState() => _EnviarComprobanteState();
}

class _EnviarComprobanteState extends State<_EnviarComprobante> {
  final _referencia = TextEditingController();
  final String _clave = ProcesadorPagos.nuevaClave();
  Uint8List? _foto;
  bool _cargando = false;

  @override
  void dispose() {
    _referencia.dispose();
    super.dispose();
  }

  Future<void> _elegir(bool camara) async {
    try {
      final f = camara ? await CamaraServicio.tomarFoto() : (await CamaraServicio.elegirDeGaleria(limite: 1)).firstOrNull;
      if (f != null) setState(() => _foto = f);
    } catch (_) {
      if (mounted) avisar(context, 'No se pudo abrir la cámara o la galería.', error: true);
    }
  }

  Future<void> _enviar() async {
    if (_foto == null) {
      avisar(context, 'Adjunta la foto del comprobante.', error: true);
      return;
    }
    setState(() => _cargando = true);
    final s = AppScope.leer(context);
    final nav = Navigator.of(context);
    try {
      final p = await s.cuenta.registrarPagoTransferencia(
        usuarioId: s.uid,
        clave: _clave,
        referencia: _referencia.text,
        comprobante: _foto!,
      );
      nav.pop(p);
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final referencia = AppScope.of(context).perfil!.contratoVisible;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Transfiere ${Formato.moneda(widget.saldo)}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        const Text('1) Haz la transferencia desde la app de tu banco.  2) Sube aquí tu comprobante.',
            style: TextStyle(color: AppTema.textoSuave)),
        const SizedBox(height: 14),
        _DatosTransferencia(config: widget.config, referencia: referencia),
        const SizedBox(height: 16),
        const Text('Abre tu app de banco', style: TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        const Text('Copiamos la CLABE por ti: solo pégala en tu banco y escribe el monto.',
            style: TextStyle(color: AppTema.textoSuave, fontSize: 12.5)),
        const SizedBox(height: 10),
        _BotonesBanco(clabe: widget.config.clabe, monto: widget.saldo, referencia: referencia),
        const SizedBox(height: 16),
        const Text('Ya que pagaste, sube tu comprobante', style: TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        TextField(
          controller: _referencia,
          decoration: const InputDecoration(
            labelText: 'Clave de rastreo o folio (opcional)',
            prefixIcon: Icon(Icons.tag_rounded),
          ),
        ),
        const SizedBox(height: 14),
        if (_foto != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTema.radioChico),
            child: Image.memory(_foto!, height: 180, fit: BoxFit.cover),
          ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _elegir(true),
                icon: const Icon(Icons.photo_camera_rounded),
                label: const Text('Cámara'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _elegir(false),
                icon: const Icon(Icons.photo_library_rounded),
                label: const Text('Galería'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        BotonPrincipal(texto: 'Enviar comprobante', icono: Icons.send_rounded, cargando: _cargando, onPressed: _enviar),
      ],
    );
  }
}

/// Botones para abrir la app de banco del cliente con la CLABE ya copiada.
class _BotonesBanco extends StatelessWidget {
  const _BotonesBanco({required this.clabe, required this.monto, required this.referencia});
  final String clabe;
  final double monto;
  final String referencia;

  Future<void> _abrir(BuildContext context, AppBanco banco) async {
    await Clipboard.setData(ClipboardData(text: clabe));
    if (!context.mounted) return;
    avisar(context, 'CLABE copiada. Transfiere ${Formato.moneda(monto)} con concepto $referencia.');
    try {
      final abierta = await AppsBanco.abrir(banco);
      if (!abierta && context.mounted) {
        avisar(context, 'No tienes la app de ${banco.nombre}; te llevamos a la tienda.');
      }
    } catch (_) {
      if (context.mounted) avisar(context, 'No se pudo abrir ${banco.nombre}.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 0.82,
      children: [
        for (final b in AppsBanco.lista)
          Material(
            color: AppTema.superficie,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _abrir(context, b),
              child: Ink(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE3EEF6)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: Color(b.color), shape: BoxShape.circle),
                      child: Text(
                        b.sigla,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13, letterSpacing: -0.3),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(b.nombre,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, height: 1.1)),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
