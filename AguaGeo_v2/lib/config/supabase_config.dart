/// Datos de conexión a Supabase.
///
/// 1. Crea tu proyecto en https://supabase.com
/// 2. Project Settings > API: copia "Project URL" y la llave "anon public".
/// 3. Pégalas aquí (sb_publishable_cLCyCv2l7pZwimzCrs31Jw_uSp6g38j).
///
/// También puedes pasarlas al compilar, sin tocar el código:
///   flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co --dart-define=SUPABASE_ANON_KEY=eyJ...
///
/// NUNCA pongas aquí la llave "service_role".
/// Datos de conexión a Supabase.
///
/// La llave "publishable" (o "anon") es pública: la seguridad la dan las reglas RLS.
/// NUNCA pongas aquí la llave "secret" ni la "service_role".
class SupabaseConfig {
  SupabaseConfig._();

  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://hniizxzhczxurowbfzqf.supabase.co',
  );

  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_cLCyCv2l7pZwimzCrs31Jw_uSp6g38j',
  );

  /// Dominio interno para iniciar sesión con número de contrato.
  static const String dominioContrato = 'aquageo.app';

  static bool get configurado =>
      url.startsWith('https://') && !anonKey.startsWith('PEGA_AQUI');
}
