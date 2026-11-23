import 'ubicacion.dart';

/// Fuera del navegador (pruebas, APK sin plugin de ubicación): no hay ubicación.
Future<UbicacionTelefono> ubicacionDelTelefono() async =>
    throw const ErrorUbicacion(FallaUbicacion.noSoportada);
