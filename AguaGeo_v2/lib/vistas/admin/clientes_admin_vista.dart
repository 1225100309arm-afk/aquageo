import 'package:flutter/material.dart';

import '../../core/errores.dart';
import '../../core/formato.dart';
import '../../core/tema.dart';
import '../../core/transiciones.dart';
import '../../datos/modelos/finanzas.dart';
import '../../datos/modelos/perfil.dart';
import '../../estado/app_scope.dart';
import '../../widgets/comunes.dart';

class ClientesAdminVista extends StatefulWidget {
  const ClientesAdminVista({super.key});
  @override
  State<ClientesAdminVista> createState() => _ClientesAdminVistaState();
}

class _ClientesAdminVistaState extends State<ClientesAdminVista> {
  late Future<List<Perfil>> _lista;
  String _buscar = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _lista = AppScope.leer(context).admin.clientes();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Clientes')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'Buscar por contrato o apellido'),
              onChanged: (v) => setState(() => _buscar = v.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Perfil>>(
              future: _lista,
              builder: (context, snap) {
                if (snap.hasError) {
                  return ErrorConReintento(
                    mensaje: mensajeError(snap.error!),
                    onReintentar: () => setState(() => _lista = s.admin.clientes()),
                  );
                }
                if (!snap.hasData) return const Cargando();
                final l = snap.data!
                    .where((p) => _buscar.isEmpty || p.contrato.contains(_buscar) || p.familia.toLowerCase().contains(_buscar))
                    .toList();
                if (l.isEmpty) return const Vacio(icono: Icons.person_search_rounded, titulo: 'Sin resultados');
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: l.length,
                  itemBuilder: (_, i) {
                    final p = l[i];
                    return Card(
                      elevation: 0,
                      color: AppTema.superficie,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTema.radioChico)),
                      child: ListTile(
                        onTap: () => Navigator.of(context).push(ruta(_DetalleCliente(p))),
                        leading: CircleAvatar(
                          backgroundColor: AppTema.tinte(AppTema.primario),
                          child: Text(p.inicial, style: const TextStyle(color: AppTema.primario, fontWeight: FontWeight.w800)),
                        ),
                        title: Text(p.saludo, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${p.contratoVisible} · ${s.zonaPorId(p.zonaId)?.etiqueta ?? 'Sin zona'}'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DetalleCliente extends StatefulWidget {
  const _DetalleCliente(this.cliente);
  final Perfil cliente;
  @override
  State<_DetalleCliente> createState() => _DetalleClienteState();
}

class _DetalleClienteState extends State<_DetalleCliente> {
  late Future<List<Factura>> _facturas;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _cargar();
  }

  void _cargar() => _facturas = AppScope.leer(context).admin.facturasDe(widget.cliente.id);

  Future<void> _generar() async {
    final periodo = TextEditingController();
    final consumo = TextEditingController();
    final monto = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nuevo recibo'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: periodo, decoration: const InputDecoration(labelText: 'Periodo (ej. Noviembre 2026)')),
            const SizedBox(height: 10),
            TextField(controller: consumo, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Consumo (m³)')),
            const SizedBox(height: 10),
            TextField(controller: monto, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Monto (\$)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(100, 44)), onPressed: () => Navigator.pop(ctx, true), child: const Text('Generar')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final m = double.tryParse(monto.text);
    if (periodo.text.trim().isEmpty || m == null || m <= 0) {
      avisar(context, 'Revisa el periodo y el monto.', error: true);
      return;
    }
    try {
      await AppScope.leer(context)
          .admin
          .generarFactura(widget.cliente.id, periodo.text.trim(), double.tryParse(consumo.text) ?? 0, m);
      setState(_cargar);
      if (mounted) avisar(context, 'Recibo generado y cliente notificado.');
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    }
  }

  Future<void> _caja(double saldo) async {
    if (!await confirmar(context,
        titulo: 'Registrar pago en caja', mensaje: '¿Confirmas que el cliente pagó ${Formato.moneda(saldo)} en efectivo?', si: 'Registrar')) {
      return;
    }
    if (!mounted) return;
    try {
      await AppScope.leer(context).admin.pagoEnCaja(widget.cliente.id);
      setState(_cargar);
      if (mounted) avisar(context, 'Pago registrado.');
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.cliente;
    final s = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(c.contratoVisible)),
      floatingActionButton: FloatingActionButton.extended(onPressed: _generar, icon: const Icon(Icons.receipt_long_rounded), label: const Text('Nuevo recibo')),
      body: FutureBuilder<List<Factura>>(
        future: _facturas,
        builder: (context, snap) {
          if (snap.hasError) return ErrorConReintento(mensaje: mensajeError(snap.error!), onReintentar: () => setState(_cargar));
          if (!snap.hasData) return const Cargando();
          final f = snap.data!;
          final saldo = f.where((x) => !x.pagada).fold<double>(0, (a, b) => a + b.monto);
          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 96),
            children: [
              Tarjeta(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(c.saludo, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    FilaDato('Contrato', c.contratoVisible),
                    FilaDato('Zona', s.zonaPorId(c.zonaId)?.etiqueta ?? 'Sin zona'),
                    FilaDato('Teléfono', c.telefono ?? '—'),
                    FilaDato('Saldo pendiente', Formato.moneda(saldo), fuerte: true),
                    if (saldo > 0) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => _caja(saldo),
                        icon: const Icon(Icons.point_of_sale_rounded),
                        label: const Text('Registrar pago en caja'),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const TituloSeccion('Recibos'),
              for (final x in f)
                ListTile(
                  leading: IconoTinte(Icons.receipt_long_rounded, color: x.pagada ? AppTema.exito : AppTema.alerta, tamano: 40),
                  title: Text(x.periodo, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(x.pagada ? 'Pagado' : 'Vence ${Formato.fecha(x.vence)}'),
                  trailing: Text(Formato.moneda(x.monto), style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
            ],
          );
        },
      ),
    );
  }
}
