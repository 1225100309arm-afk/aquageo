import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Traduce cualquier error técnico a un mensaje claro para el usuario.
String mensajeError(Object e) {
  final texto = e.toString();
  if (texto.contains('SocketException') ||
      texto.contains('ClientException') ||
      texto.contains('Failed host lookup') ||
      texto.contains('Connection reset')) {
    return 'Sin conexión a internet. Revisa tu red e inténtalo de nuevo.';
  }
  if (e is AuthException) {
    final m = e.message.toLowerCase();
    if (m.contains('invalid login') || m.contains('invalid credentials')) {
      return 'Número de contrato o contraseña incorrectos.';
    }
    if (m.contains('already registered') || m.contains('already been registered')) {
      return 'Ese número de contrato ya está registrado.';
    }
    if (m.contains('email not confirmed')) {
      return 'La cuenta no está confirmada. Revisa la configuración de Supabase (Confirm email).';
    }
    return e.message;
  }
  if (e is PostgrestException) {
    // Los RAISE EXCEPTION de nuestras funciones SQL ya vienen en español.
    if (e.code == '23505') return 'Ese registro ya existe.';
    if (e.code == '42501') return 'No tienes permiso para hacer esto.';
    return e.message;
  }
  if (e is StorageException) return 'No se pudo subir la imagen: ${e.message}';
  if (e is SocketException || e is TimeoutException) {
    return 'Sin conexión. Revisa tu internet e inténtalo de nuevo.';
  }
  if (e is ErrorApp) return e.mensaje;
  return 'Ocurrió un error inesperado. Inténtalo de nuevo.';
}

/// Error con mensaje ya listo para mostrarse.
class ErrorApp implements Exception {
  const ErrorApp(this.mensaje);
  final String mensaje;
  @override
  String toString() => mensaje;
}

/// ¿Vale la pena reintentar? Solo errores de red o del servidor (5xx).
bool esReintentable(Object e) {
  if (e is SocketException || e is TimeoutException) return true;
  if (e is PostgrestException) {
    final codigo = int.tryParse(e.code ?? '');
    return codigo != null && codigo >= 500;
  }
  return false;
}
