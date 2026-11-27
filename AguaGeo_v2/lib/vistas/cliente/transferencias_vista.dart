import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/errores.dart';
import '../../core/formato.dart';
import '../../core/tema.dart';
import '../../core/transiciones.dart';
import '../../core/validadores.dart';
import '../../datos/modelos/finanzas.dart';
import '../../estado/app_scope.dart';
import '../../servicios/procesador_pagos.dart';
import '../../widgets/comunes.dart';
import '../../widgets/dialogo_pin.dart';
import '../../widgets/iconos.dart';
import 'comprobante_vista.dart';

class TransferenciasVista extends StatefulWidget {
  const TransferenciasVista({super.key});
  @override
  State<TransferenciasVista> createState() => _TransferenciasVistaState();
}

class _TransferenciasVistaState extends State<TransferenciasVista> {
  late Future<List<Transferencia>> _lista;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _cargar();
  }

  void _cargar() {
    final s = AppScope.leer(context);
    _lista = s.cuenta.transferencias(s.uid);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Transferencias')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final t = await Navigator.of(context).push<Transferencia>(ruta(const _NuevaTransferencia()));
          if (t != null) setState(_cargar);
        },
        icon: const Icon(Icons.send_rounded),
        label: const Text('Nueva'),
      ),
      body: FutureBuilder<List<Transferencia>>(
        future: _lista,
        builder: (context, snap) {
          if (snap.hasError) {
            return ErrorConReintento(mensaje: mensajeError(snap.error!), onReintentar: () => setState(_cargar));
          }
          if (!snap.hasData) return const Cargando();
          final l = snap.data!;
          if (l.isEmpty) {
            return const Vacio(
              icono: Icons.swap_horiz_rounded,
              titulo: 'Sin movimientos',
              texto: 'Aquí verás la fecha, hora, monto y estatus de cada transferencia.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 96),
            itemCount: l.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final t = l[i];
              return Tarjeta(
                onTap: () => Navigator.of(context).push(ruta(ComprobanteVista.transferencia(t))),
                child: Row(
                  children: [
                    IconoTinte(Icons.north_east_rounded, color: Iconos.colorTransferencia(t.estado)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.beneficiario, style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text('${t.folio} · ${Formato.fechaHora(t.creadoEn)}',
                              style: const TextStyle(color: AppTema.textoSuave, fontSize: 12.5)),
                          const SizedBox(height: 6),
                          ChipEstado(t.estado.etiqueta, color: Iconos.colorTransferencia(t.estado)),
                        ],
                      ),
                    ),
                    Text(Formato.moneda(t.monto), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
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

class _NuevaTransferencia extends StatefulWidget {
  const _NuevaTransferencia();
  @override
  State<_NuevaTransferencia> createState() => _NuevaTransferenciaState();
}

class _NuevaTransferenciaState extends State<_NuevaTransferencia> {
  final _form = GlobalKey<FormState>();
  final _clabe = TextEditingController();
  final _beneficiario = TextEditingController();
  final _monto = TextEditingController();
  final _concepto = TextEditingController();
  // Una clave por formulario: si el usuario reintenta, NO se duplica.
  final String _clave = ProcesadorPagos.nuevaClave();
  bool _cargando = false;

  @override
  void dispose() {
    for (final c in [_clabe, _beneficiario, _monto, _concepto]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _enviar() async {
    if (!_form.currentState!.validate()) return;
    final s = AppScope.leer(context);
    final monto = double.parse(_monto.text.replaceAll(',', ''));
    final pin = await pedirPin(context, titulo: 'Autoriza ${Formato.moneda(monto)}');
    if (pin == null || !mounted) return;
    final pinOk = await s.auth.verificarPin(pin);
    if (!mounted) return;
    if (!pinOk) {
      avisar(context, 'PIN incorrecto.', error: true);
      return;
    }
    setState(() => _cargando = true);
    final nav = Navigator.of(context);
    try {
      final t = await s.pagos.transferir(
        clave: _clave,
        monto: monto,
        clabe: _clabe.text,
        beneficiario: _beneficiario.text,
        concepto: _concepto.text,
      );
      await nav.pushReplacement(ruta(ComprobanteVista.transferencia(t)));
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nueva transferencia')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            TextFormField(
              controller: _clabe,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(18)],
              decoration: const InputDecoration(labelText: 'CLABE interbancaria (18 dígitos)', prefixIcon: Icon(Icons.account_balance_rounded)),
              validator: (v) => Validadores.clabe(v ?? '') ? null : 'CLABE inválida',
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _beneficiario,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Beneficiario', prefixIcon: Icon(Icons.person_outline_rounded)),
              validator: (v) => Validadores.requerido(v, campo: 'El beneficiario'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _monto,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Monto', prefixIcon: Icon(Icons.attach_money_rounded)),
              validator: (v) => Validadores.monto(v),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _concepto,
              maxLength: 40,
              decoration: const InputDecoration(labelText: 'Concepto', prefixIcon: Icon(Icons.notes_rounded)),
              validator: (v) => Validadores.requerido(v, campo: 'El concepto'),
            ),
            const SizedBox(height: 8),
            const Tarjeta(
              color: Color(0xFFF0F9FF),
              child: Row(
                children: [
                  Icon(Icons.shield_rounded, color: AppTema.info),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text('Se valida la CLABE, se pide tu PIN y cada operación tiene una clave única: aunque falle la red, nunca se envía dos veces.',
                        style: TextStyle(fontSize: 12.5)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            BotonPrincipal(texto: 'Transferir', icono: Icons.send_rounded, cargando: _cargando, onPressed: _enviar),
          ],
        ),
      ),
    );
  }
}
