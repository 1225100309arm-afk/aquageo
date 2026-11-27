import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/formato.dart';
import '../../core/tema.dart';
import '../../core/transiciones.dart';
import '../../datos/modelos/finanzas.dart';
import '../../widgets/comunes.dart';
import '../../widgets/iconos.dart';

/// Comprobante digital de un pago o una transferencia.
class ComprobanteVista extends StatelessWidget {
  const ComprobanteVista._({required this.titulo, required this.exito, required this.monto, required this.filas, this.sello});

  factory ComprobanteVista.pago(Pago p) => ComprobanteVista._(
        titulo: p.estado == EstadoPago.confirmado ? 'Pago exitoso' : 'Pago ${p.estado.etiqueta.toLowerCase()}',
        exito: p.estado == EstadoPago.confirmado,
        monto: p.monto,
        filas: [
          ('Folio', p.folio),
          ('Fecha', Formato.fecha(p.confirmadoEn ?? p.creadoEn)),
          ('Hora', Formato.hora(p.confirmadoEn ?? p.creadoEn)),
          ('Método', p.descripcionMetodo),
          ('Estatus', p.estado.etiqueta),
          if (p.referenciaCliente != null) ('Clave de rastreo', p.referenciaCliente!),
          if (p.referencia != null) ('Referencia', p.referencia!),
          if (p.error != null) ('Motivo', p.error!),
        ],
      );

  factory ComprobanteVista.transferencia(Transferencia t) => ComprobanteVista._(
        titulo: t.estado == EstadoTransferencia.completada ? 'Transferencia enviada' : 'Transferencia ${t.estado.etiqueta.toLowerCase()}',
        exito: t.estado == EstadoTransferencia.completada,
        monto: t.monto,
        sello: t.sello,
        filas: [
          ('Folio', t.folio),
          ('Fecha', Formato.fecha(t.creadoEn)),
          ('Hora', Formato.hora(t.creadoEn)),
          ('Beneficiario', t.beneficiario),
          ('CLABE', Formato.clabe(t.clabeDestino)),
          ('Concepto', t.concepto),
          ('Estatus', t.estado.etiqueta),
          if (t.referencia != null && t.referencia!.isNotEmpty) ('Rastreo', t.referencia!),
          if (t.error != null) ('Motivo', t.error!),
        ],
      );

  final String titulo;
  final bool exito;
  final double monto;
  final List<(String, String)> filas;
  final String? sello;

  @override
  Widget build(BuildContext context) {
    final color = exito ? AppTema.exito : AppTema.alerta;
    return Scaffold(
      appBar: AppBar(title: const Text('Comprobante')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Tarjeta(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.elasticOut,
                  builder: (_, v, child) => Transform.scale(scale: v, child: child),
                  child: Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(color: AppTema.tinte(color), shape: BoxShape.circle),
                    child: Icon(exito ? Icons.check_rounded : Icons.schedule_rounded, color: color, size: 44),
                  ),
                ),
                const SizedBox(height: 14),
                Text(titulo, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(Formato.moneda(monto), style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -1)),
                const SizedBox(height: 18),
                const Divider(color: AppTema.borde),
                for (final f in filas) FilaDato(f.$1, f.$2),
                if (sello != null) ...[
                  const Divider(color: AppTema.borde),
                  const SizedBox(height: 6),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Sello digital (SHA-256)', style: TextStyle(color: AppTema.textoSuave, fontSize: 12)),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(sello!, style: const TextStyle(fontFamily: 'monospace', fontSize: 11)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () {
              final texto = StringBuffer('AquaGeo · $titulo\nMonto: ${Formato.moneda(monto)}\n');
              for (final f in filas) {
                texto.writeln('${f.$1}: ${f.$2}');
              }
              if (sello != null) texto.writeln('Sello: $sello');
              Clipboard.setData(ClipboardData(text: texto.toString()));
              avisar(context, 'Comprobante copiado.');
            },
            icon: const Icon(Icons.copy_rounded),
            label: const Text('Copiar comprobante'),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.verified_rounded, size: 16, color: Iconos.colorPago(EstadoPago.confirmado)),
              const SizedBox(width: 6),
              const Text('Registro guardado en tu historial', style: TextStyle(color: AppTema.textoSuave, fontSize: 12.5)),
            ],
          ),
        ],
      ),
    );
  }
}
