import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'ubicacion.dart';

/// Web: navigator.geolocation con alta precisión, sin usar una lectura vieja.
Future<UbicacionTelefono> ubicacionDelTelefono() {
  final c = Completer<UbicacionTelefono>();
  final web.Geolocation geo;
  try {
    geo = web.window.navigator.geolocation;
  } catch (_) {
    return Future.error(const ErrorUbicacion(FallaUbicacion.noSoportada));
  }
  void ok(web.GeolocationPosition p) {
    if (c.isCompleted) return;
    c.complete(UbicacionTelefono(
      lat: p.coords.latitude.toDouble(),
      lng: p.coords.longitude.toDouble(),
      precision: p.coords.accuracy.toDouble(),
    ));
  }

  void error(web.GeolocationPositionError e) {
    if (c.isCompleted) return;
    c.completeError(ErrorUbicacion(switch (e.code) {
      1 => FallaUbicacion.permisoNegado,
      3 => FallaUbicacion.tardo,
      _ => FallaUbicacion.noDisponible,
    }));
  }

  geo.getCurrentPosition(
    ok.toJS,
    error.toJS,
    web.PositionOptions(enableHighAccuracy: true, timeout: 20000, maximumAge: 0),
  );
  return c.future;
}
