import 'package:flutter/material.dart';

import '../../core/formato.dart';
import '../../core/tema.dart';
import '../../estado/app_scope.dart';
import '../../widgets/comunes.dart';
import '../../widgets/iconos.dart';

class NotificacionesVista extends StatelessWidget {
  const NotificacionesVista({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final l = s.notificaciones;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notificaciones'),
        actions: [
          if (s.noLeidas > 0)
            TextButton(onPressed: s.marcarTodas, child: const Text('Marcar leídas')),
        ],
      ),
      body: l.isEmpty
          ? const Vacio(icono: Icons.notifications_none_rounded, titulo: 'Sin notificaciones',
              texto: 'Te avisaremos aquí cuando cambie el estado de tus trámites.')
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: l.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final n = l[i];
                return Tarjeta(
                  padding: const EdgeInsets.all(14),
                  color: n.leida ? AppTema.superficie : const Color(0xFFF0F9FF),
                  onTap: () => s.marcarLeida(n),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconoTinte(Iconos.notificacion(n.tipo), color: Iconos.colorNotificacion(n.tipo), tamano: 42),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(n.titulo, style: TextStyle(fontWeight: n.leida ? FontWeight.w600 : FontWeight.w800)),
                            if (n.cuerpo.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(n.cuerpo, style: const TextStyle(color: AppTema.textoSuave, fontSize: 13)),
                              ),
                            const SizedBox(height: 4),
                            Text(Formato.relativo(n.creadoEn), style: const TextStyle(color: AppTema.textoTenue, fontSize: 12)),
                          ],
                        ),
                      ),
                      if (!n.leida)
                        Container(width: 9, height: 9, margin: const EdgeInsets.only(top: 6),
                            decoration: const BoxDecoration(color: AppTema.primario, shape: BoxShape.circle)),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
