// Pedir la firma después del pago (Carlos, 2026-12-18): si el cliente ya pagó
// y su cotización formal existe, la app le pide firmarla.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moblar_clientes/data/api_client.dart';
import 'package:moblar_clientes/data/models.dart';
import 'package:moblar_clientes/data/session_store.dart';
import 'package:moblar_clientes/main.dart';
import 'package:moblar_clientes/state/app_state.dart';
import 'package:moblar_clientes/ui/widgets/firma_pendiente.dart';
import 'package:moblar_clientes/ui/widgets/oferta_visita.dart' show FirmarCotizacionPage;

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'fixtures/inicio_fixture.dart';

/// El fixture de siempre con la cotización q1 (con PDF) marcada por el ERP.
String inicioConFirma({bool pendiente = true, Map<String, dynamic>? firma}) {
  final j = jsonDecode(inicioJson) as Map<String, dynamic>;
  final cots = (j['cotizaciones'] as List).cast<Map<String, dynamic>>();
  cots[0]['firmaPendiente'] = pendiente;
  if (firma != null) cots[0]['firma'] = firma;
  return jsonEncode(j);
}

void main() {
  group('Cotizacion.pideFirma', () {
    Cotizacion cot(Map<String, dynamic> extra) => Cotizacion.fromJson({
          'id': 'q1',
          'tienePdf': true,
          'comprado': true,
          'marca': const {},
          ...extra,
        });

    test('pagó, hay PDF y no ha firmado: pide firma', () {
      expect(cot({'firmaPendiente': true}).pideFirma, isTrue);
    });

    test('sin la marca del ERP, sin PDF o ya firmada: no pide', () {
      expect(cot({}).pideFirma, isFalse);
      expect(cot({'firmaPendiente': true, 'tienePdf': false}).pideFirma, isFalse);
      expect(
        cot({
          'firmaPendiente': true,
          'firma': {'fecha': '2026-12-18T10:00:00Z', 'version': 1},
        }).pideFirma,
        isFalse,
      );
    });
  });

  group('en la app', () {
    late AppState state;
    // Lo que responde /api/cliente/inicio (se cambia a media prueba).
    var cuerpo = '';
    final client = MockClient((r) async => r.url.path == '/api/cliente/inicio'
        ? http.Response.bytes(utf8.encode(cuerpo), 200)
        : http.Response('{}', 404));

    Future<void> abrir(WidgetTester tester, String inicio, {bool soporte = false}) async {
      cuerpo = inicio;
      final store = MemorySessionStore()..token = 'tok-1';
      state = AppState(
        api: ClienteApi(client: client, base: 'https://ejemplo.test', bypass: ''),
        store: store,
        soporte: soporte,
      );
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MoblarClientesApp(state: state));
      await tester.runAsync(state.arrancar);
      await tester.pumpAndSettle();
    }

    testWidgets('al entrar después de pagar se abre «Falta tu firma»; «Más tarde» deja la franja', (tester) async {
      await abrir(tester, inicioConFirma());
      expect(find.byType(PedirFirmaPage), findsOneWidget);
      expect(find.text('Ya registramos tu pago'), findsOneWidget);
      expect(find.textContaining('folio 000135'), findsWidgets);

      await tester.tap(find.byKey(const Key('pedirFirmaDespues')));
      await tester.pumpAndSettle();
      expect(find.byType(PedirFirmaPage), findsNothing);
      expect(find.byKey(const Key('franjaFirmaPendiente')), findsOneWidget);

      // Un refresco en la misma sesión no la vuelve a abrir.
      await tester.runAsync(state.refrescar);
      await tester.pumpAndSettle();
      expect(find.byType(PedirFirmaPage), findsNothing);
      expect(find.byKey(const Key('franjaFirmaPendiente')), findsOneWidget);
    });

    testWidgets('«Leer y firmar ahora» y «Firmar» de la franja abren la firma', (tester) async {
      await abrir(tester, inicioConFirma());
      await tester.tap(find.byKey(const Key('pedirFirmaAhora')));
      await tester.pumpAndSettle();
      expect(find.byType(FirmarCotizacionPage), findsOneWidget);

      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
      // Regresó sin firmar: sigue en «Falta tu firma».
      expect(find.byType(PedirFirmaPage), findsOneWidget);
      await tester.tap(find.byKey(const Key('pedirFirmaDespues')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('franjaFirmar')));
      await tester.pumpAndSettle();
      expect(find.byType(FirmarCotizacionPage), findsOneWidget);
    });

    testWidgets('sin firma pendiente no se pide nada', (tester) async {
      await abrir(tester, inicioConFirma(pendiente: false));
      expect(find.byType(PedirFirmaPage), findsNothing);
      expect(find.byKey(const Key('franjaFirmaPendiente')), findsNothing);
    });

    testWidgets('ya firmada (aunque el ERP la marque): no se pide', (tester) async {
      await abrir(tester, inicioConFirma(firma: {'fecha': '2026-12-18T10:00:00Z', 'version': 1}));
      expect(find.byType(PedirFirmaPage), findsNothing);
      expect(find.byKey(const Key('franjaFirmaPendiente')), findsNothing);
    });

    testWidgets('en la sesión de soporte (solo lectura) no se pide', (tester) async {
      await abrir(tester, inicioConFirma(), soporte: true);
      expect(find.byType(PedirFirmaPage), findsNothing);
      expect(find.byKey(const Key('franjaFirmaPendiente')), findsNothing);
    });

    testWidgets('si el cliente sigue en la pantalla del pago, espera a que regrese', (tester) async {
      await abrir(tester, inicioConFirma(pendiente: false));
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      nav.push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('pantalla del pago'))));
      await tester.pumpAndSettle();

      // Llega el pago y, con él, la firma pendiente.
      cuerpo = inicioConFirma();
      await tester.runAsync(state.refrescar);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('pantalla del pago'), findsOneWidget);
      expect(find.byType(PedirFirmaPage), findsNothing);

      nav.pop();
      await tester.pumpAndSettle();
      // El reintento quedó en un reloj real (el refresco corrió con runAsync).
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1500)));
      await tester.pumpAndSettle();
      expect(find.byType(PedirFirmaPage), findsOneWidget);
    });
  });
}
