import 'package:flutter/foundation.dart';

import '../data/api_client.dart';
import '../data/models.dart';
import '../data/session_store.dart';
import '../util/formato.dart';
import '../util/soporte.dart';

enum EstadoApp { arrancando, sinSesion, conSesion }

/// Estado único de la app: sesión + datos de /inicio.
///
/// Regla: si el servidor responde 401 en cualquier momento (código revocado o
/// regenerado por la operadora, pase vencido), la sesión se borra y el cliente
/// regresa a la pantalla de ingreso con un aviso.
class AppState extends ChangeNotifier {
  AppState({
    required this.api,
    required this.store,
    PagoPendienteStore? pagos,
    DemoStore? demo,
    AvisosStore? avisos,
    this.soporte = false,
  })  : pagos = pagos ?? MemoryPagoPendienteStore(),
        demo = demo ?? MemoryDemoStore(),
        avisosStore = avisos ?? MemoryAvisosStore();

  /// Sesión de soporte abierta desde el ERP (ver util/soporte.dart): solo
  /// lectura, en memoria, con la franja arriba. 2026-11-17.
  final bool soporte;

  /// Hasta dónde vio el cliente sus avisos (sobrevive a cerrar la app).
  final AvisosStore avisosStore;
  DateTime? _avisosVistos;
  bool _avisosLeidos = false;

  /// Avisos que llegaron después de la última vez que abrió el centro.
  int get avisosNuevos {
    final vistos = _avisosVistos;
    return (datos?.avisos ?? const <Aviso>[])
        .where((a) => vistos == null || (a.momento?.isAfter(vistos) ?? false))
        .length;
  }

  /// Al abrir el centro de avisos: todo lo que hay queda visto.
  Future<void> marcarAvisosVistos() async {
    final lista = datos?.avisos ?? const <Aviso>[];
    if (lista.isEmpty) return;
    final ultimo = lista.map((a) => a.momento!).reduce((a, b) => a.isAfter(b) ? a : b);
    if (_avisosVistos != null && !ultimo.isAfter(_avisosVistos!)) return;
    _avisosVistos = ultimo;
    await avisosStore.guardar(ultimo.toUtc().toIso8601String());
    notifyListeners();
  }

  Future<void> _leerAvisosVistos() async {
    if (_avisosLeidos) return;
    _avisosLeidos = true;
    final v = await avisosStore.leer();
    _avisosVistos = v == null ? null : DateTime.tryParse(v);
  }

  /// Estado de la demostración guardado en el teléfono (ver PersistenciaDemo).
  final DemoStore demo;

  final ClienteApi api;
  final SessionStore store;

  /// Pago con tarjeta en curso (sobrevive a recargar la página en web).
  final PagoPendienteStore pagos;

  /// Resultado de un pago con tarjeta para mostrar arriba (lo cierra el cliente).
  String? avisoPago;

  EstadoApp estado = EstadoApp.arrancando;
  Inicio? datos;
  String? aviso; // mensaje para la pantalla de ingreso
  String? errorCarga; // error al refrescar con sesión válida
  bool cargando = false;
  String? _token;

  Future<void> arrancar() async {
    _token = await store.leer();
    if (_token == null) {
      estado = EstadoApp.sinSesion;
      notifyListeners();
      return;
    }
    estado = EstadoApp.conSesion;
    notifyListeners();
    await refrescar();
    // En soporte no se retoma ningún pago (además, el servidor no deja).
    if (!soporte) await revisarPagoPendiente();
  }

  /// Lanza [ApiException] para que la pantalla de ingreso muestre el motivo.
  Future<void> entrar(String codigo) async {
    final sesion = await api.entrar(codigo);
    _token = sesion.token;
    await store.guardar(sesion.token);
    aviso = null;
    estado = EstadoApp.conSesion;
    notifyListeners();
    await refrescar();
  }

  Future<void> refrescar() async {
    final token = _token;
    if (token == null) return;
    cargando = true;
    errorCarga = null;
    notifyListeners();
    try {
      await _leerAvisosVistos();
      datos = await api.inicio(token);
    } on SesionTerminada catch (e) {
      await _cerrar(aviso: e.mensaje);
      return;
    } on ApiException catch (e) {
      errorCarga = e.mensaje;
    } finally {
      cargando = false;
      notifyListeners();
    }
  }

  /// Detalle del mueble (imagen, tonos, lo que incluye). No se guarda en el
  /// estado: la imagen es una URL firmada que vence, se pide al abrir.
  Future<DetalleProyecto> detalleProyecto(String proyectoId) async {
    final token = _token;
    if (token == null) throw const SesionTerminada();
    try {
      return await api.detalleProyecto(token, proyectoId);
    } on SesionTerminada catch (e) {
      await _cerrar(aviso: e.mensaje);
      rethrow;
    }
  }

  /// Comprobante de un pago: se pide al abrir el detalle, no se guarda.
  Future<Comprobante> comprobantePago(String pagoId) async {
    final token = _token;
    if (token == null) throw const SesionTerminada();
    try {
      return await api.comprobantePago(token, pagoId);
    } on SesionTerminada catch (e) {
      await _cerrar(aviso: e.mensaje);
      rethrow;
    }
  }

  /// QR de llegada del arquitecto para esta cita (ver [LlegadaCita]).
  Future<LlegadaCita> llegada(String citaId) async {
    final token = _token;
    if (token == null) throw const SesionTerminada();
    try {
      return await api.llegada(token, citaId);
    } on SesionTerminada catch (e) {
      await _cerrar(aviso: e.mensaje);
      rethrow;
    }
  }

  /// "Confirmar que está aquí" (proximidad): ver [ClienteApi.confirmarLlegada].
  Future<RespuestaProximidad> confirmarLlegada(
    String citaId, {
    required double lat,
    required double lng,
    required double precision,
  }) async {
    final token = _token;
    if (token == null) throw const SesionTerminada();
    try {
      return await api.confirmarLlegada(token, citaId, lat: lat, lng: lng, precision: precision);
    } on SesionTerminada catch (e) {
      await _cerrar(aviso: e.mensaje);
      rethrow;
    }
  }

  Future<Uri> urlPdf(String cotizacionId) async {
    final token = _token;
    if (token == null) throw const SesionTerminada();
    try {
      return await api.urlPdf(token, cotizacionId);
    } on SesionTerminada catch (e) {
      await _cerrar(aviso: e.mensaje);
      rethrow;
    }
  }

  /// 2b: firma la cotización formal y vuelve a cargar (para ver "Firmada").
  Future<void> firmarCotizacion(String cotizacionId, String nombre, List<int> firmaPng) async {
    final token = _token;
    if (token == null) throw const SesionTerminada();
    try {
      await api.firmarCotizacion(token, cotizacionId, nombre: nombre, firmaPng: firmaPng);
    } on SesionTerminada catch (e) {
      await _cerrar(aviso: e.mensaje);
      rethrow;
    }
    await refrescar();
  }

  // ---- Abonar con tarjeta (link de Clip) ----

  /// Demostración: abonos a cada oferta adquirida (por cita), solo en
  /// memoria, igual que el anticipo de la demo.
  final Map<String, List<AbonoDemo>> abonosDemo = {};

  List<AbonoDemo> abonosDe(String citaId) => List.unmodifiable(abonosDemo[citaId] ?? const []);

  void registrarAbonoDemo(String citaId, AbonoDemo a) {
    abonosDemo[citaId] = [...?abonosDemo[citaId], a];
    notifyListeners();
  }

  void borrarAbonosDemo(String id) {
    if (abonosDemo.remove(id) != null) notifyListeners();
  }

  /// Al arrancar: los abonos de la demo guardados en el teléfono.
  void restaurarAbonosDemo(Map<String, List<AbonoDemo>> guardados) {
    abonosDemo
      ..clear()
      ..addAll(guardados);
    notifyListeners();
  }

  /// Links ya cerrados en esta sesión (el aviso y el abono se cuentan una vez).
  final Set<String> _linksCerrados = {};

  Future<CotizacionAbono> cotizarAbono(DestinoAbono d, {num? monto, bool liquidar = false}) =>
      _conToken((t) => d.oferta
          ? api.cotizarAbonoOferta(t, d.id, saldo: d.saldo, factura: d.factura, monto: monto, liquidar: liquidar)
          : api.cotizarAbono(t, d.id, monto: monto, liquidar: liquidar));

  /// Genera el link y lo guarda como pendiente ANTES de abrir Clip.
  Future<LinkPagoTarjeta> crearPagoTarjeta(DestinoAbono d, {num? monto, bool liquidar = false}) async {
    final l = await _conToken((t) => d.oferta
        ? api.crearPagoTarjetaOferta(t, d.id, saldo: d.saldo, factura: d.factura, monto: monto, liquidar: liquidar)
        : api.crearPagoTarjeta(t, d.id, monto: monto, liquidar: liquidar));
    await pagos.guardar(PagoPendiente(
      id: l.id,
      ticket: l.ticket,
      compraId: d.id,
      neto: l.cotizacion.neto,
      cobro: l.cotizacion.cobro,
      oferta: d.oferta,
    ));
    return l;
  }

  /// Compra real de opciones de la oferta (2026-10-27).
  Future<CotizacionCompra> cotizarCompra(String citaId, PedidoCompra p) =>
      _conToken((t) => api.cotizarCompra(t, citaId, p));

  /// Registra la compra. Con tarjeta, guarda el link como pendiente ANTES de
  /// abrir Clip (en web Clip puede abrirse en la misma pestaña).
  Future<ResultadoCompra> adquirir(String citaId, PedidoCompra p) async {
    final r = await _conToken((t) => api.adquirir(t, citaId, p));
    final l = r.link;
    if (l != null) {
      await pagos.guardar(PagoPendiente(
        id: l.id,
        ticket: l.ticket,
        compraId: 'compra-${r.compra.id}',
        neto: r.compra.pago,
        cobro: l.cotizacion.cobro,
      ));
    }
    await refrescar();
    return r;
  }

  /// «Pagar ahora» de una compra a meses autorizada: genera el link (o regresa
  /// el que sigue vivo) y lo deja como pago pendiente para revisarlo.
  Future<LinkPagoTarjeta> pagarMsi(String compraId) async {
    final r = await _conToken((t) => api.pagarMsi(t, compraId));
    final l = r.link!;
    await pagos.guardar(PagoPendiente(
      id: l.id,
      ticket: l.ticket,
      compraId: 'compra-${r.compra.id}',
      neto: r.compra.pago,
      cobro: l.cotizacion.cobro,
    ));
    return l;
  }

  /// Pago de la visita en efectivo con el PIN del arquitecto (2026-11-14).
  /// Refresca el inicio (la cita queda con su visita pagada).
  Future<String> pagoVisitaEfectivo(String citaId, {required String pin, required String requestId}) async {
    final m = await _conToken((t) => api.pagoVisitaEfectivo(t, citaId, pin: pin, requestId: requestId));
    await refrescar();
    return m;
  }

  /// Abono en efectivo con el PIN del arquitecto (2026-11-11). Refresca la cuenta.
  Future<String> abonoEfectivo(String proyectoId, {num? monto, bool liquidar = false, required String pin, required String requestId}) async {
    final m = await _conToken((t) => api.abonoEfectivo(t, proyectoId, monto: monto, liquidar: liquidar, pin: pin, requestId: requestId));
    await refrescar();
    return m;
  }

  /// Abono por transferencia con su comprobante (2026-11-11). Refresca la cuenta.
  Future<String> abonoTransferencia(
    String proyectoId, {
    num? monto,
    bool liquidar = false,
    required String requestId,
    required Uint8List bytes,
    required String extension,
  }) async {
    final m = await _conToken((t) => api.abonoTransferencia(t, proyectoId,
        monto: monto, liquidar: liquidar, requestId: requestId, bytes: bytes, extension: extension));
    await refrescar();
    return m;
  }

  /// Sube el comprobante de una transferencia y refresca la cuenta.
  Future<void> subirComprobante(String compraId, Uint8List bytes, String extension) async {
    await _conToken((t) => api.subirComprobante(t, compraId, bytes, extension));
    await refrescar();
  }

  /// "Quiero agendar mi instalación" (mueble listo): un asesor le llamará.
  /// Refresca para que la compra muestre "Solicitud recibida".
  Future<void> solicitarInstalacion(String compraId) async {
    await _conToken((t) => api.solicitarInstalacion(t, compraId));
    await refrescar();
  }

  /// Revisa el pago guardado como pendiente (al arrancar la app).
  Future<EstadoPagoTarjeta?> revisarPagoPendiente() async {
    final p = await pagos.leer();
    if (p == null) return null;
    return revisarPago(p);
  }

  /// Revisa un pago con tarjeta. Si ya terminó (pagado, vencido o cancelado)
  /// deja el aviso, lo olvida y (en la demo) suma el abono; si sigue
  /// pendiente, no cambia nada. Nunca lanza: un fallo de red se reintenta en
  /// la siguiente revisión.
  Future<EstadoPagoTarjeta?> revisarPago(PagoPendiente p) async {
    final token = _token;
    if (token == null) return null;
    final EstadoPagoTarjeta e;
    try {
      e = await api.estadoPagoTarjeta(token, p.id, p.ticket);
    } on SesionTerminada catch (x) {
      await _cerrar(aviso: x.mensaje);
      return null;
    } on ApiException {
      return null;
    }
    if (e.pendiente) return e;
    if ((await pagos.leer())?.id == p.id) await pagos.borrar();
    if (!_linksCerrados.add(p.id)) return e;
    if (e.pagado) {
      // Mientras el ERP no lo registre (fase 1), se muestra como abono de la
      // demostración en el estado de cuenta (oferta o compra).
      if (!e.registrado) {
        abonosDemo[p.compraId] = [
          ...?abonosDemo[p.compraId],
          AbonoDemo(fecha: DateTime.now(), monto: p.neto, metodo: 'Tarjeta', validado: true),
        ];
      }
      avisoPago = e.registrado
          ? 'Recibimos tu pago de ${dinero(p.neto)} con tarjeta. Ya está en tu estado de cuenta.'
          : 'Recibimos tu pago con tarjeta: ${dinero(p.neto)} para tu mueble'
              '${e.recibo != null ? ' (recibo ${e.recibo})' : ''}. '
              'Prueba: todavía no se suma solo a tu estado de cuenta.';
      if (e.registrado) await refrescar();
    } else if (e.estado == 'vencido' || e.estado == 'cancelado') {
      avisoPago = 'Tu link de pago con tarjeta venció sin pagarse. Puedes generar otro cuando quieras.';
    }
    notifyListeners();
    return e;
  }

  /// El cliente decidió no pagar el link en curso.
  Future<void> olvidarPagoPendiente() => pagos.borrar();

  void cerrarAvisoPago() {
    avisoPago = null;
    notifyListeners();
  }

  Future<T> _conToken<T>(Future<T> Function(String token) f) async {
    final token = _token;
    if (token == null) throw const SesionTerminada();
    try {
      return await f(token);
    } on SesionTerminada catch (e) {
      await _cerrar(aviso: e.mensaje);
      rethrow;
    }
  }

  Future<void> salir() => _cerrar();

  Future<void> _cerrar({String? aviso}) async {
    _token = null;
    datos = null;
    errorCarga = null;
    avisoPago = null;
    abonosDemo.clear();
    await demo.borrar();
    // Otro cliente puede entrar en este teléfono: sus avisos empiezan de cero.
    _avisosVistos = null;
    _avisosLeidos = true;
    await avisosStore.borrar();
    // En soporte, el 401 es que venció la hora (o regeneraron el código).
    this.aviso = soporte && aviso != null ? mensajeSoporteTerminado : aviso;
    await store.borrar();
    await pagos.borrar();
    estado = EstadoApp.sinSesion;
    notifyListeners();
  }
}
