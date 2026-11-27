import 'package:flutter/material.dart';

import '../../core/errores.dart';
import '../../core/formato.dart';
import '../../core/tema.dart';
import '../../core/transiciones.dart';
import '../../datos/modelos/finanzas.dart';
import '../../estado/app_scope.dart';
import '../../widgets/comunes.dart';
import '../../widgets/iconos.dart';
import 'notificaciones_vista.dart';
import 'shell_cliente.dart';
import 'zonas_vista.dart';

class InicioVista extends StatefulWidget {
  const InicioVista({super.key});
  @override
  State<InicioVista> createState() => _InicioVistaState();
}

class _InicioVistaState extends State<InicioVista> {
  late Future<List<Factura>> _facturas;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _cargar();
  }

  void _cargar() {
    final s = AppScope.leer(context);
    _facturas = s.cuenta.facturas(s.uid);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = s.perfil!;
    return RefreshIndicator(
      onRefresh: () async {
        setState(_cargar);
        await _facturas;
      },
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          EncabezadoOla(
            alto: 170,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 14, 14, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: Colors.white24,
                    child: Text(p.inicial, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Hola, ${p.saludo}',
                            style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text('${p.contratoVisible} · ${s.miZona?.nombre ?? 'Sin zona'}',
                            style: const TextStyle(color: Colors.white70, fontSize: 13)),
                      ],
                    ),
                  ),
                  _Campana(noLeidas: s.noLeidas),
                ],
              ),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -70),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FutureBuilder<List<Factura>>(
                    future: _facturas,
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return Tarjeta(child: Text(mensajeError(snap.error!)));
                      }
                      return _TarjetaSaldo(facturas: snap.data);
                    },
                  ),
                  const SizedBox(height: 22),
                  const TituloSeccion('Accesos rápidos'),
                  GridView.count(
                    crossAxisCount: 4,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.82,
                    children: [
                      _Acceso(Icons.payments_rounded, 'Pagar', AppTema.exito, () => ShellCliente.irA(context, 1)),
                      _Acceso(Icons.local_shipping_rounded, 'Pipa', AppTema.info, () => ShellCliente.irA(context, 2)),
                      _Acceso(Icons.water_damage_rounded, 'Fuga', AppTema.peligro, () => ShellCliente.irA(context, 3)),
                      _Acceso(Icons.map_rounded, 'Zonas', AppTema.violeta,
                          () => Navigator.of(context).push(ruta(const ZonasVista()))),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Tarjeta(
                    onTap: () => Navigator.of(context).push(ruta(const ZonasVista())),
                    child: const Row(
                      children: [
                        IconoTinte(Icons.map_rounded, color: AppTema.acento),
                        SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Mapa de zonas de servicio', style: TextStyle(fontWeight: FontWeight.w800)),
                              Text('Dolores Hidalgo y San Miguel de Allende',
                                  style: TextStyle(color: AppTema.textoSuave, fontSize: 13)),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: AppTema.textoTenue),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  FutureBuilder<List<Factura>>(
                    future: _facturas,
                    builder: (context, snap) {
                      final f = snap.data ?? const <Factura>[];
                      final conConsumo = f.where((x) => x.consumoM3 > 0).take(6).toList().reversed.toList();
                      if (conConsumo.isEmpty) return const SizedBox.shrink();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const TituloSeccion('Tu consumo (m³)'),
                          Tarjeta(child: _GraficaConsumo(facturas: conConsumo)),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  TituloSeccion('Actividad reciente',
                      accion: 'Ver todo',
                      onAccion: () => Navigator.of(context).push(ruta(const NotificacionesVista()))),
                  if (s.notificaciones.isEmpty)
                    const Tarjeta(child: Text('Aún no hay actividad.', style: TextStyle(color: AppTema.textoSuave)))
                  else
                    Tarjeta(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        children: [
                          for (final n in s.notificaciones.take(4))
                            ListTile(
                              leading: IconoTinte(Iconos.notificacion(n.tipo), color: Iconos.colorNotificacion(n.tipo), tamano: 40),
                              title: Text(n.titulo, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                              subtitle: Text(Formato.relativo(n.creadoEn), style: const TextStyle(fontSize: 12)),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Campana extends StatelessWidget {
  const _Campana({required this.noLeidas});
  final int noLeidas;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () => Navigator.of(context).push(ruta(const NotificacionesVista())),
      icon: Badge(
        isLabelVisible: noLeidas > 0,
        label: Text('$noLeidas'),
        child: const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 28),
      ),
    );
  }
}

class _TarjetaSaldo extends StatelessWidget {
  const _TarjetaSaldo({required this.facturas});
  final List<Factura>? facturas;

  @override
  Widget build(BuildContext context) {
    final pendientes = facturas?.where((f) => !f.pagada).toList() ?? const <Factura>[];
    final saldo = pendientes.fold<double>(0, (s, f) => s + f.monto);
    final vencida = pendientes.any((f) => f.vencida);
    return Tarjeta(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Saldo a pagar', style: TextStyle(color: AppTema.textoSuave, fontWeight: FontWeight.w600)),
              const Spacer(),
              if (facturas != null)
                ChipEstado(
                  saldo <= 0 ? 'Al corriente' : (vencida ? 'Vencido' : 'Por pagar'),
                  color: saldo <= 0 ? AppTema.exito : (vencida ? AppTema.peligro : AppTema.alerta),
                ),
            ],
          ),
          const SizedBox(height: 8),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: facturas == null
                ? const SizedBox(height: 44, child: Align(alignment: Alignment.centerLeft, child: LinearProgressIndicator()))
                : Text(Formato.moneda(saldo),
                    key: ValueKey(saldo),
                    style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w800, letterSpacing: -1)),
          ),
          if (pendientes.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('${pendientes.length} recibo(s) · vence ${Formato.fecha(pendientes.last.vence)}',
                style: const TextStyle(color: AppTema.textoSuave, fontSize: 13)),
          ],
          const SizedBox(height: 18),
          BotonPrincipal(
            texto: saldo > 0 ? 'Pagar ahora' : 'Ver mis recibos',
            icono: saldo > 0 ? Icons.lock_rounded : Icons.receipt_long_rounded,
            onPressed: () => ShellCliente.irA(context, 1),
          ),
        ],
      ),
    );
  }
}

class _Acceso extends StatelessWidget {
  const _Acceso(this.icono, this.texto, this.color, this.onTap);
  final IconData icono;
  final String texto;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tarjeta(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconoTinte(icono, color: color, tamano: 42),
          const SizedBox(height: 8),
          Text(texto, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
        ],
      ),
    );
  }
}

class _GraficaConsumo extends StatelessWidget {
  const _GraficaConsumo({required this.facturas});
  final List<Factura> facturas;

  @override
  Widget build(BuildContext context) {
    final maximo = facturas.map((f) => f.consumoM3).fold<double>(1, (a, b) => a > b ? a : b);
    return SizedBox(
      height: 150,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final f in facturas)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(f.consumoM3.toStringAsFixed(0), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: f.consumoM3 / maximo),
                      duration: const Duration(milliseconds: 800),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, __) => Container(
                        height: 100 * v,
                        decoration: BoxDecoration(
                          gradient: AppTema.gradiente,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(f.periodo.length > 3 ? f.periodo.substring(0, 3) : f.periodo,
                        style: const TextStyle(fontSize: 11, color: AppTema.textoSuave)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
