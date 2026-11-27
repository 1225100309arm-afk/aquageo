/// Formatos de moneda y fecha (sin paquetes externos).
class Formato {
  Formato._();

  static const List<String> _meses = [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
  ];

  static String moneda(num valor) {
    final negativo = valor < 0;
    final partes = valor.abs().toStringAsFixed(2).split('.');
    final entero = partes[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
    return '${negativo ? '-' : ''}\$$entero.${partes[1]}';
  }

  static String fecha(DateTime f) {
    final l = f.toLocal();
    return '${l.day} ${_meses[l.month - 1]} ${l.year}';
  }

  static String hora(DateTime f) {
    final l = f.toLocal();
    return '${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
  }

  static String fechaHora(DateTime f) => '${fecha(f)} · ${hora(f)}';

  /// "hace 5 min", "hace 2 h", "ayer", o la fecha.
  static String relativo(DateTime f, {DateTime? ahora}) {
    final d = (ahora ?? DateTime.now()).difference(f.toLocal());
    if (d.inMinutes < 1) return 'ahora';
    if (d.inMinutes < 60) return 'hace ${d.inMinutes} min';
    if (d.inHours < 24) return 'hace ${d.inHours} h';
    if (d.inDays == 1) return 'ayer';
    if (d.inDays < 7) return 'hace ${d.inDays} días';
    return fecha(f);
  }

  /// "002010077777777771" -> "002 010 07777777777 1"
  static String clabe(String c) => c.length == 18
      ? '${c.substring(0, 3)} ${c.substring(3, 6)} ${c.substring(6, 17)} ${c.substring(17)}'
      : c;

  static String coordenada(double lat, double lng) =>
      '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}';
}
