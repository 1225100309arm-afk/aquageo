import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Sistema de diseño de AquaGeo: colores, sombras, radios y tipografía.
class AppTema {
  AppTema._();

  // ---- Marca
  static const Color primario = Color(0xFF0284C7);
  static const Color primarioClaro = Color(0xFF38BDF8);
  static const Color primarioOscuro = Color(0xFF0C4A6E);
  static const Color acento = Color(0xFF0D9488);

  // ---- Superficies y texto
  static const Color fondo = Color(0xFFF1F7FC);
  static const Color superficie = Colors.white;
  static const Color borde = Color(0xFFE2EBF1);
  static const Color texto = Color(0xFF0B2233);
  static const Color textoSuave = Color(0xFF5D7385);
  static const Color textoTenue = Color(0xFF94A7B6);

  // ---- Estados
  static const Color exito = Color(0xFF059669);
  static const Color alerta = Color(0xFFF59E0B);
  static const Color peligro = Color(0xFFDC2626);
  static const Color info = Color(0xFF2563EB);
  static const Color violeta = Color(0xFF7C3AED);

  static Color tinte(Color c) => c.withValues(alpha: 0.12);

  // ---- Degradados
  static const LinearGradient gradiente = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF22D3EE), Color(0xFF0EA5E9), Color(0xFF0369A1)],
    stops: [0, 0.5, 1],
  );

  static const LinearGradient gradienteAdmin = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1E3A5F), Color(0xFF0B2233)],
  );

  static const LinearGradient gradienteExito = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF34D399), Color(0xFF059669)],
  );

  // ---- Sombras y radios
  static const List<BoxShadow> sombra = [
    BoxShadow(color: Color(0x1A0369A1), blurRadius: 22, offset: Offset(0, 8)),
    BoxShadow(color: Color(0x0D0B2233), blurRadius: 3, offset: Offset(0, 1)),
  ];

  static const List<BoxShadow> sombraBoton = [
    BoxShadow(color: Color(0x660EA5E9), blurRadius: 20, offset: Offset(0, 8)),
  ];

  static const double radio = 20;
  static const double radioChico = 14;

  static ThemeData get claro {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primario,
        primary: primario,
        secondary: acento,
        surface: superficie,
        error: peligro,
      ),
      scaffoldBackgroundColor: fondo,
      fontFamily: 'PlusJakartaSans',
    );
    final textos = base.textTheme.apply(
      fontFamily: 'PlusJakartaSans',
      bodyColor: texto,
      displayColor: texto,
    );
    return base.copyWith(
      textTheme: textos,
      appBarTheme: AppBarTheme(
        backgroundColor: fondo,
        foregroundColor: texto,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textos.titleLarge?.copyWith(fontWeight: FontWeight.w800, fontSize: 20),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: superficie,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radioChico),
          borderSide: const BorderSide(color: borde),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radioChico),
          borderSide: const BorderSide(color: borde),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radioChico),
          borderSide: const BorderSide(color: primario, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radioChico),
          borderSide: const BorderSide(color: peligro),
        ),
        labelStyle: const TextStyle(color: textoSuave),
        prefixIconColor: textoSuave,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radioChico)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          foregroundColor: primario,
          side: const BorderSide(color: primarioClaro, width: 1.4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radioChico)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        side: const BorderSide(color: borde),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: texto,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radioChico)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: superficie,
        indicatorColor: primario.withValues(alpha: 0.18),
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => TextStyle(
            fontSize: 12,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: s.contains(WidgetState.selected) ? primario : textoSuave,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(color: s.contains(WidgetState.selected) ? primario : textoTenue),
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}
