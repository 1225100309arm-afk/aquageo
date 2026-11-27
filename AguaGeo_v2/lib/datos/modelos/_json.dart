/// Lectores tolerantes para mapas JSON que vienen de Supabase.
double aDouble(Object? v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
double? aDoubleONulo(Object? v) => v == null ? null : aDouble(v);
DateTime aFecha(Object? v) => v == null ? DateTime.now() : DateTime.parse(v as String);
DateTime? aFechaONula(Object? v) => v == null ? null : DateTime.parse(v as String);
