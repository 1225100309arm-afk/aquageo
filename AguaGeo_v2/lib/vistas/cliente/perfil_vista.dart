import 'package:flutter/material.dart';

import '../../core/errores.dart';
import '../../core/tema.dart';
import '../../core/transiciones.dart';
import '../../core/validadores.dart';
import '../../estado/app_scope.dart';
import '../../widgets/comunes.dart';
import '../../widgets/dialogo_pin.dart';
import '../../widgets/selector_zona.dart';
import 'historial_vista.dart';
import 'notificaciones_vista.dart';
import 'zonas_vista.dart';

class PerfilVista extends StatelessWidget {
  const PerfilVista({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = s.perfil!;
    return Scaffold(
      appBar: AppBar(title: const Text('Mi cuenta')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
        children: [
          Tarjeta(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: AppTema.primario,
                  child: Text(p.inicial, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.saludo, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      Text('Contrato ${p.contratoVisible}', style: const TextStyle(color: AppTema.textoSuave)),
                      Text(s.miZona?.etiqueta ?? 'Sin zona', style: const TextStyle(color: AppTema.textoSuave, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _Grupo(children: [
            _Opcion(Icons.history_rounded, 'Mi historial', () => Navigator.of(context).push(ruta(const HistorialVista()))),
            _Opcion(Icons.edit_outlined, 'Datos de contacto', () => mostrarHoja<void>(context, const _EditarDatos())),
            _Opcion(Icons.place_outlined, 'Cambiar zona', () => mostrarHoja<void>(context, const _CambiarZona())),
            _Opcion(Icons.map_outlined, 'Mapa de zonas', () => Navigator.of(context).push(ruta(const ZonasVista()))),
            _Opcion(Icons.notifications_none_rounded, 'Notificaciones',
                () => Navigator.of(context).push(ruta(const NotificacionesVista()))),
          ]),
          const SizedBox(height: 14),
          _Grupo(children: [
            _Opcion(Icons.pin_outlined, 'Cambiar PIN', () => _cambiarPin(context)),
            _Opcion(Icons.lock_reset_rounded, 'Cambiar contraseña', () => mostrarHoja<void>(context, const _CambiarPassword())),
          ]),
          const SizedBox(height: 14),
          _Grupo(children: [
            _Opcion(Icons.logout_rounded, 'Cerrar sesión', () async {
              if (await confirmar(context, titulo: 'Cerrar sesión', mensaje: '¿Quieres salir de AquaGeo?', si: 'Salir')) {
                await s.salir();
              }
            }, color: AppTema.peligro),
          ]),
          const SizedBox(height: 20),
          const Center(child: Text('AquaGeo 2.0', style: TextStyle(color: AppTema.textoTenue, fontSize: 12))),
        ],
      ),
    );
  }

  Future<void> _cambiarPin(BuildContext context) async {
    final s = AppScope.leer(context);
    if (s.perfil!.tienePin) {
      final actual = await pedirPin(context, titulo: 'PIN actual');
      if (actual == null) return;
      if (!await s.auth.verificarPin(actual)) {
        if (context.mounted) avisar(context, 'PIN incorrecto.', error: true);
        return;
      }
    }
    if (!context.mounted) return;
    final nuevo = await pedirPin(context, titulo: 'Nuevo PIN');
    if (nuevo == null) return;
    try {
      await s.auth.establecerPin(nuevo);
      await s.recargarPerfil();
      if (context.mounted) avisar(context, 'PIN actualizado.');
    } catch (e) {
      if (context.mounted) avisar(context, mensajeError(e), error: true);
    }
  }
}

class _Grupo extends StatelessWidget {
  const _Grupo({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) =>
      Tarjeta(padding: const EdgeInsets.symmetric(vertical: 6), child: Column(children: children));
}

class _Opcion extends StatelessWidget {
  const _Opcion(this.icono, this.texto, this.onTap, {this.color = AppTema.texto});
  final IconData icono;
  final String texto;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icono, color: color),
      title: Text(texto, style: TextStyle(fontWeight: FontWeight.w600, color: color)),
      trailing: const Icon(Icons.chevron_right_rounded, color: AppTema.textoTenue),
    );
  }
}

class _EditarDatos extends StatefulWidget {
  const _EditarDatos();
  @override
  State<_EditarDatos> createState() => _EditarDatosState();
}

class _EditarDatosState extends State<_EditarDatos> {
  late final _familia = TextEditingController(text: AppScope.leer(context).perfil!.familia);
  late final _telefono = TextEditingController(text: AppScope.leer(context).perfil!.telefono ?? '');
  bool _cargando = false;

  @override
  void dispose() {
    _familia.dispose();
    _telefono.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final s = AppScope.leer(context);
    final nav = Navigator.of(context);
    final tel = _telefono.text.replaceAll(RegExp(r'\D'), '');
    if (Validadores.telefono(tel) != null || _familia.text.trim().length < 2) {
      avisar(context, 'Revisa el apellido y el teléfono.', error: true);
      return;
    }
    setState(() => _cargando = true);
    try {
      await s.auth.actualizarPerfil(familia: _familia.text, telefono: tel);
      await s.recargarPerfil();
      nav.pop();
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Datos de contacto', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        TextField(controller: _familia, decoration: const InputDecoration(labelText: 'Apellido de la familia')),
        const SizedBox(height: 12),
        TextField(controller: _telefono, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Teléfono')),
        const SizedBox(height: 20),
        BotonPrincipal(texto: 'Guardar', cargando: _cargando, onPressed: _guardar),
      ],
    );
  }
}

class _CambiarZona extends StatelessWidget {
  const _CambiarZona();
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Tu zona', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        SelectorZona(
          zonas: s.zonas,
          seleccionada: s.miZona,
          onCambio: (z) async {
            final nav = Navigator.of(context);
            await s.auth.actualizarPerfil(zonaId: z.id);
            await s.recargarPerfil();
            nav.pop();
          },
        ),
      ],
    );
  }
}

class _CambiarPassword extends StatefulWidget {
  const _CambiarPassword();
  @override
  State<_CambiarPassword> createState() => _CambiarPasswordState();
}

class _CambiarPasswordState extends State<_CambiarPassword> {
  final _nueva = TextEditingController();
  bool _cargando = false;

  @override
  void dispose() {
    _nueva.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final error = Validadores.password(_nueva.text);
    if (error != null) {
      avisar(context, error, error: true);
      return;
    }
    setState(() => _cargando = true);
    final nav = Navigator.of(context);
    try {
      await AppScope.leer(context).auth.cambiarPassword(_nueva.text);
      nav.pop();
      if (mounted) avisar(context, 'Contraseña actualizada.');
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Nueva contraseña', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        TextField(controller: _nueva, obscureText: true, decoration: const InputDecoration(labelText: 'Contraseña nueva')),
        const SizedBox(height: 20),
        BotonPrincipal(texto: 'Guardar', cargando: _cargando, onPressed: _guardar),
      ],
    );
  }
}
