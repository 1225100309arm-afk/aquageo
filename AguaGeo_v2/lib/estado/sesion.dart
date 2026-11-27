import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../datos/modelos/notificacion.dart';
import '../datos/modelos/perfil.dart';
import '../datos/modelos/zona.dart';
import '../datos/repositorios/admin_repo.dart';
import '../datos/repositorios/auth_repo.dart';
import '../datos/repositorios/cuenta_repo.dart';
import '../datos/repositorios/notificaciones_repo.dart';
import '../servicios/notificador.dart';
import '../datos/repositorios/reportes_repo.dart';
import '../datos/repositorios/solicitudes_repo.dart';
import '../datos/repositorios/zonas_repo.dart';
import '../servicios/pasarela_pagos.dart';
import '../servicios/procesador_pagos.dart';

/// Estado global: sesión, perfil, zonas y notificaciones en tiempo real.
class Sesion extends ChangeNotifier {
  Sesion(this.db)
      : auth = AuthRepo(db),
        zonasRepo = ZonasRepo(db),
        solicitudes = SolicitudesRepo(db),
        reportes = ReportesRepo(db),
        cuenta = CuentaRepo(db),
        notifRepo = NotificacionesRepo(db),
        admin = AdminRepo(db) {
    pasarela = PasarelaPagos.crear(db);
    pagos = ProcesadorPagos(cuenta, pasarela);
    _subAuth = auth.cambios.listen((estado) {
      if (estado.event == AuthChangeEvent.signedOut) _limpiar();
    });
  }

  final SupabaseClient db;
  final AuthRepo auth;
  final ZonasRepo zonasRepo;
  final SolicitudesRepo solicitudes;
  final ReportesRepo reportes;
  final CuentaRepo cuenta;
  final NotificacionesRepo notifRepo;
  final AdminRepo admin;
  late final PasarelaPagos pasarela;
  late final ProcesadorPagos pagos;

  StreamSubscription<AuthState>? _subAuth;
  StreamSubscription<List<Notificacion>>? _subNotif;

  Perfil? _perfil;
  List<Zona> _zonas = const [];
  List<Notificacion> _notificaciones = const [];
  final _nuevas = StreamController<Notificacion>.broadcast();

  Perfil? get perfil => _perfil;
  bool _cargando = true;
  bool get cargando => _cargando;
  bool get activa => _perfil != null;
  bool get esAdmin => _perfil?.esAdmin ?? false;
  String get uid => _perfil!.id;
  List<Zona> get zonas => _zonas;
  List<Notificacion> get notificaciones => _notificaciones;
  int get noLeidas => _notificaciones.where((n) => !n.leida).length;

  /// Avisos que llegan mientras la app está abierta (para mostrar un banner).
  Stream<Notificacion> get nuevas => _nuevas.stream;

  Zona? zonaPorId(String? id) {
    for (final z in _zonas) {
      if (z.id == id) return z;
    }
    return null;
  }

  Zona? get miZona => zonaPorId(_perfil?.zonaId);

  /// Se llama al abrir la app y tras iniciar sesión.
  /// Carga rápida: primero el perfil (para entrar luego luego) y las zonas después.
  Future<void> cargar() async {
    try {
      if (auth.usuarioActual != null) {
        _perfil = await auth.perfil().timeout(const Duration(seconds: 8));
        if (_perfil != null) _escucharNotificaciones();
      }
    } catch (_) {
      // Sin red: se muestra el login y se puede reintentar.
    } finally {
      _cargando = false;
      notifyListeners();
    }
    try {
      _zonas = await zonasRepo.todas();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> recargarZonas() async {
    _zonas = await zonasRepo.todas(soloActivas: !esAdmin);
    notifyListeners();
  }

  Future<void> recargarPerfil() async {
    _perfil = await auth.perfil();
    notifyListeners();
  }

  void _escucharNotificaciones() {
    _subNotif?.cancel();
    var primera = true;
    final vistas = <String>{};
    _subNotif = notifRepo.mias(uid).listen((lista) {
      final ordenada = [...lista]..sort((a, b) => b.creadoEn.compareTo(a.creadoEn));
      if (!primera) {
        for (final n in ordenada) {
          if (!vistas.contains(n.id) && !n.leida) {
            _nuevas.add(n);
            Notificador.mostrar(n.titulo, n.cuerpo);
          }
        }
      }
      vistas
        ..clear()
        ..addAll(ordenada.map((n) => n.id));
      primera = false;
      _notificaciones = ordenada;
      notifyListeners();
    }, onError: (_) {});
  }

  Future<void> entrar(String usuario, String password) async {
    await auth.entrar(usuario, password);
    await cargar();
  }

  Future<void> salir() async {
    await auth.salir();
    _limpiar();
  }

  void _limpiar() {
    _subNotif?.cancel();
    _subNotif = null;
    _perfil = null;
    _notificaciones = const [];
    notifyListeners();
  }

  Future<void> marcarLeida(Notificacion n) async {
    if (n.leida) return;
    await notifRepo.marcarLeida(n.id);
  }

  Future<void> marcarTodas() => notifRepo.marcarTodas(uid);

  @override
  void dispose() {
    _subAuth?.cancel();
    _subNotif?.cancel();
    _nuevas.close();
    super.dispose();
  }
}
