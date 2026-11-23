// QR de llegada del arquitecto: la llamada al ERP y la tarjeta en la cita.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:moblar_clientes/data/api_client.dart';
import 'package:moblar_clientes/data/models.dart';
import 'package:moblar_clientes/data/session_store.dart';
import 'package:moblar_clientes/state/app_scope.dart';
import 'package:moblar_clientes/state/app_state.dart';
import 'package:moblar_clientes/ui/widgets/llegada_qr.dart';
import 'package:moblar_clientes/util/ubicacion.dart';

import 'fixtures/inicio_fixture.dart';

http.Response _json(Object cuerpo, int status) => http.Response(
      jsonEncode(cuerpo),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

const _qr = 'MOBLAR-LLEGADA|1|11111111-1111-4111-8111-111111111111|0123456789abcdef0123456789abcdef';

ClienteApi _api(Future<http.Response> Function(http.Request) f) =>
    ClienteApi(base: 'https://ejemplo.test', bypass: '', client: MockClient(f));

void main() {
  group('llegada', () {
    test('listo: trae QR y código; pide la ruta correcta con el token', () async {
      late http.Request recibida;
      final api = _api((r) async {
        recibida = r;
        return _json({
          'estado': 'listo',
          'texto': 'Tu arquitecto llegó. Muéstrale este código para que lo escanee.',
          'qr': _qr,
          'codigo': '123456',
          'expira': '2026-10-07T20:00:00Z',
        }, 200);
      });
      final l = await api.llegada('tok', 'c1');
      expect(recibida.url.path, '/api/cliente/citas/c1/llegada');
      expect(recibida.headers['Authorization'], 'Bearer tok');
      expect(l.listo, isTrue);
      expect(l.qr, _qr);
      expect(l.codigo, '123456');
    });

    test('esperando: sin QR', () async {
      final l = await _api((_) async => _json({'estado': 'esperando', 'texto': 'Va en camino', 'qr': null, 'codigo': null}, 200))
          .llegada('tok', 'c1');
      expect(l.estado, 'esperando');
      expect(l.listo, isFalse);
    });

    test('404 (servidor sin la ruta o cita ajena): no se muestra nada', () async {
      final l = await _api((_) async => _json({'error': 'Cita no encontrada.'}, 404)).llegada('tok', 'x');
      expect(l.estado, 'no_aplica');
    });

    test('401 es sesión terminada; 500 es error', () async {
      expect(() => _api((_) async => _json({}, 401)).llegada('tok', 'c1'), throwsA(isA<SesionTerminada>()));
      expect(() => _api((_) async => _json({}, 500)).llegada('tok', 'c1'), throwsA(isA<ErrorServidor>()));
    });

    test('respuesta incompleta no rompe', () {
      final l = LlegadaCita.fromJson(const {'estado': 'listo'});
      expect(l.listo, isFalse, reason: 'sin QR ni código no se muestra un QR vacío');
      expect(LlegadaCita.fromJson(const {}).estado, 'no_aplica');
    });
  });

  group('proximidad: confirmar que está aquí', () {
    test('estado confirmar', () {
      final l = LlegadaCita.fromJson(const {'estado': 'confirmar', 'texto': 'Tu arquitecto dice que ya llegó.'});
      expect(l.confirmar, isTrue);
      expect(l.listo, isFalse);
    });

    test('POST con la ubicación (una vez) a la ruta de la cita', () async {
      late http.Request recibida;
      final api = _api((r) async {
        recibida = r;
        return _json({'resultado': 'ok', 'texto': '¡Listo!', 'distanciaM': 40}, 200);
      });
      final r = await api.confirmarLlegada('tok', 'c1', lat: 19.4, lng: -99.1, precision: 20);
      expect(recibida.method, 'POST');
      expect(recibida.url.path, '/api/cliente/citas/c1/llegada');
      expect(recibida.headers['Authorization'], 'Bearer tok');
      expect(jsonDecode(recibida.body), {'lat': 19.4, 'lng': -99.1, 'precision': 20.0});
      expect(r.ok, isTrue);
      expect(r.texto, '¡Listo!');
    });

    test('lejos: no es error, trae el texto', () async {
      final r = await _api((_) async => _json({'resultado': 'lejos', 'texto': 'Están a 2.4 km.'}, 200))
          .confirmarLlegada('tok', 'c1', lat: 1, lng: 1, precision: 10);
      expect(r.ok, isFalse);
      expect(r.texto, contains('2.4 km'));
    });

    test('errores del servidor: su mensaje; 401 sesión terminada', () async {
      expect(
        () => _api((_) async => _json({'error': 'Demasiados intentos.'}, 429))
            .confirmarLlegada('tok', 'c1', lat: 1, lng: 1, precision: 10),
        throwsA(isA<ErrorServidor>().having((e) => e.mensaje, 'mensaje', 'Demasiados intentos.')),
      );
      expect(
        () => _api((_) async => _json({}, 401)).confirmarLlegada('tok', 'c1', lat: 1, lng: 1, precision: 10),
        throwsA(isA<SesionTerminada>()),
      );
    });

    test('textos de ubicación', () {
      expect(textoFallaUbicacion(FallaUbicacion.permisoNegado), contains('código de 6 dígitos'));
      expect(textoFallaUbicacion(FallaUbicacion.tardo), contains('ventana'));
    });
  });

  group('botón "Confirmar que está aquí"', () {
    late List<Map<String, dynamic>> pedidos;
    late String respuesta;

    Future<AppState> estado() async {
      pedidos = [];
      final client = MockClient((r) async {
        if (r.url.path == '/api/cliente/inicio') return http.Response.bytes(utf8.encode(inicioJson), 200);
        if (r.url.path == '/api/cliente/citas/c1/llegada' && r.method == 'POST') {
          pedidos.add(jsonDecode(r.body) as Map<String, dynamic>);
          return _json({'resultado': respuesta, 'texto': respuesta == 'ok' ? '¡Listo! Muéstrale el código.' : 'Están a 900 m.'}, 200);
        }
        return _json({}, 404);
      });
      final s = AppState(
        api: ClienteApi(client: client, base: 'https://ejemplo.test', bypass: ''),
        store: MemorySessionStore()..token = 'tok',
      );
      await s.arrancar();
      return s;
    }

    Widget envolver(AppState s, Widget hijo) =>
        AppScope(state: s, child: MaterialApp(home: Scaffold(body: Center(child: hijo))));

    testWidgets('cerca: manda la ubicación y avisa para mostrar el QR', (tester) async {
      respuesta = 'ok';
      final s = await tester.runAsync(estado);
      var confirmadas = 0;
      await tester.pumpWidget(envolver(
        s!,
        BotonConfirmarLlegada(
          citaId: 'c1',
          ubicacion: () async => const UbicacionTelefono(lat: 19.4, lng: -99.1, precision: 25),
          onConfirmada: () async => confirmadas++,
        ),
      ));
      await tester.tap(find.byKey(const Key('confirmarLlegada')));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();
      expect(pedidos, [
        {'lat': 19.4, 'lng': -99.1, 'precision': 25.0}
      ]);
      expect(confirmadas, 1);
      expect(find.text('¡Listo! Muéstrale el código.'), findsOneWidget);
    });

    testWidgets('lejos: muestra el texto y no avisa', (tester) async {
      respuesta = 'lejos';
      final s = await tester.runAsync(estado);
      var confirmadas = 0;
      await tester.pumpWidget(envolver(
        s!,
        BotonConfirmarLlegada(
          citaId: 'c1',
          ubicacion: () async => const UbicacionTelefono(lat: 19.4, lng: -99.1, precision: 25),
          onConfirmada: () async => confirmadas++,
        ),
      ));
      await tester.tap(find.byKey(const Key('confirmarLlegada')));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();
      expect(confirmadas, 0);
      expect(find.text('Están a 900 m.'), findsOneWidget);
    });

    testWidgets('permiso negado: explica y no llama al servidor', (tester) async {
      respuesta = 'ok';
      final s = await tester.runAsync(estado);
      await tester.pumpWidget(envolver(
        s!,
        BotonConfirmarLlegada(
          citaId: 'c1',
          ubicacion: () async => throw const ErrorUbicacion(FallaUbicacion.permisoNegado),
        ),
      ));
      await tester.tap(find.byKey(const Key('confirmarLlegada')));
      await tester.pumpAndSettle();
      expect(pedidos, isEmpty);
      expect(find.textContaining('código de 6 dígitos'), findsOneWidget);
    });
  });

  testWidgets('el QR y el código se ven (código partido en 3 + 3)', (tester) async {
    const l = LlegadaCita(estado: 'listo', texto: 'Tu arquitecto llegó.', qr: _qr, codigo: '123456');
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Center(child: VistaQrLlegada(llegada: l)))));
    expect(find.byKey(const Key('qrLlegada')), findsOneWidget);
    expect(find.text('123 456'), findsOneWidget);
  });
}
