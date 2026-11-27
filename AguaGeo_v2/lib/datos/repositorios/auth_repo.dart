import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errores.dart';
import '../../config/supabase_config.dart';
import '../modelos/perfil.dart';

/// Autenticación con Supabase Auth.
///
/// Los clientes entran con su NÚMERO DE CONTRATO: internamente se convierte en
/// el correo `<contrato>@aquageo.app`. Los administradores pueden usar su correo.
class AuthRepo {
  AuthRepo(this._db);
  final SupabaseClient _db;

  static String correoDe(String usuario) {
    final u = usuario.trim().toLowerCase();
    return u.contains('@') ? u : '$u@${SupabaseConfig.dominioContrato}';
  }

  User? get usuarioActual => _db.auth.currentUser;

  Stream<AuthState> get cambios => _db.auth.onAuthStateChange;

  /// Cambia la contraseña olvidada usando el número de contrato y el PIN.
  Future<void> recuperarPassword({required String contrato, required String pin, required String nueva}) async {
    final r = await _db.rpc('recuperar_password', params: {
      'p_contrato': contrato.trim(),
      'p_pin': pin,
      'p_nueva': nueva,
    });
    if (r != 'ok') throw ErrorApp(r?.toString() ?? 'No se pudo cambiar la contraseña.');
  }

  Future<void> entrar(String usuario, String password) async {
    await _db.auth.signInWithPassword(email: correoDe(usuario), password: password);
  }

  Future<void> registrar({
    required String contrato,
    required String familia,
    required String password,
    required String pin,
    required String zonaId,
    String? telefono,
  }) async {
    await _db.auth.signUp(
      email: correoDe(contrato),
      password: password,
      data: {
        'contrato': contrato.trim(),
        'familia': familia.trim(),
        'zona_id': zonaId,
        if (telefono != null && telefono.isNotEmpty) 'telefono': telefono,
      },
    );
    if (_db.auth.currentSession != null) {
      await _db.rpc('establecer_pin', params: {'p_pin': pin});
    }
  }

  Future<void> salir() => _db.auth.signOut();

  Future<Perfil?> perfil() async {
    final uid = usuarioActual?.id;
    if (uid == null) return null;
    final m = await _db
        .from('perfiles')
        .select('id, contrato, familia, telefono, rol, zona_id, pin_hash')
        .eq('id', uid)
        .maybeSingle();
    return m == null ? null : Perfil.desdeMapa(m);
  }

  Future<void> actualizarPerfil({String? familia, String? telefono, String? zonaId}) async {
    final uid = usuarioActual!.id;
    await _db.from('perfiles').update({
      if (familia != null) 'familia': familia.trim(),
      if (telefono != null) 'telefono': telefono.isEmpty ? null : telefono,
      if (zonaId != null) 'zona_id': zonaId,
    }).eq('id', uid);
  }

  Future<bool> verificarPin(String pin) async =>
      await _db.rpc('verificar_pin', params: {'p_pin': pin}) as bool;

  Future<void> establecerPin(String pin) => _db.rpc('establecer_pin', params: {'p_pin': pin});

  Future<void> cambiarPassword(String nueva) =>
      _db.auth.updateUser(UserAttributes(password: nueva));
}
