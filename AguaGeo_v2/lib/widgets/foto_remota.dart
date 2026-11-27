import 'package:flutter/material.dart';

import '../core/tema.dart';
import '../estado/app_scope.dart';

/// Muestra una foto privada de Storage usando un enlace firmado temporal.
class FotoRemota extends StatefulWidget {
  const FotoRemota(this.ruta, {super.key, this.tamano = 84});
  final String ruta;
  final double tamano;

  @override
  State<FotoRemota> createState() => _FotoRemotaState();
}

class _FotoRemotaState extends State<FotoRemota> {
  Future<String>? _url;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _url ??= AppScope.leer(context).reportes.urlFoto(widget.ruta);
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTema.radioChico),
      child: SizedBox(
        width: widget.tamano,
        height: widget.tamano,
        child: FutureBuilder<String>(
          future: _url,
          builder: (context, s) {
            if (!s.hasData) return Container(color: AppTema.borde);
            return GestureDetector(
              onTap: () => showDialog<void>(
                context: context,
                builder: (_) => Dialog(
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTema.radio)),
                  child: InteractiveViewer(child: Image.network(s.data!)),
                ),
              ),
              child: Image.network(
                s.data!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_rounded),
              ),
            );
          },
        ),
      ),
    );
  }
}
