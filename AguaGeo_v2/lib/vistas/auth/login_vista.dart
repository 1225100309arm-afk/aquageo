import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/errores.dart';
import '../../core/tema.dart';
import '../../core/transiciones.dart';
import '../../core/validadores.dart';
import '../../estado/app_scope.dart';
import '../../widgets/comunes.dart';
import '../../widgets/gota_animada.dart';
import 'registro_vista.dart';

class LoginVista extends StatefulWidget {
  const LoginVista({super.key});
  @override
  State<LoginVista> createState() => _LoginVistaState();
}

class _LoginVistaState extends State<LoginVista> {
  final _form = GlobalKey<FormState>();
  final _usuario = TextEditingController();
  final _password = TextEditingController();
  bool _ver = false;
  bool _cargando = false;
  bool _modoAdmin = false;

  @override
  void dispose() {
    _usuario.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _cargando = true);
    final s = AppScope.leer(context);
    try {
      await s.entrar(_usuario.text, _password.text);
      if (_modoAdmin && !s.esAdmin) {
        await s.salir();
        throw const ErrorApp('Esta cuenta no tiene permisos de administrador.');
      }
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            EncabezadoOla(
              alto: 250,
              gradiente: _modoAdmin ? AppTema.gradienteAdmin : AppTema.gradiente,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const GotaAnimada(tamano: 64),
                    const SizedBox(height: 14),
                    const Text('AquaGeo',
                        style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -0.8)),
                    const SizedBox(height: 4),
                    Text(_modoAdmin ? 'Panel de administración' : 'Tu servicio de agua, en tu mano',
                        style: const TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(_modoAdmin ? 'Acceso administrador' : 'Bienvenido',
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
                    const SizedBox(height: 4),
                    Text(
                      _modoAdmin
                          ? 'Entra con tu correo o número de administrador.'
                          : 'Entra con el número de contrato de tu familia.',
                      style: const TextStyle(color: AppTema.textoSuave),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _usuario,
                      keyboardType: _modoAdmin ? TextInputType.emailAddress : TextInputType.number,
                      inputFormatters: _modoAdmin ? null : [FilteringTextInputFormatter.digitsOnly],
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: _modoAdmin ? 'Correo o usuario' : 'Número de contrato',
                        prefixIcon: Icon(_modoAdmin ? Icons.admin_panel_settings_outlined : Icons.badge_outlined),
                        helperText: _modoAdmin ? null : 'De 5 a 10 dígitos',
                      ),
                      validator: (v) => _modoAdmin ? Validadores.requerido(v, campo: 'El usuario') : Validadores.contrato(v),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _password,
                      obscureText: !_ver,
                      onFieldSubmitted: (_) => _entrar(),
                      decoration: InputDecoration(
                        labelText: 'Contraseña',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          icon: Icon(_ver ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                          onPressed: () => setState(() => _ver = !_ver),
                        ),
                      ),
                      validator: (v) => (v ?? '').isEmpty ? 'Escribe tu contraseña' : null,
                    ),
                    if (!_modoAdmin)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => mostrarHoja<bool>(context, _RecuperarPassword(contrato: _usuario.text)).then((ok) {
                            if (ok == true && context.mounted) {
                              _password.clear();
                              avisar(context, 'Listo. Ya puedes entrar con tu nueva contraseña.');
                            }
                          }),
                          child: const Text('¿Olvidaste tu contraseña?', style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      )
                    else
                      const SizedBox(height: 12),
                    const SizedBox(height: 16),
                    BotonPrincipal(
                      texto: 'Iniciar sesión',
                      icono: Icons.login_rounded,
                      cargando: _cargando,
                      gradiente: _modoAdmin ? AppTema.gradienteAdmin : AppTema.gradiente,
                      onPressed: _entrar,
                    ),
                    const SizedBox(height: 18),
                    if (!_modoAdmin)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('¿Primera vez?', style: TextStyle(color: AppTema.textoSuave)),
                          TextButton(
                            onPressed: () => Navigator.of(context).push(ruta(const RegistroVista())),
                            child: const Text('Crear cuenta', style: TextStyle(fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ),
                    const SizedBox(height: 8),
                    Center(
                      child: TextButton.icon(
                        onPressed: () => setState(() {
                          _modoAdmin = !_modoAdmin;
                          _usuario.clear();
                        }),
                        icon: Icon(_modoAdmin ? Icons.person_outline_rounded : Icons.shield_outlined, size: 18),
                        label: Text(_modoAdmin ? 'Soy cliente' : 'Acceso administrador'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Hoja para cambiar la contraseña olvidada con contrato + PIN de 4 dígitos.
class _RecuperarPassword extends StatefulWidget {
  const _RecuperarPassword({required this.contrato});
  final String contrato;
  @override
  State<_RecuperarPassword> createState() => _RecuperarPasswordState();
}

class _RecuperarPasswordState extends State<_RecuperarPassword> {
  final _form = GlobalKey<FormState>();
  late final _contrato = TextEditingController(text: widget.contrato);
  final _pin = TextEditingController();
  final _nueva = TextEditingController();
  final _confirmar = TextEditingController();
  bool _cargando = false;
  bool _ver = false;

  @override
  void dispose() {
    _contrato.dispose();
    _pin.dispose();
    _nueva.dispose();
    _confirmar.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _cargando = true);
    final nav = Navigator.of(context);
    try {
      await AppScope.leer(context).auth.recuperarPassword(
            contrato: _contrato.text,
            pin: _pin.text,
            nueva: _nueva.text,
          );
      nav.pop(true);
    } catch (e) {
      if (mounted) avisar(context, mensajeError(e), error: true);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Recuperar contraseña', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text('Usa tu número de contrato y el PIN de 4 dígitos que creaste al registrarte.',
              style: TextStyle(color: AppTema.textoSuave)),
          const SizedBox(height: 18),
          TextFormField(
            controller: _contrato,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'Número de contrato', prefixIcon: Icon(Icons.badge_outlined)),
            validator: Validadores.contrato,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _pin,
            keyboardType: TextInputType.number,
            obscureText: true,
            maxLength: 4,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'PIN', prefixIcon: Icon(Icons.pin_outlined), counterText: ''),
            validator: Validadores.pin,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _nueva,
            obscureText: !_ver,
            decoration: InputDecoration(
              labelText: 'Nueva contraseña',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                icon: Icon(_ver ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                onPressed: () => setState(() => _ver = !_ver),
              ),
            ),
            validator: Validadores.password,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _confirmar,
            obscureText: !_ver,
            decoration: const InputDecoration(labelText: 'Confirmar contraseña', prefixIcon: Icon(Icons.lock_outline_rounded)),
            validator: (v) => v == _nueva.text ? null : 'Las contraseñas no coinciden',
          ),
          const SizedBox(height: 22),
          BotonPrincipal(texto: 'Cambiar contraseña', icono: Icons.check_rounded, cargando: _cargando, onPressed: _guardar),
          const SizedBox(height: 8),
          const Text('¿No recuerdas tu PIN? Acude a ventanilla con tu número de contrato.',
              textAlign: TextAlign.center, style: TextStyle(color: AppTema.textoSuave, fontSize: 12.5)),
        ],
      ),
    );
  }
}
