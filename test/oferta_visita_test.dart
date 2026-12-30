import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moblar_clientes/data/models.dart';
import 'package:moblar_clientes/ui/widgets/adquirir_oferta.dart';
import 'package:moblar_clientes/ui/widgets/casilla_factura.dart';
import 'package:moblar_clientes/ui/widgets/contacto.dart';
import 'package:moblar_clientes/ui/widgets/lienzo_firma.dart';
import 'package:moblar_clientes/ui/widgets/oferta_visita.dart';
import 'package:moblar_clientes/ui/widgets/pago_visita.dart' show DemoPagosVisita, ResultadoPagoVisita;

/// Esqueleto de la oferta de la visita (paso C). La app solo muestra los
/// números del servidor, no los recalcula.
///  - `json`: servidor anterior, sin desglose de IVA (debe seguir funcionando).
///  - `jsonIva`: servidor actual (clienteOfertaVisita.test.ts, $10,000 antes de
///    IVA, tarifa real de Clip): con factura por omisión y `sinFactura`.
void main() {
  const json = {
    'citaId': 'cita-1',
    'fechaVisita': '2026-10-02T16:00:00.000Z',
    'muebles': ['Clóset'],
    'demo': true,
    'precioContado': 10000,
    'precioLista': 13482.58,
    'mensualidad': 749.04,
    'meses': 18,
    'descuento': 3482.58,
    'descuentoPct': 25.83,
    'imagenDiseno': null,
    'arquitecto': 'Ana López',
    'emitida': '2026-10-02T16:00:00.000Z',
    'vigenteHasta': '2026-10-17T16:00:00.000Z',
    'vigente': true,
    'incluye': ['Proceso de fabricación', 'Materiales', 'Transporte', 'Instalación'],
    'anticipoPct': 40,
    'anticipoContado': 4000,
    'anticipoTarjeta': 4144.21,
    'precioTarjeta': 10360.51,
    'opcionesTarjeta': [
      {'meses': 1, 'total': 10360.51, 'mensualidad': 10360.51, 'cobro': 4144.21, 'liquida': false},
      {'meses': 3, 'total': 10962.54, 'mensualidad': 3654.18, 'cobro': 10962.54, 'liquida': true},
      {'meses': 6, 'total': 11397.29, 'mensualidad': 1899.55, 'cobro': 11397.29, 'liquida': true},
      {'meses': 9, 'total': 11950.19, 'mensualidad': 1327.8, 'cobro': 11950.19, 'liquida': true},
      {'meses': 12, 'total': 12238.57, 'mensualidad': 1019.89, 'cobro': 12238.57, 'liquida': true},
      {'meses': 18, 'total': 13482.58, 'mensualidad': 749.04, 'cobro': 13482.58, 'liquida': true},
    ],
    'transferencia': {
      'banco': 'BBVA',
      'beneficiario': 'MOBLAR (datos de ejemplo)',
      'clabe': '012180001234567891',
      'concepto': 'ANTICIPO-CITA1',
      'ejemplo': true,
    },
  };

  final oferta = OfertaVisita.fromJson(json);

  final jsonIva = <String, dynamic>{
    ...json,
    'subtotal': 10000,
    'iva': 1600,
    'ivaPct': 16,
    'precioContado': 11600,
    'precioLista': 15640.45,
    'mensualidad': 868.92,
    'descuento': 4040.45,
    'descuentoPct': 25.83,
    'anticipoContado': 4640,
    'anticipoTarjeta': 4807.3,
    'precioTarjeta': 12018.24,
    'opcionesTarjeta': [
      {'meses': 1, 'total': 12018.24, 'mensualidad': 12018.24, 'cobro': 4807.3, 'liquida': false},
      {'meses': 3, 'total': 12716.7, 'mensualidad': 4238.9, 'cobro': 12716.7, 'liquida': true},
      {'meses': 6, 'total': 13221.08, 'mensualidad': 2203.52, 'cobro': 13221.08, 'liquida': true},
      {'meses': 9, 'total': 13862.55, 'mensualidad': 1540.29, 'cobro': 13862.55, 'liquida': true},
      {'meses': 12, 'total': 14197.13, 'mensualidad': 1183.1, 'cobro': 14197.13, 'liquida': true},
      {'meses': 18, 'total': 15640.45, 'mensualidad': 868.92, 'cobro': 15640.45, 'liquida': true},
    ],
    'sinFactura': {
      'precioContado': 10000,
      'precioLista': 13483.15,
      'mensualidad': 749.07,
      'meses': 18,
      'descuento': 3483.15,
      'descuentoPct': 25.83,
      'anticipoPct': 40,
      'anticipoContado': 4000,
      'anticipoTarjeta': 4144.23,
      'precioTarjeta': 10360.56,
      'opcionesTarjeta': [
        {'meses': 1, 'total': 10360.56, 'mensualidad': 10360.56, 'cobro': 4144.23, 'liquida': false},
        {'meses': 3, 'total': 10962.68, 'mensualidad': 3654.23, 'cobro': 10962.68, 'liquida': true},
        {'meses': 6, 'total': 11397.48, 'mensualidad': 1899.58, 'cobro': 11397.48, 'liquida': true},
        {'meses': 9, 'total': 11950.48, 'mensualidad': 1327.84, 'cobro': 11950.48, 'liquida': true},
        {'meses': 12, 'total': 12238.9, 'mensualidad': 1019.91, 'cobro': 12238.9, 'liquida': true},
        {'meses': 18, 'total': 13483.15, 'mensualidad': 749.07, 'cobro': 13483.15, 'liquida': true},
      ],
    },
  };
  final ofertaIva = OfertaVisita.fromJson(jsonIva);
  const contacto = Contacto(empresa: 'MOBLAR', telefono: '5512345678', whatsapp: 'https://wa.me/525512345678');

  setUp(() => DemoAnticipos.resultados.value = const {});

  Future<void> tocar(WidgetTester tester, Key key) async {
    final f = find.byKey(key);
    if (f.evaluate().isEmpty) {
      await tester.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).last);
    }
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Future<void> abrir(WidgetTester tester, OfertaVisita o) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [TarjetaOfertaVisita(oferta: o, contacto: contacto, nombre: 'Carlos')],
          ),
        ),
      ),
    );
  }

  group('modelo', () {
    test('lee la oferta tal cual la manda el servidor', () {
      expect(oferta.demo, isTrue);
      expect(oferta.precioLista, 13482.58);
      expect(oferta.mensualidad, 749.04);
      expect(oferta.meses, 18);
      expect(oferta.descuento, 3482.58);
      expect(oferta.precioContado, 10000);
      expect(oferta.imagenDiseno, isNull);
      expect(oferta.incluye, hasLength(4));
      expect(oferta.completa, isTrue);
    });

    test('incompleta si faltan precios (no se muestra)', () {
      expect(OfertaVisita.fromJson(const {'demo': true}).completa, isFalse);
    });

    test('ligada a su cita, con fecha y muebles', () {
      expect(oferta.citaId, 'cita-1');
      expect(oferta.fechaVisita, '2026-10-02T16:00:00.000Z');
      expect(oferta.muebles, ['Clóset']);
      expect(oferta.marca.clave, 'moblar');
    });

    test('Inicio: lista de ofertas (vacía si el servidor no la manda; descarta incompletas)', () {
      final sin = Inicio.fromJson(const {'contacto': {}});
      expect(sin.ofertasVisita, isEmpty);
      final con = Inicio.fromJson({
        'contacto': const {},
        'ofertasVisita': [json, const {'demo': true}],
      });
      expect(con.ofertasVisita, hasLength(1));
      expect(con.ofertasVisita.first.precioLista, 13482.58);
    });
  });

  testWidgets('contado en grande, lo que ahorra y los meses; lista y descuento en el desglose', (tester) async {
    await abrir(tester, oferta);
    expect(find.byKey(const Key('avisoDemo')), findsOneWidget);
    expect(find.text('TU PROPUESTA'), findsOneWidget);
    expect(find.text('Clóset'), findsOneWidget);
    expect(find.textContaining('Propuesta de tu visita del'), findsOneWidget);
    expect(find.byKey(const Key('fotoPendienteOferta')), findsOneWidget);
    // Propuesta A (2026-12-11): una sola cifra a la vista.
    expect(tester.widget<Text>(find.byKey(const Key('precioContadoOferta'))).data, r'$10,000.00');
    expect(find.text(r'Ahorras $3,482.58'), findsOneWidget);
    expect(find.text(r'o 18 meses sin intereses de $749.04'), findsOneWidget);
    expect(find.byKey(const Key('desgloseOferta')), findsNothing);
    expect(find.text(r'$13,482.58'), findsNothing);

    // El desglose, a un toque: lista, descuento y contado.
    await tocar(tester, const Key('verDesgloseOferta'));
    expect(find.text(r'$13,482.58'), findsOneWidget);
    expect(find.text(r'−$3,482.58 (25.8%)'), findsOneWidget);
    expect(find.text('Tu arquitecto: Ana López'), findsOneWidget);
    expect(find.text('Instalación'), findsOneWidget);
    expect(find.text('Preguntar por esta cotización'), findsOneWidget);
    expect(find.text('Vencida'), findsNothing);

    final contado = tester.getTopLeft(find.byKey(const Key('precioContadoOferta'))).dy;
    final msi = tester.getTopLeft(find.byKey(const Key('mensualidadOferta'))).dy;
    final lista = tester.getTopLeft(find.byKey(const Key('precioListaOferta'))).dy;
    expect(contado < msi && msi < lista, isTrue);

    await tocar(tester, const Key('verDesgloseOferta'));
    expect(find.byKey(const Key('desgloseOferta')), findsNothing);
  });

  testWidgets('vencida: etiqueta y pedir actualización', (tester) async {
    await abrir(tester, OfertaVisita.fromJson({...json, 'vigente': false}));
    expect(find.text('Vencida'), findsOneWidget);
    expect(find.text('Pedir cotización actualizada'), findsOneWidget);
  });

  test('mensaje de WhatsApp: etiqueta de cotización con la fecha de la visita', () {
    final m = mensajeOfertaVisita(oferta, 'Carlos');
    expect(m, startsWith('[COTIZACIÓN '));
    expect(m, contains('Carlos'));
    expect(m, contains('que me dejó mi arquitecto en la visita'));
  });

  group('adquirir', () {
    test('el modelo trae el anticipo y la transferencia', () {
      expect(oferta.anticipoPct, 40);
      expect(oferta.anticipoContado, 4000);
      expect(oferta.anticipoTarjeta, 4144.21);
      expect(oferta.precioTarjeta, 10360.51);
      expect(oferta.opcionesTarjeta.map((x) => x.meses), [1, 3, 6, 9, 12, 18]);
      expect(oferta.transferencia?.concepto, 'ANTICIPO-CITA1');
      expect(oferta.adquirible, isTrue);
    });

    test('vencida o sin anticipo: no se puede adquirir desde la app', () {
      expect(OfertaVisita.fromJson({...json, 'vigente': false}).adquirible, isFalse);
      expect(OfertaVisita.fromJson({...json, 'anticipoContado': null}).adquirible, isFalse);
      expect(OfertaVisita.fromJson({...json, 'precioTarjeta': null}).adquirible, isFalse);
    });

    testWidgets('pantalla del anticipo: 40%, montos y tres formas de pago', (tester) async {
      await abrir(tester, oferta);
      await tocar(tester, const Key('adquirirOferta-cita-1'));
      expect(find.byType(AdquirirOfertaPage), findsOneWidget);
      expect(find.text('Para empezar a trabajar en Clóset requerimos el 40% de anticipo.'), findsOneWidget);
      // De contado: 10,000 → anticipo 4,000, saldo 6,000. Tarjeta: sobre la lista.
      expect(find.text(r'$4,000.00'), findsOneWidget);
      expect(find.text(r'$6,000.00'), findsOneWidget);
      expect(find.text(r'$10,360.51'), findsOneWidget);
      expect(find.text(r'$4,144.21'), findsOneWidget);
      expect(find.text(r'$6,216.30'), findsOneWidget);
      // La lista solo construye lo cercano a la pantalla: se baja hasta cada opción.
      for (final k in ['anticipoEfectivo', 'anticipoTransferencia', 'anticipoTarjeta']) {
        await tester.scrollUntilVisible(find.byKey(Key(k)), 200, scrollable: find.byType(Scrollable).last);
        expect(find.byKey(Key(k)), findsOneWidget);
      }
    });

    testWidgets('efectivo con el PIN del arquitecto → Adquirida, con su compra', (tester) async {
      await abrir(tester, oferta);
      await tocar(tester, const Key('adquirirOferta-cita-1'));
      await tocar(tester, const Key('anticipoEfectivo'));
      expect(find.text(r'Entrega $4,000.00 a Ana López'), findsOneWidget);
      await tocar(tester, const Key('turnoArquitecto'));
      for (final d in ['4', '8', '2', '7']) {
        await tocar(tester, Key('pin-$d'));
      }
      await tocar(tester, const Key('pinConfirmar'));

      // De regreso en Cotizaciones: la tarjeta ya está adquirida.
      expect(find.byType(AdquirirOfertaPage), findsNothing);
      expect(find.text('Adquirida'), findsOneWidget);
      expect(find.byKey(const Key('adquirirOferta-cita-1')), findsNothing);
      expect(find.text('Adquiriste: Clóset'), findsOneWidget);
      expect(find.text(r'Precio de contado: $10,000.00'), findsOneWidget);
      expect(find.text(r'Anticipo: $4,000.00 · Efectivo · recibido por Ana López'), findsOneWidget);
      expect(find.text(r'Saldo: $6,000.00'), findsOneWidget);
      // Ya adquirida: sin menú de formas de pago.
      expect(find.byKey(const Key('otrasOpcionesPago')), findsNothing);

      await tocar(tester, const Key('verCompraOferta-cita-1'));
      expect(find.textContaining('ya está en «Mi compra»'), findsOneWidget);
      await tester.tap(find.text('Entendido'));
      await tester.pumpAndSettle();

      await tocar(tester, const Key('reiniciarAnticipo-cita-1'));
      expect(find.text('Adquirida'), findsNothing);
      expect(find.byKey(const Key('adquirirOferta-cita-1')), findsOneWidget);
    });

    testWidgets('transferencia: concepto del anticipo y queda en revisión', (tester) async {
      await abrir(tester, oferta);
      await tocar(tester, const Key('adquirirOferta-cita-1'));
      await tocar(tester, const Key('anticipoTransferencia'));
      expect(find.text('ANTICIPO-CITA1'), findsOneWidget);
      expect(find.textContaining('el pago es del anticipo de tu mueble'), findsOneWidget);
      await tocar(tester, const Key('elegirComprobante'));
      await tocar(tester, const Key('enviarComprobante'));
      expect(find.text(r'Anticipo: $4,000.00 · Transferencia · en revisión'), findsOneWidget);
    });

    testWidgets('tarjeta: un solo pago por omisión, sin abrir ningún link en la demo', (tester) async {
      await abrir(tester, oferta);
      await tocar(tester, const Key('adquirirOferta-cita-1'));
      await tocar(tester, const Key('anticipoTarjeta'));
      expect(find.byKey(const Key('detalleTarjeta')), findsOneWidget);
      // Se despliegan el pago único y nuestros MSI.
      for (final m in [1, 3, 6, 9, 12, 18]) {
        await tester.scrollUntilVisible(
          find.byKey(Key('opcionAnticipo-$m')),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.byKey(Key('opcionAnticipo-$m')), findsOneWidget);
      }
      await tocar(tester, const Key('pagarConClip'));
      expect(find.text(r'Precio con tarjeta: $10,360.51'), findsOneWidget);
      expect(find.text(r'Anticipo: $4,144.21 · Tarjeta, un solo pago · pagado con Clip'), findsOneWidget);
      expect(find.text(r'Saldo: $6,216.30'), findsOneWidget);
    });

    testWidgets('tarjeta a 18 MSI: paga el mueble completo, sin anticipo ni saldo', (tester) async {
      await abrir(tester, oferta);
      await tocar(tester, const Key('adquirirOferta-cita-1'));
      await tocar(tester, const Key('anticipoTarjeta'));
      await tocar(tester, const Key('opcionAnticipo-18'));
      await tester.scrollUntilVisible(
        find.byKey(const Key('resumenPlazo')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      final resumen = find.byKey(const Key('resumenPlazo'));
      expect(find.descendant(of: resumen, matching: find.text('Pagas tu mueble completo en')), findsOneWidget);
      expect(find.descendant(of: resumen, matching: find.text(r'18 × $749.04')), findsOneWidget);
      expect(find.textContaining('No hay anticipo ni saldo pendiente'), findsOneWidget);
      await tocar(tester, const Key('pagarConClip'));
      expect(find.text(r'Precio con tarjeta (18 MSI): $13,482.58'), findsOneWidget);
      expect(find.text(r'Pagado completo: $13,482.58 · Tarjeta, 18 MSI · pagado con Clip'), findsOneWidget);
      expect(find.text(r'Saldo: $0.00 · Liquidado'), findsOneWidget);
    });

    testWidgets('vencida: sin botón de adquirir', (tester) async {
      await abrir(tester, OfertaVisita.fromJson({...json, 'vigente': false}));
      expect(find.byKey(const Key('adquirirOferta-cita-1')), findsNothing);
    });
  });

  testWidgets('otras opciones de pago: contado, un pago y cada plazo con su precio', (tester) async {
    await abrir(tester, oferta);
    expect(find.text('Elegiste: de contado'), findsOneWidget);
    await tocar(tester, const Key('otrasOpcionesPago'));
    expect(find.byKey(const Key('formaPago-0')), findsOneWidget);
    expect(find.text('Efectivo o transferencia · el más bajo'), findsOneWidget);
    expect(find.text('Tarjeta, un solo pago'), findsOneWidget);
    expect(find.text(r'$10,360.51'), findsOneWidget);
    expect(find.text(r'3 × $3,654.18'), findsOneWidget);
    expect(find.text(r'Total $10,962.54'), findsOneWidget);
    expect(find.text(r'18 × $749.04'), findsOneWidget);
    expect(find.text(r'Total $13,482.58'), findsOneWidget);
  });

  group('IVA y factura', () {
    test('servidor anterior: sin desglose ni casilla de factura', () {
      expect(oferta.iva, 0);
      expect(oferta.eligeFactura, isFalse);
      expect(identical(oferta.variante(factura: false), oferta), isTrue);
    });

    test('con factura por omisión; la variante sin factura conserva la cita y la transferencia', () {
      expect(ofertaIva.subtotal, 10000);
      expect(ofertaIva.iva, 1600);
      expect(ofertaIva.precioContado, 11600);
      expect(ofertaIva.conFactura, isTrue);
      expect(ofertaIva.eligeFactura, isTrue);
      final sin = ofertaIva.variante(factura: false);
      expect(sin.conFactura, isFalse);
      expect(sin.iva, 0);
      expect(sin.subtotal, 10000);
      expect(sin.precioContado, 10000);
      expect(sin.precioLista, 13483.15);
      expect(sin.anticipoContado, 4000);
      expect(sin.opcionesTarjeta.last.total, 13483.15);
      expect(sin.citaId, 'cita-1');
      expect(sin.transferencia?.concepto, 'ANTICIPO-CITA1');
      expect(sin.adquirible, isTrue);
      expect(identical(ofertaIva.variante(factura: true), ofertaIva), isTrue);
    });

    testWidgets('por omisión sin IVA; al marcar la factura desglosa el IVA en su renglón', (tester) async {
      await abrir(tester, ofertaIva);
      // Apagada por omisión (2026-12-11): precios sin IVA y sin desglose.
      expect(tester.widget<CasillaFactura>(find.byKey(const Key('facturaOferta'))).value, isFalse);
      expect(find.text('Necesito factura (+IVA 16%)'), findsOneWidget);
      // Sin IVA el desglose empieza cerrado.
      expect(find.byKey(const Key('desgloseOferta')), findsNothing);
      await tocar(tester, const Key('verDesgloseOferta'));
      expect(find.text('Precio de lista'), findsOneWidget);
      expect(find.text(r'$13,483.15'), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const Key('precioContadoOferta'))).data, r'$10,000.00');
      expect(find.byKey(const Key('ivaOferta')), findsNothing);
      expect(find.textContaining('Descuento por no facturar'), findsNothing);

      await tocar(tester, const Key('facturaOferta'));
      expect(find.text('Precio de lista (IVA incluido)'), findsOneWidget);
      expect(find.text(r'$15,640.45'), findsOneWidget);
      final subtotal = find.byKey(const Key('subtotalOferta'));
      final iva = find.byKey(const Key('ivaOferta'));
      expect(find.descendant(of: subtotal, matching: find.text(r'$10,000.00')), findsOneWidget);
      expect(find.descendant(of: iva, matching: find.text('IVA (16%)')), findsOneWidget);
      expect(find.descendant(of: iva, matching: find.text(r'$1,600.00')), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const Key('precioContadoOferta'))).data, r'$11,600.00');
      expect(tester.widget<CasillaFactura>(find.byKey(const Key('facturaOferta'))).value, isTrue);
      // El IVA va en su renglón, debajo del precio del mueble y antes del total.
      final y = tester.getTopLeft(iva).dy;
      expect(tester.getTopLeft(subtotal).dy < y, isTrue);
      expect(y < tester.getTopLeft(find.byKey(const Key('totalContadoOferta'))).dy, isTrue);
    });

    testWidgets('"Necesito factura" apagada: anticipo sin IVA; marcada: con IVA', (tester) async {
      await abrir(tester, ofertaIva);
      await tocar(tester, const Key('adquirirOferta-cita-1'));
      final casilla = find.byKey(const Key('requiereFactura'));
      expect(tester.widget<CasillaFactura>(casilla).value, isFalse);
      Future<void> verTarjeta(String precio) async {
        // La lista es perezosa: bajar hasta el resumen con tarjeta y volver arriba.
        final tarjeta = find.byKey(const Key('resumenTarjeta'));
        await tester.scrollUntilVisible(tarjeta, 200, scrollable: find.byType(Scrollable).last);
        expect(find.descendant(of: tarjeta, matching: find.text(precio)), findsOneWidget);
        await tester.scrollUntilVisible(casilla, -200, scrollable: find.byType(Scrollable).last);
        await tester.pumpAndSettle();
      }

      // Sin factura: 10,000 → anticipo 4,000, saldo 6,000; tarjeta 10,360.56.
      expect(find.text(r'$4,000.00'), findsOneWidget);
      expect(find.text(r'$6,000.00'), findsOneWidget);
      await verTarjeta(r'$10,360.56');

      await tocar(tester, const Key('requiereFactura'));
      expect(tester.widget<CasillaFactura>(casilla).value, isTrue);
      // Con factura: 11,600 → anticipo 4,640, saldo 6,960; tarjeta 12,018.24.
      expect(find.text(r'$4,640.00'), findsOneWidget);
      expect(find.text(r'$6,960.00'), findsOneWidget);
      expect(find.text(r'$4,000.00'), findsNothing);
      await verTarjeta(r'$12,018.24');
    });

    testWidgets('sin factura (por omisión) y en efectivo: la compra queda sin IVA', (tester) async {
      await abrir(tester, ofertaIva);
      await tocar(tester, const Key('adquirirOferta-cita-1'));
      await tocar(tester, const Key('anticipoEfectivo'));
      expect(find.text(r'Entrega $4,000.00 a Ana López'), findsOneWidget);
      await tocar(tester, const Key('turnoArquitecto'));
      for (final d in ['4', '8', '2', '7']) {
        await tocar(tester, Key('pin-$d'));
      }
      await tocar(tester, const Key('pinConfirmar'));
      expect(find.text('Adquirida'), findsOneWidget);
      expect(find.text('Sin factura (sin IVA)'), findsOneWidget);
      expect(find.text(r'Precio de contado: $10,000.00'), findsOneWidget);
      expect(find.text(r'Saldo: $6,000.00'), findsOneWidget);
    });

    testWidgets('con factura a 18 MSI: paga el total con IVA', (tester) async {
      await abrir(tester, ofertaIva);
      await tocar(tester, const Key('facturaOferta'));
      await tocar(tester, const Key('adquirirOferta-cita-1'));
      expect(tester.widget<CasillaFactura>(find.byKey(const Key('requiereFactura'))).value, isTrue);
      await tocar(tester, const Key('anticipoTarjeta'));
      await tocar(tester, const Key('opcionAnticipo-18'));
      await tocar(tester, const Key('pagarConClip'));
      expect(find.text('Con factura (IVA incluido)'), findsOneWidget);
      expect(find.text(r'Pagado completo: $15,640.45 · Tarjeta, 18 MSI · pagado con Clip'), findsOneWidget);
      expect(find.text(r'Saldo: $0.00 · Liquidado'), findsOneWidget);
    });
  });

  group('C5: factura al momento y forma de pago elegida', () {
    testWidgets('sin factura por omisión: precios sin IVA y sin "descuento por no facturar"', (tester) async {
      await abrir(tester, ofertaIva);
      expect(tester.widget<CasillaFactura>(find.byKey(const Key('facturaOferta'))).value, isFalse);
      expect(find.text(r'o 18 meses sin intereses de $749.07'), findsOneWidget);
      await tocar(tester, const Key('verDesgloseOferta'));
      expect(find.text('Precio de lista'), findsOneWidget);
      expect(find.text(r'$13,483.15'), findsOneWidget);
      expect(find.byKey(const Key('subtotalOferta')), findsNothing);
      expect(find.byKey(const Key('ivaOferta')), findsNothing);
      expect(find.byKey(const Key('precioConFacturaOferta')), findsNothing);
      expect(find.byKey(const Key('descuentoFacturaOferta')), findsNothing);
      final contado = find.byKey(const Key('precioContadoOferta'));
      expect(tester.widget<Text>(contado).data, r'$10,000.00');

      // Se marca: el desglose con IVA.
      await tocar(tester, const Key('facturaOferta'));
      expect(tester.widget<Text>(contado).data, r'$11,600.00');
      expect(find.byKey(const Key('ivaOferta')), findsOneWidget);

      // Se desmarca: de vuelta sin IVA.
      await tocar(tester, const Key('facturaOferta'));
      expect(tester.widget<Text>(contado).data, r'$10,000.00');
      expect(find.byKey(const Key('ivaOferta')), findsNothing);
    });

    testWidgets('las opciones de pago cambian con la factura', (tester) async {
      await abrir(tester, ofertaIva);
      await tocar(tester, const Key('otrasOpcionesPago'));
      final msi18 = find.byKey(const Key('formaPago-18'));
      expect(find.descendant(of: msi18, matching: find.text(r'18 × $749.07')), findsOneWidget);
      await tocar(tester, const Key('facturaOferta'));
      expect(find.descendant(of: msi18, matching: find.text(r'18 × $868.92')), findsOneWidget);
    });

    testWidgets('sin factura y 18 MSI en la cotización: llega así a la pantalla de pago', (tester) async {
      await abrir(tester, ofertaIva);
      await tocar(tester, const Key('otrasOpcionesPago'));
      await tocar(tester, const Key('formaPago-18'));
      expect(find.text('Elegiste: 18 meses sin intereses'), findsOneWidget);

      await tocar(tester, const Key('adquirirOferta-cita-1'));
      expect(tester.widget<CasillaFactura>(find.byKey(const Key('requiereFactura'))).value, isFalse);
      // Sin factura: anticipo de contado 4,000.
      expect(find.text(r'$4,000.00'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('formaElegida')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Elegiste: 18 meses sin intereses. También puedes pagar de otra forma.'), findsOneWidget);
      // La tarjeta va primero, antes que el efectivo.
      await tester.scrollUntilVisible(
        find.byKey(const Key('anticipoEfectivo')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(
        tester.getTopLeft(find.byKey(const Key('anticipoTarjeta'))).dy <
            tester.getTopLeft(find.byKey(const Key('anticipoEfectivo'))).dy,
        isTrue,
      );

      // En la tarjeta ya viene seleccionado el plazo de 18 meses.
      await tocar(tester, const Key('anticipoTarjeta'));
      await tester.scrollUntilVisible(
        find.byKey(const Key('resumenPlazo')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      final resumen = find.byKey(const Key('resumenPlazo'));
      expect(find.descendant(of: resumen, matching: find.text(r'18 × $749.07')), findsOneWidget);
      await tocar(tester, const Key('pagarConClip'));
      expect(find.text('Sin factura (sin IVA)'), findsOneWidget);
      expect(find.text(r'Pagado completo: $13,483.15 · Tarjeta, 18 MSI · pagado con Clip'), findsOneWidget);
    });

    testWidgets('de contado (por omisión): la tarjeta queda al final y sin aviso', (tester) async {
      await abrir(tester, ofertaIva);
      await tocar(tester, const Key('adquirirOferta-cita-1'));
      expect(tester.widget<CasillaFactura>(find.byKey(const Key('requiereFactura'))).value, isFalse);
      await tester.scrollUntilVisible(
        find.byKey(const Key('anticipoTarjeta')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.byKey(const Key('formaElegida')), findsNothing);
      expect(
        tester.getTopLeft(find.byKey(const Key('anticipoEfectivo'))).dy <
            tester.getTopLeft(find.byKey(const Key('anticipoTarjeta'))).dy,
        isTrue,
      );
    });

    testWidgets('servidor sin IVA: no hay interruptor de factura', (tester) async {
      await abrir(tester, oferta);
      expect(find.byKey(const Key('facturaOferta')), findsNothing);
    });
  });

  group('A3: varias opciones', () {
    final jsonOpciones = <String, dynamic>{
      ...jsonIva,
      'notasGenerales': 'Incluye instalación',
      'opciones': [
        {...jsonIva, 'numero': 1, 'notas': 'Nogal'},
        {
          ...jsonIva,
          'numero': 2,
          'notas': 'Con luz LED',
          'subtotal': 15000,
          'iva': 2400,
          'precioContado': 17400,
          'anticipoContado': 8700,
          'sinFactura': {...(jsonIva['sinFactura'] as Map<String, dynamic>), 'precioContado': 15000, 'anticipoContado': 7500},
        },
      ],
    };
    final ofertaOpciones = OfertaVisita.fromJson(jsonOpciones);

    test('el modelo lee las opciones; cada una con su llave', () {
      expect(ofertaOpciones.opciones.map((o) => o.opcion), [1, 2]);
      expect(ofertaOpciones.opciones[1].precioContado, 17400);
      expect(ofertaOpciones.opciones[1].notas, 'Con luz LED');
      expect(ofertaOpciones.opciones[1].notasGenerales, 'Incluye instalación');
      expect(ofertaOpciones.opciones[1].citaId, 'cita-1');
      expect(ofertaOpciones.opciones[0].clave, 'cita-1');
      expect(ofertaOpciones.opciones[1].clave, 'cita-1#2');
      expect(ofertaOpciones.opciones[1].variante(factura: false).precioContado, 15000);
      expect(ofertaOpciones.opciones[1].variante(factura: false).clave, 'cita-1#2');
      // Con una sola opción, la oferta es la de siempre (sin pestañas).
      final una = OfertaVisita.fromJson({...jsonIva, 'opciones': [{...jsonIva, 'numero': 1}]});
      expect(una.opciones, isEmpty);
      expect(ofertaIva.clave, 'cita-1');
    });

    test('lee hasta 4 opciones (opcionesMax, igual que el ERP); la quinta no', () {
      final oferta = OfertaVisita.fromJson({
        ...jsonIva,
        'opciones': [
          for (var n = 1; n <= 5; n++) {...jsonIva, 'numero': n},
        ],
      });
      expect(oferta.opciones.map((o) => o.opcion), [1, 2, 3, 4]);
      expect(oferta.opciones.last.clave, 'cita-1#4');
    });

    testWidgets('pestañas: cada opción con su precio y sus notas', (tester) async {
      await abrir(tester, ofertaOpciones);
      expect(find.text('Tu arquitecto te dejó 2 opciones'), findsOneWidget);
      expect(find.byKey(const Key('opcionOferta-1')), findsOneWidget);
      expect(find.byKey(const Key('opcionOferta-2')), findsOneWidget);
      expect(find.text('Nogal'), findsOneWidget);
      expect(find.text('Incluye instalación'), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const Key('precioContadoOferta'))).data, r'$10,000.00');

      await tocar(tester, const Key('opcionOferta-2'));
      expect(find.text('Con luz LED'), findsOneWidget);
      expect(find.text('Nogal'), findsNothing);
      expect(tester.widget<Text>(find.byKey(const Key('precioContadoOferta'))).data, r'$15,000.00');
      expect(find.text('Adquirir la opción 2'), findsOneWidget);
    });

    testWidgets('los botones de opción muestran el precio sin IVA; con factura, con IVA (2026-12-14)', (tester) async {
      await abrir(tester, ofertaOpciones);
      expect(find.text(r'Opción 2 · $15,000.00'), findsOneWidget);
      expect(find.text(r'Opción 2 · $17,400.00'), findsNothing);
      await tocar(tester, const Key('facturaOferta'));
      expect(find.text(r'Opción 2 · $17,400.00'), findsOneWidget);
      expect(find.text(r'Opción 2 · $15,000.00'), findsNothing);
    });

    testWidgets('adquirir la opción 2 no adquiere la 1; se pueden adquirir las dos', (tester) async {
      await abrir(tester, ofertaOpciones);
      await tocar(tester, const Key('opcionOferta-2'));
      await tocar(tester, const Key('adquirirOferta-cita-1#2'));
      await tocar(tester, const Key('anticipoEfectivo'));
      expect(find.text(r'Entrega $7,500.00 a Ana López'), findsOneWidget);
      await tocar(tester, const Key('turnoArquitecto'));
      for (final d in ['4', '8', '2', '7']) {
        await tocar(tester, Key('pin-$d'));
      }
      await tocar(tester, const Key('pinConfirmar'));

      expect(DemoAnticipos.resultados.value.keys, ['cita-1#2']);
      expect(find.text('Adquirida'), findsOneWidget);
      // La opción 1 sigue disponible.
      await tocar(tester, const Key('opcionOferta-1'));
      expect(find.text('Adquirida'), findsNothing);
      expect(find.byKey(const Key('adquirirOferta-cita-1')), findsOneWidget);
    });

    testWidgets('abre en la opción que ya adquirió, no en la 1', (tester) async {
      DemoAnticipos.registrar('cita-1#2', ResultadoAnticipo(metodo: 'efectivo', monto: 1, fecha: DateTime(2026)));
      await abrir(tester, ofertaOpciones);
      expect(find.text('Con luz LED'), findsOneWidget);
      expect(find.text('Adquirida'), findsOneWidget);
      expect(find.text('Adquirir la opción 1'), findsNothing);
    });

    test('la cotización formal se ubica en su opción por el precio', () {
      Cotizacion formal(num precio) =>
          Cotizacion.fromJson({'id': 'p-1', 'citaId': 'cita-1', 'tienePdf': true, 'precio': precio, 'marca': {}});
      final ops = ofertaOpciones.opciones;
      expect(indiceOpcionFormal(ops, formal(15000)), 1, reason: 'antes de IVA');
      expect(indiceOpcionFormal(ops, formal(17400)), 1, reason: 'con IVA');
      expect(indiceOpcionFormal(ops, formal(10000)), 0);
      expect(indiceOpcionFormal(ops, formal(999)), isNull);
      expect(indiceOpcionFormal(ops, null), isNull);
      expect(indiceOpcionFormal([ofertaIva], formal(15000)), isNull, reason: 'una sola opción');
    });

    testWidgets('la cotización formal va solo en la opción que le toca', (tester) async {
      tester.view.physicalSize = const Size(1080, 3400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final formal = Cotizacion.fromJson(const {
        'id': 'p-1',
        'codigo': '000265',
        'citaId': 'cita-1',
        'tienePdf': true,
        'precio': 15000,
        'marca': {},
      });
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [TarjetaOfertaVisita(oferta: ofertaOpciones, contacto: contacto, formal: formal)],
          ),
        ),
      ));
      // Abre en la opción 2, la de la cotización formal, con su firma.
      expect(find.text('Con luz LED'), findsOneWidget);
      expect(find.byKey(const Key('firmarCotizacion-p-1')), findsOneWidget);
      await tocar(tester, const Key('opcionOferta-1'));
      expect(find.byKey(const Key('cotizacionFormalLista')), findsNothing);
      expect(find.byKey(const Key('cotizacionFormalPendiente')), findsNothing);
    });

    testWidgets('se cierra y se abre: cerrada solo enseña el resumen', (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [TarjetaOfertaVisita(oferta: ofertaOpciones, contacto: contacto, abierta: false)],
          ),
        ),
      ));
      expect(find.byKey(const Key('resumenOferta-cita-1')), findsOneWidget);
      expect(find.text('Propuesta de tu visita · 2 opciones'), findsOneWidget);
      expect(find.byKey(const Key('opcionOferta-1')), findsNothing);
      await tester.tap(find.byKey(const Key('resumenOferta-cita-1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('resumenOferta-cita-1')), findsNothing);
      expect(find.byKey(const Key('opcionOferta-1')), findsOneWidget);
      await tester.tap(find.byKey(const Key('plegarOferta-cita-1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('resumenOferta-cita-1')), findsOneWidget);
    });

    test('la visita pagada se abona una sola vez por cita', () {
      DemoPagosVisita.registrar('cita-1', ResultadoPagoVisita(metodo: 'efectivo', fecha: DateTime(2026, 10, 24)));
      addTearDown(() => DemoPagosVisita.resultados.value = const {});
      expect(abonoVisita('cita-1', 500, clave: 'cita-1#2'), 500);
      DemoAnticipos.registrar('cita-1#2', ResultadoAnticipo(metodo: 'efectivo', monto: 1, fecha: DateTime(2026)));
      expect(abonoVisita('cita-1', 500, clave: 'cita-1'), 0, reason: 'ya se abonó en la opción 2');
      expect(abonoVisita('cita-1', 500, clave: 'cita-1#2'), 500, reason: 'la misma opción la conserva');
      expect(citaConCompra('cita-1'), isTrue);
      expect(citaConCompra('cita-9'), isFalse);
    });
  });

  group('paso 2a: tu cotización formal', () {
    Future<void> conFormal(WidgetTester tester, Cotizacion? formal) async {
      tester.view.physicalSize = const Size(1080, 3400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [TarjetaOfertaVisita(oferta: oferta, contacto: contacto, nombre: 'Carlos', formal: formal)],
            ),
          ),
        ),
      );
    }

    testWidgets('mientras el arquitecto no termina: aquí estará', (tester) async {
      await conFormal(tester, null);
      expect(find.byKey(const Key('cotizacionFormalPendiente')), findsOneWidget);
      expect(find.textContaining('Aquí estará tu cotización formal'), findsOneWidget);
    });

    testWidgets('ya en el ERP con su PDF: lista, con folio y para descargar', (tester) async {
      final formal = Cotizacion.fromJson(const {
        'id': 'p-1',
        'codigo': '296754',
        'citaId': 'cita-1',
        'tienePdf': true,
        'comprado': false,
        'marca': {},
      });
      expect(formal.citaId, 'cita-1');
      await conFormal(tester, formal);
      expect(find.byKey(const Key('cotizacionFormalLista')), findsOneWidget);
      expect(find.text('Tu cotización formal ya está lista (folio 296754)'), findsOneWidget);
      expect(find.byKey(const Key('verCotizacionFormal-p-1')), findsOneWidget);
    });

    testWidgets('proyecto sin PDF todavía: sigue pendiente', (tester) async {
      await conFormal(
        tester,
        Cotizacion.fromJson(const {'id': 'p-1', 'citaId': 'cita-1', 'tienePdf': false, 'marca': {}}),
      );
      expect(find.byKey(const Key('cotizacionFormalPendiente')), findsOneWidget);
    });
  });

  group('2b: firma de la cotización formal', () {
    final formal = Cotizacion.fromJson(const {
      'id': 'p-1',
      'codigo': '296754',
      'citaId': 'cita-1',
      'tienePdf': true,
      'marca': {},
    });

    testWidgets('lista y sin firmar: botón para leer y firmar', (tester) async {
      tester.view.physicalSize = const Size(1080, 3400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: ListView(children: [TarjetaCotizacionFormal(formal: formal)])),
      ));
      expect(find.byKey(const Key('firmarCotizacion-p-1')), findsOneWidget);
      expect(find.byKey(const Key('cotizacionFirmada')), findsNothing);
    });

    testWidgets('ya firmada: dice cuándo y no vuelve a pedir firma', (tester) async {
      final firmada = Cotizacion.fromJson(const {
        'id': 'p-1',
        'citaId': 'cita-1',
        'tienePdf': true,
        'firma': {'fecha': '2026-10-26T18:00:00.000Z', 'version': 1},
        'marca': {},
      });
      expect(firmada.firmada, isTrue);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: ListView(children: [TarjetaCotizacionFormal(formal: firmada)])),
      ));
      expect(find.byKey(const Key('cotizacionFirmada')), findsOneWidget);
      expect(find.textContaining('Firmaste tu cotización el'), findsOneWidget);
      expect(find.byKey(const Key('firmarCotizacion-p-1')), findsNothing);
    });

    /// Un trazo con varios puntos dentro del recuadro de la firma.
    Future<void> dibujar(WidgetTester tester) async {
      final lienzo = find.byKey(const Key('lienzoFirma'));
      await tester.ensureVisible(lienzo);
      await tester.pumpAndSettle();
      final g = await tester.startGesture(tester.getCenter(lienzo) - const Offset(80, 20));
      for (var i = 0; i < 12; i++) {
        await g.moveBy(const Offset(12, 3));
        await tester.pump();
      }
      await g.up();
      await tester.pump();
    }

    testWidgets('firmar: aceptar, nombre y firma dibujada; sin eso no se puede', (tester) async {
      tester.view.physicalSize = const Size(1080, 3400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      String? nombreFirmado;
      Uint8List? pngEnviado;
      final pngFalso = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10, 1, 2, 3]);
      int? puntosExportados;
      await tester.pumpWidget(MaterialApp(
        home: FirmarCotizacionPage(
          cotizacion: formal,
          firmar: (n, png) async {
            nombreFirmado = n;
            pngEnviado = png;
          },
          verPdf: () async {},
          exportarFirma: (f) async {
            puntosExportados = f.puntos;
            return pngFalso;
          },
        ),
      ));
      // FilledButton.icon puede ser una subclase privada: se busca por su llave.
      FilledButton boton() => tester.widget<FilledButton>(find.byKey(const Key('confirmarFirma')));
      expect(find.text('Tu cotización formal · folio 296754'), findsOneWidget);
      expect(find.text('Firma aquí con tu dedo'), findsOneWidget);
      expect(boton().onPressed, isNull, reason: 'sin aceptar, nombre ni firma');

      await tester.enterText(find.byKey(const Key('nombreFirma')), '  Ana   López ');
      await tester.pump();
      await tester.tap(find.byKey(const Key('aceptoCotizacion')));
      await tester.pump();
      expect(boton().onPressed, isNull, reason: 'falta dibujar la firma');

      await dibujar(tester);
      expect(find.text('Firma aquí con tu dedo'), findsNothing);
      expect(boton().onPressed, isNotNull);

      // Borrar deja el recuadro vacío y vuelve a pedir la firma.
      await tester.tap(find.byKey(const Key('borrarFirma')));
      await tester.pump();
      expect(boton().onPressed, isNull, reason: 'borró la firma');

      await dibujar(tester);
      await tester.ensureVisible(find.byKey(const Key('confirmarFirma')));
      await tester.tap(find.byKey(const Key('confirmarFirma')));
      await tester.pumpAndSettle();
      expect(nombreFirmado, 'Ana López');
      expect(pngEnviado, pngFalso);
      expect(puntosExportados, greaterThanOrEqualTo(8));
    });

    testWidgets('un toque suelto no cuenta como firma', (tester) async {
      tester.view.physicalSize = const Size(1080, 3400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final c = FirmaController();
      addTearDown(c.dispose);
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: LienzoFirma(controller: c))));
      await tester.tap(find.byKey(const Key('lienzoFirma')));
      await tester.pump();
      expect(c.firmada, isFalse);
    });

    testWidgets('la firma sale como PNG', (tester) async {
      final png = await tester.runAsync(() => firmaPng(
            [
              [const Offset(10, 10), const Offset(60, 40), const Offset(120, 20)],
            ],
            const Size(200, 100),
          ));
      expect(png, isNotNull);
      expect(png!.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
    });
  });
}
