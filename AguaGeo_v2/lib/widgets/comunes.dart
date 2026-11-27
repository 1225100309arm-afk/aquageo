import 'package:flutter/material.dart';

import '../core/tema.dart';

/// Tarjeta blanca con sombra suave.
class Tarjeta extends StatelessWidget {
  const Tarjeta({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.onTap, this.color});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color ?? AppTema.superficie,
        borderRadius: BorderRadius.circular(AppTema.radio),
        border: Border.all(color: const Color(0xFFE3EEF6)),
        boxShadow: AppTema.sombra,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTema.radio),
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Ícono dentro de un cuadro redondeado con tinte de color.
class IconoTinte extends StatelessWidget {
  const IconoTinte(this.icono, {super.key, this.color = AppTema.primario, this.tamano = 44});

  final IconData icono;
  final Color color;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(
        color: Color.lerp(color, Colors.black, 0.08),
        borderRadius: BorderRadius.circular(tamano * 0.26),
      ),
      child: Icon(icono, color: Colors.white, size: tamano * 0.48),
    );
  }
}

/// Botón principal con degradado, sombra y estado de carga.
class BotonPrincipal extends StatelessWidget {
  const BotonPrincipal({
    super.key,
    required this.texto,
    required this.onPressed,
    this.icono,
    this.cargando = false,
    this.gradiente = AppTema.gradiente,
  });

  final String texto;
  final VoidCallback? onPressed;
  final IconData? icono;
  final bool cargando;
  final Gradient gradiente;

  @override
  Widget build(BuildContext context) {
    final activo = onPressed != null && !cargando;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: activo || cargando ? 1 : 0.5,
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          gradient: gradiente,
          borderRadius: BorderRadius.circular(AppTema.radioChico),
          boxShadow: activo ? AppTema.sombraBoton : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppTema.radioChico),
            onTap: activo ? onPressed : null,
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: cargando
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2.6, color: Colors.white),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (icono != null) ...[Icon(icono, color: Colors.white, size: 20), const SizedBox(width: 10)],
                          Text(
                            texto,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15.5),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Chip de estado con punto de color.
class ChipEstado extends StatelessWidget {
  const ChipEstado(this.texto, {super.key, required this.color});

  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: AppTema.tinte(color), borderRadius: BorderRadius.circular(30)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(texto, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
        ],
      ),
    );
  }
}

class TituloSeccion extends StatelessWidget {
  const TituloSeccion(this.texto, {super.key, this.accion, this.onAccion});

  final String texto;
  final String? accion;
  final VoidCallback? onAccion;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(texto, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: -0.2)),
          ),
          if (accion != null)
            TextButton(onPressed: onAccion, child: Text(accion!, style: const TextStyle(fontWeight: FontWeight.w700))),
        ],
      ),
    );
  }
}

/// Mensaje para listas vacías.
class Vacio extends StatelessWidget {
  const Vacio({super.key, required this.icono, required this.titulo, this.texto, this.accion});

  final IconData icono;
  final String titulo;
  final String? texto;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(color: AppTema.tinte(AppTema.primario), shape: BoxShape.circle),
              child: Icon(icono, size: 44, color: AppTema.primario),
            ),
            const SizedBox(height: 20),
            Text(titulo, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            if (texto != null) ...[
              const SizedBox(height: 8),
              Text(texto!, textAlign: TextAlign.center, style: const TextStyle(color: AppTema.textoSuave)),
            ],
            if (accion != null) ...[const SizedBox(height: 20), accion!],
          ],
        ),
      ),
    );
  }
}

class Cargando extends StatelessWidget {
  const Cargando({super.key});
  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator(strokeWidth: 2.8, color: AppTema.primario));
}

class ErrorConReintento extends StatelessWidget {
  const ErrorConReintento({super.key, required this.mensaje, required this.onReintentar});
  final String mensaje;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    return Vacio(
      icono: Icons.cloud_off_rounded,
      titulo: 'No pudimos cargar la información',
      texto: mensaje,
      accion: OutlinedButton.icon(
        onPressed: onReintentar,
        icon: const Icon(Icons.refresh_rounded),
        label: const Text('Reintentar'),
      ),
    );
  }
}

/// Fila "etiqueta ........ valor".
class FilaDato extends StatelessWidget {
  const FilaDato(this.etiqueta, this.valor, {super.key, this.fuerte = false});
  final String etiqueta;
  final String valor;
  final bool fuerte;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(etiqueta, style: const TextStyle(color: AppTema.textoSuave))),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              valor,
              textAlign: TextAlign.right,
              style: TextStyle(fontWeight: fuerte ? FontWeight.w800 : FontWeight.w600, fontSize: fuerte ? 16 : 14),
            ),
          ),
        ],
      ),
    );
  }
}

/// Encabezado con degradado y forma curva para pantallas principales.
class EncabezadoOla extends StatelessWidget {
  const EncabezadoOla({super.key, required this.child, this.gradiente = AppTema.gradiente, this.alto = 220});
  final Widget child;
  final Gradient gradiente;
  final double alto;

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: _Ola(),
      child: Container(
        height: alto + MediaQuery.paddingOf(context).top,
        decoration: BoxDecoration(gradient: gradiente),
        child: Stack(
          children: [
            Positioned(
              right: -60,
              top: -40,
              child: _Burbuja(180, Colors.white.withValues(alpha: 0.08)),
            ),
            Positioned(
              left: -30,
              bottom: 10,
              child: _Burbuja(110, Colors.white.withValues(alpha: 0.06)),
            ),
            SafeArea(bottom: false, child: child),
          ],
        ),
      ),
    );
  }
}

class _Burbuja extends StatelessWidget {
  const _Burbuja(this.d, this.c);
  final double d;
  final Color c;
  @override
  Widget build(BuildContext context) =>
      Container(width: d, height: d, decoration: BoxDecoration(color: c, shape: BoxShape.circle));
}

class _Ola extends CustomClipper<Path> {
  @override
  Path getClip(Size s) {
    return Path()
      ..lineTo(0, s.height - 34)
      ..quadraticBezierTo(s.width * 0.25, s.height, s.width * 0.5, s.height - 18)
      ..quadraticBezierTo(s.width * 0.78, s.height - 40, s.width, s.height - 10)
      ..lineTo(s.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// Hoja inferior con estilo uniforme.
Future<T?> mostrarHoja<T>(BuildContext context, Widget contenido) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppTema.superficie,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                margin: const EdgeInsets.only(bottom: 18),
                decoration: BoxDecoration(color: AppTema.borde, borderRadius: BorderRadius.circular(3)),
              ),
            ),
            contenido,
          ],
        ),
      ),
    ),
  );
}

/// Pide confirmación. Devuelve true si el usuario acepta.
Future<bool> confirmar(BuildContext context, {required String titulo, required String mensaje, String si = 'Aceptar'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTema.radio)),
      title: Text(titulo, style: const TextStyle(fontWeight: FontWeight.w800)),
      content: Text(mensaje),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(100, 44)),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(si),
        ),
      ],
    ),
  );
  return r ?? false;
}
