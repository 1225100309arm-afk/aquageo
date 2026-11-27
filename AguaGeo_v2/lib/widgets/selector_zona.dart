import 'package:flutter/material.dart';

import '../core/tema.dart';
import '../datos/modelos/zona.dart';
import 'comunes.dart';
import 'iconos.dart';

/// Campo que abre una hoja para elegir municipio y zona.
class SelectorZona extends StatelessWidget {
  const SelectorZona({super.key, required this.zonas, required this.seleccionada, required this.onCambio});

  final List<Zona> zonas;
  final Zona? seleccionada;
  final ValueChanged<Zona> onCambio;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppTema.radioChico),
      onTap: () async {
        final z = await mostrarHoja<Zona>(context, _ListaZonas(zonas: zonas));
        if (z != null) onCambio(z);
      },
      child: InputDecorator(
        decoration: const InputDecoration(labelText: 'Zona', prefixIcon: Icon(Icons.place_outlined)),
        child: Text(
          seleccionada?.etiqueta ?? 'Elige tu municipio y zona',
          style: TextStyle(color: seleccionada == null ? AppTema.textoTenue : AppTema.texto),
        ),
      ),
    );
  }
}

class _ListaZonas extends StatefulWidget {
  const _ListaZonas({required this.zonas});
  final List<Zona> zonas;
  @override
  State<_ListaZonas> createState() => _ListaZonasState();
}

class _ListaZonasState extends State<_ListaZonas> {
  String _municipio = Zona.municipios.first;

  @override
  Widget build(BuildContext context) {
    final lista = widget.zonas.where((z) => z.municipio == _municipio).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Elige tu zona', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        SegmentedButton<String>(
          segments: [for (final m in Zona.municipios) ButtonSegment(value: m, label: Text(m.split(' ').first))],
          selected: {_municipio},
          onSelectionChanged: (s) => setState(() => _municipio = s.first),
        ),
        const SizedBox(height: 12),
        if (lista.isEmpty)
          const Padding(padding: EdgeInsets.all(24), child: Text('No hay zonas registradas.', textAlign: TextAlign.center)),
        for (final tipo in TipoZona.values)
          if (lista.any((z) => z.tipo == tipo)) ...[
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Text(tipo.plural.toUpperCase(),
                  style: const TextStyle(fontSize: 11.5, letterSpacing: 1, fontWeight: FontWeight.w800, color: AppTema.textoSuave)),
            ),
            for (final z in lista.where((z) => z.tipo == tipo))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: IconoTinte(Iconos.zona(z.tipo), color: Iconos.colorZona(z.tipo), tamano: 38),
                title: Text(z.nombre, style: const TextStyle(fontWeight: FontWeight.w600)),
                onTap: () => Navigator.pop(context, z),
              ),
          ],
      ],
    );
  }
}
