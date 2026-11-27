import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/tema.dart';

/// Pide el PIN de 4 dígitos. Devuelve el PIN escrito o null si se cancela.
Future<String?> pedirPin(BuildContext context, {String titulo = 'Confirma con tu PIN'}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _DialogoPin(titulo: titulo),
  );
}

class _DialogoPin extends StatefulWidget {
  const _DialogoPin({required this.titulo});
  final String titulo;
  @override
  State<_DialogoPin> createState() => _DialogoPinState();
}

class _DialogoPinState extends State<_DialogoPin> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTema.radio)),
      title: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: AppTema.tinte(AppTema.primario), shape: BoxShape.circle),
            child: const Icon(Icons.lock_rounded, color: AppTema.primario),
          ),
          const SizedBox(height: 14),
          Text(widget.titulo, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        obscureText: true,
        maxLength: 4,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: const TextStyle(fontSize: 28, letterSpacing: 18, fontWeight: FontWeight.w800),
        decoration: const InputDecoration(counterText: '', hintText: '••••'),
        onChanged: (v) {
          if (v.length == 4) Navigator.pop(context, v);
        },
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar'))],
    );
  }
}
