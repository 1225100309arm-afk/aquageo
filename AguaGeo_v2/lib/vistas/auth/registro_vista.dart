import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/errores.dart';
import '../../core/tema.dart';
import '../../core/transiciones.dart';
import '../../core/validadores.dart';
import '../../datos/modelos/zona.dart';
import '../../estado/app_scope.dart';
import '../../widgets/comunes.dart';
import '../../widgets/selector_zona.dart';

class RegistroVista extends StatefulWidget {
  const RegistroVista({super.key});
  @override
  State<RegistroVista> createState() => _RegistroVistaState();
}

class _RegistroVistaState extends State<RegistroVista> {
  final _form = GlobalKey<FormState>();
  final _contrato = TextEditingController();
  final _familia = TextEditingController();
  final _telefono = TextEditingController();
  final _password = TextEditingController();
  final _pin = TextEditingController();
  Zona? _zona;
  bool _cargando = false;

  @override
  void dispose() {
    for (final c in [_contrato, _familia, _telefono, _password, _pin]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _registrar() async {
    if (!_form.currentState!.validate()) return;
    if (_zona == null) {
      avisar(context, 'Elige tu zona.', error: true);
      return;
    }
    setState(() => _cargando = true);
    final s = AppScope.leer(context);
    final nav = Navigator.of(context);
    try {
      await s.auth.registrar(
        contrato: _contrato.text,
        familia: _familia.text,
        password: _password.text,
        pin: _pin.text,
        zonaId: _zona!.id,
        telefono: _telefono.text.replaceAll(RegExp(r'\D'), ''),
      );
      await s.cargar();
      if (!s.activa) {
        await s.entrar(_contrato.text, _password.text);
        await s.auth.establecerPin(_pin.text);
      }
      nav.pop();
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
      appBar: AppBar(title: const Text('Crear cuenta')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 32),
          children: [
            const Text('Registra el contrato de tu familia para consultar y pagar tu servicio.',
                style: TextStyle(color: AppTema.textoSuave)),
            const SizedBox(height: 22),
            TextFormField(
              controller: _contrato,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
              decoration: const InputDecoration(labelText: 'Número de contrato', prefixIcon: Icon(Icons.badge_outlined)),
              validator: Validadores.contrato,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _familia,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Apellido de la familia', prefixIcon: Icon(Icons.family_restroom_rounded)),
              validator: (v) => Validadores.requerido(v, min: 2, campo: 'El apellido'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _telefono,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Teléfono (opcional)', prefixIcon: Icon(Icons.phone_outlined)),
              validator: Validadores.telefono,
            ),
            const SizedBox(height: 14),
            SelectorZona(zonas: zonas, seleccionada: _zona, onCambio: (z) => setState(() => _zona = z)),
            const SizedBox(height: 14),
            TextFormField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Contraseña',
                prefixIcon: Icon(Icons.lock_outline_rounded),
                helperText: 'Mínimo 8 caracteres con letras y números',
              ),
              validator: Validadores.password,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _pin,
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
              decoration: const InputDecoration(
                labelText: 'PIN de 4 dígitos',
                prefixIcon: Icon(Icons.pin_outlined),
                helperText: 'Lo pediremos para confirmar pagos y transferencias',
              ),
              validator: Validadores.pin,
            ),
            const SizedBox(height: 28),
            BotonPrincipal(texto: 'Crear cuenta', icono: Icons.how_to_reg_rounded, cargando: _cargando, onPressed: _registrar),
          ],
        ),
      ),
    );
  }
}
