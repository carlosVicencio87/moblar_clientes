/// Ubicación del teléfono del cliente para confirmar que su arquitecto llegó
/// (llegada por proximidad, 2026-11-22).
///
/// Solo se pide cuando el cliente toca "Confirmar que está aquí" (en iPhone el
/// navegador solo la entrega después de un toque). Se manda una vez al ERP y
/// NO se guarda: la base solo conserva la distancia entre los dos teléfonos.
library;

export 'ubicacion_io.dart' if (dart.library.js_interop) 'ubicacion_web.dart' show ubicacionDelTelefono;

class UbicacionTelefono {
  const UbicacionTelefono({required this.lat, required this.lng, required this.precision});

  final double lat;
  final double lng;

  /// Radio de error en metros que reporta el teléfono.
  final double precision;
}

enum FallaUbicacion { permisoNegado, noDisponible, tardo, noSoportada }

class ErrorUbicacion implements Exception {
  const ErrorUbicacion(this.falla);
  final FallaUbicacion falla;

  String get mensaje => textoFallaUbicacion(falla);

  @override
  String toString() => mensaje;
}

String textoFallaUbicacion(FallaUbicacion f) => switch (f) {
      FallaUbicacion.permisoNegado => 'Para confirmar necesitamos tu ubicación. Permítela en tu navegador '
          '(en iPhone: Ajustes › Safari › Ubicación) o pídele a tu arquitecto el código de 6 dígitos.',
      FallaUbicacion.noDisponible => 'Tu teléfono no pudo obtener tu ubicación. Revisa que la ubicación esté '
          'encendida e intenta de nuevo.',
      FallaUbicacion.tardo => 'Tu teléfono tardó demasiado en encontrar tu ubicación. Acércate a una ventana '
          'e intenta de nuevo.',
      FallaUbicacion.noSoportada => 'Este navegador no puede compartir tu ubicación. Pídele a tu arquitecto '
          'el código de 6 dígitos.',
    };
