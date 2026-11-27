import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/supabase_config.dart';
import 'core/tema.dart';
import 'estado/app_scope.dart';
import 'estado/sesion.dart';
import 'servicios/notificador.dart';
import 'vistas/raiz.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.light),
  );
  if (SupabaseConfig.configurado) {
    await Supabase.initialize(url: SupabaseConfig.url, anonKey: SupabaseConfig.anonKey);
  }
  Notificador.iniciar();
  runApp(const AquaGeoApp());
}

class AquaGeoApp extends StatefulWidget {
  const AquaGeoApp({super.key});
  @override
  State<AquaGeoApp> createState() => _AquaGeoAppState();
}

class _AquaGeoAppState extends State<AquaGeoApp> {
  Sesion? _sesion;

  @override
  void initState() {
    super.initState();
    if (SupabaseConfig.configurado) {
      _sesion = Sesion(Supabase.instance.client);
      _sesion!.cargar();
    }
  }

  @override
  void dispose() {
    _sesion?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = MaterialApp(
      title: 'AquaGeo',
      debugShowCheckedModeBanner: false,
      theme: AppTema.claro,
      home: _sesion == null ? const _FaltaConfiguracion() : const Raiz(),
    );
    return _sesion == null ? app : AppScope(sesion: _sesion!, child: app);
  }
}

class _FaltaConfiguracion extends StatelessWidget {
  const _FaltaConfiguracion();
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.settings_suggest_rounded, size: 64, color: AppTema.primario),
              SizedBox(height: 16),
              Text('Falta conectar Supabase', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              SizedBox(height: 8),
              Text(
                'Pega tu Project URL y tu anon key en lib/config/supabase_config.dart '
                '(o usa --dart-define). Los pasos están en el README.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
