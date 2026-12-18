import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import 'oferta_visita.dart' show FirmarCotizacionPage;

/// Pedir la firma después del pago (Carlos, 2026-12-18).
///
/// En cuanto el cliente paga (transferencia con su comprobante, tarjeta
/// confirmada por Clip, efectivo con el PIN del arquitecto o un abono) y su
/// cotización formal ya existe, la app le pide firmarla:
///   - una pantalla completa que se abre sola (una vez por sesión por cada
///     cotización), con «Leer y firmar ahora» o «Más tarde»;
///   - una franja arriba de la pantalla principal que se queda hasta que firme.
/// Si la cotización formal llega después del pago, se pide en cuanto llega.
/// El ERP decide quién debe firmar (`firmaPendiente` en cada cotización).

/// Las cotizaciones que piden firma ahora, en el orden del servidor.
List<Cotizacion> cotizacionesPorFirmar(Inicio datos) => datos.cotizaciones.where((c) => c.pideFirma).toList();

String _cual(Cotizacion c) => c.codigo == null ? 'tu cotización formal' : 'tu cotización formal (folio ${c.codigo})';

/// Abre la firma de [c]. true si firmó.
Future<bool> abrirFirma(BuildContext context, Cotizacion c) async {
  final firmada = await Navigator.of(
    context,
  ).push<bool>(MaterialPageRoute<bool>(builder: (_) => FirmarCotizacionPage(cotizacion: c)));
  if (firmada == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('¡Listo! Tu cotización quedó firmada.')));
  }
  return firmada == true;
}

/// Pantalla que se abre sola después del pago.
class PedirFirmaPage extends StatelessWidget {
  const PedirFirmaPage({super.key, required this.cotizacion, this.firmar});

  final Cotizacion cotizacion;

  /// Inyectable para pruebas: en lugar de abrir la pantalla de firma.
  final Future<bool> Function(BuildContext context)? firmar;

  @override
  Widget build(BuildContext context) {
    final c = cotizacion;
    return Scaffold(
      key: const Key('pedirFirma'),
      appBar: AppBar(automaticallyImplyLeading: false, title: const Text('Falta tu firma')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          children: [
            const Icon(Icons.verified_outlined, size: 56, color: MoblarColors.ahorro),
            const SizedBox(height: 12),
            const Text(
              'Ya registramos tu pago',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: MoblarColors.primaryDark),
            ),
            const SizedBox(height: 10),
            Text(
              'Para empezar a fabricar tu mueble falta un paso: lee ${_cual(c)} y fírmala. '
              'Ahí están las medidas que tomó tu arquitecto, lo que lleva tu mueble y sus condiciones.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, color: MoblarColors.textSecondary),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const Key('pedirFirmaAhora'),
              style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
              onPressed: () async {
                final firmo = firmar != null ? await firmar!(context) : await abrirFirma(context, c);
                if (firmo && context.mounted) Navigator.of(context).pop(true);
              },
              icon: const Icon(Icons.draw_outlined),
              label: const Text('Leer y firmar ahora'),
            ),
            const SizedBox(height: 8),
            TextButton(
              key: const Key('pedirFirmaDespues'),
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Más tarde'),
            ),
            const SizedBox(height: 4),
            const Text(
              'Te lo seguiremos recordando arriba de tu pantalla hasta que firmes.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: MoblarColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Franja de la pantalla principal mientras falte alguna firma.
class FranjaFirmaPendiente extends StatelessWidget {
  const FranjaFirmaPendiente({super.key, required this.cotizaciones});

  final List<Cotizacion> cotizaciones;

  @override
  Widget build(BuildContext context) {
    if (cotizaciones.isEmpty) return const SizedBox.shrink();
    final c = cotizaciones.first;
    const cafe = Color(0xFF92400E);
    final texto = cotizaciones.length > 1
        ? 'Falta tu firma en ${cotizaciones.length} cotizaciones para fabricar tus muebles.'
        : 'Falta tu firma en ${_cual(c)} para fabricar tu mueble.';
    return Material(
      key: const Key('franjaFirmaPendiente'),
      color: MoblarColors.amberSoft,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
        child: Row(
          children: [
            const Icon(Icons.draw_outlined, size: 18, color: cafe),
            const SizedBox(width: 8),
            Expanded(
              child: Text(texto, style: const TextStyle(color: cafe, fontSize: 13)),
            ),
            TextButton(
              key: const Key('franjaFirmar'),
              onPressed: () => abrirFirma(context, c),
              child: const Text('Firmar'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Abre [PedirFirmaPage] sola cuando aparece una cotización por firmar.
///
/// Solo la abre cuando la pantalla principal está al frente: si el cliente
/// sigue en la pantalla del pago, espera a que regrese (así no se cierra por
/// error con el «regresar» de esa pantalla). En la sesión de soporte (solo
/// lectura) no se abre.
class VigilanteFirma extends StatefulWidget {
  const VigilanteFirma({super.key, required this.child, this.reintento = const Duration(seconds: 1)});

  final Widget child;
  final Duration reintento;

  @override
  State<VigilanteFirma> createState() => _VigilanteFirmaState();
}

class _VigilanteFirmaState extends State<VigilanteFirma> {
  AppState? _app;
  bool _abierta = false;
  Timer? _espera;

  /// Cotizaciones cuya pantalla ya se mostró en esta sesión.
  final _mostradas = <String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = AppScope.read(context);
    if (!identical(app, _app)) {
      _app?.removeListener(_revisar);
      _app = app..addListener(_revisar);
      WidgetsBinding.instance.addPostFrameCallback((_) => _revisar());
    }
  }

  @override
  void dispose() {
    _espera?.cancel();
    _app?.removeListener(_revisar);
    super.dispose();
  }

  Cotizacion? _siguiente() {
    final app = _app;
    final datos = app?.datos;
    if (app == null || datos == null || app.soporte) return null;
    for (final c in cotizacionesPorFirmar(datos)) {
      if (!_mostradas.contains(c.id)) return c;
    }
    return null;
  }

  void _revisar() {
    if (!mounted || _abierta || _siguiente() == null) return;
    // Otra pantalla encima (el pago, la firma, la visita): se espera.
    if (ModalRoute.of(context)?.isCurrent == false) {
      _espera ??= Timer(widget.reintento, () {
        _espera = null;
        _revisar();
      });
      return;
    }
    final c = _siguiente()!;
    _mostradas.add(c.id);
    _abierta = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        _abierta = false;
        return;
      }
      await Navigator.of(
        context,
      ).push(MaterialPageRoute<bool>(fullscreenDialog: true, builder: (_) => PedirFirmaPage(cotizacion: c)));
      _abierta = false;
      // Si hay otra cotización por firmar, se ofrece después.
      if (mounted) _revisar();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
