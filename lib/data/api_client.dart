import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config.dart';
import 'models.dart';

/// Errores que la interfaz sabe explicar al cliente.
sealed class ApiException implements Exception {
  const ApiException(this.mensaje);
  final String mensaje;
  @override
  String toString() => mensaje;
}

/// 401 en /sesion: código inexistente o revocado (el servidor no distingue).
class CodigoInvalido extends ApiException {
  const CodigoInvalido(super.mensaje);
}

/// 429: demasiados intentos desde esta red.
class DemasiadosIntentos extends ApiException {
  const DemasiadosIntentos(super.mensaje);
}

/// 401 en cualquier otra ruta: el pase venció o la operadora lo revocó.
class SesionTerminada extends ApiException {
  /// También llega aquí cuando el mismo código se usó para entrar en otro
  /// dispositivo: solo una sesión activa por cliente (2026-09-29).
  const SesionTerminada()
      : super('Tu sesión se cerró: tu código se usó en otro dispositivo o fue '
            'actualizado. Vuelve a entrar con tu código.');
}

class SinConexion extends ApiException {
  const SinConexion()
      : super('No hay conexión. Revisa tu internet e intenta de nuevo.');
}

/// 422 al abonar con tarjeta: el monto no cumple la regla (mínimo, saldo...).
class AbonoInvalido extends ApiException {
  const AbonoInvalido(super.mensaje);
}

class ErrorServidor extends ApiException {
  const ErrorServidor([super.mensaje = 'No pudimos cargar tu información. Intenta de nuevo.']);
}

class Sesion {
  const Sesion({required this.token, required this.nombre});
  final String token;
  final String? nombre;
}

/// Cliente de /api/cliente/* del ERP. Único lugar de la app que habla HTTP.
class ClienteApi {
  ClienteApi({http.Client? client, String? base, String? bypass})
      : _http = client ?? http.Client(),
        _base = (base ?? AppConfig.apiBase).replaceAll(RegExp(r'/+$'), ''),
        _bypass = bypass ?? AppConfig.vercelBypass;

  final http.Client _http;
  final String _base;
  final String _bypass;

  static const _timeout = Duration(seconds: 20);

  /// Ruta de un archivo público del ERP ("/tonos/oporto-mini.webp") → URL
  /// completa. Las URL que ya traen esquema se dejan igual.
  String recurso(String ruta) {
    if (ruta.startsWith('http://') || ruta.startsWith('https://')) return ruta;
    return '$_base${ruta.startsWith('/') ? '' : '/'}$ruta';
  }

  Map<String, String> _headers({String? token, bool json = false}) => {
        'Accept': 'application/json',
        if (json) 'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
        if (_bypass.isNotEmpty) 'x-vercel-protection-bypass': _bypass,
      };

  Future<http.Response> _enviar(Future<http.Response> Function() peticion, {Duration? limite}) async {
    try {
      return await peticion().timeout(limite ?? _timeout);
    } on TimeoutException {
      throw const SinConexion();
    } on http.ClientException {
      // Sin dart:io a propósito (la app también compila para web): en
      // celular, package:http envuelve el SocketException en un
      // ClientException, así que este catch cubre la falta de red en ambos.
      throw const SinConexion();
    }
  }

  Map<String, dynamic> _cuerpo(http.Response r) {
    try {
      final v = jsonDecode(utf8.decode(r.bodyBytes));
      return v is Map<String, dynamic> ? v : const {};
    } on FormatException {
      return const {};
    }
  }

  String? _errorDe(Map<String, dynamic> cuerpo) =>
      cuerpo['error'] is String ? cuerpo['error'] as String : null;

  /// POST /api/cliente/sesion
  Future<Sesion> entrar(String codigo) async {
    final r = await _enviar(() => _http.post(
          Uri.parse('$_base/api/cliente/sesion'),
          headers: _headers(json: true),
          body: jsonEncode({'codigo': codigo}),
        ));
    final cuerpo = _cuerpo(r);
    switch (r.statusCode) {
      case 200:
        final token = cuerpo['token'];
        if (token is! String || token.isEmpty) throw const ErrorServidor();
        final cliente = cuerpo['cliente'];
        return Sesion(
          token: token,
          nombre: cliente is Map && cliente['nombre'] is String ? cliente['nombre'] as String : null,
        );
      case 401:
        throw CodigoInvalido(_errorDe(cuerpo) ??
            'El código no es correcto. Revísalo o pide uno nuevo a atención a clientes.');
      case 429:
        throw DemasiadosIntentos(_errorDe(cuerpo) ??
            'Demasiados intentos. Espera unos minutos e intenta de nuevo.');
      default:
        throw ErrorServidor(_errorDe(cuerpo) ?? const ErrorServidor().mensaje);
    }
  }

  /// GET /api/cliente/inicio
  Future<Inicio> inicio(String token) async {
    final r = await _enviar(() => _http.get(
          Uri.parse('$_base/api/cliente/inicio'),
          headers: _headers(token: token),
        ));
    if (r.statusCode == 401) throw const SesionTerminada();
    final cuerpo = _cuerpo(r);
    if (r.statusCode != 200) throw ErrorServidor(_errorDe(cuerpo) ?? const ErrorServidor().mensaje);
    return Inicio.fromJson(cuerpo);
  }

  /// GET /api/cliente/cotizaciones/:id/pdf → URL firmada (vence en minutos:
  /// se pide justo antes de abrirla, nunca se guarda).
  /// GET /api/cliente/pagos/:id/comprobante
  Future<Comprobante> comprobantePago(String token, String pagoId) async {
    final r = await _enviar(() => _http.get(
          Uri.parse('$_base/api/cliente/pagos/$pagoId/comprobante'),
          headers: _headers(token: token),
        ));
    if (r.statusCode == 401) throw const SesionTerminada();
    final cuerpo = _cuerpo(r);
    if (r.statusCode == 404) {
      throw const ErrorServidor('Este pago no tiene comprobante disponible.');
    }
    final url = cuerpo['url'];
    if (r.statusCode != 200 || url is! String) {
      throw ErrorServidor(_errorDe(cuerpo) ?? const ErrorServidor().mensaje);
    }
    return Comprobante(url: Uri.parse(url), esPdf: cuerpo['tipo'] == 'pdf');
  }

  /// GET /api/cliente/proyectos/:id/detalle
  Future<DetalleProyecto> detalleProyecto(String token, String proyectoId) async {
    final r = await _enviar(() => _http.get(
          Uri.parse('$_base/api/cliente/proyectos/$proyectoId/detalle'),
          headers: _headers(token: token),
        ));
    if (r.statusCode == 401) throw const SesionTerminada();
    final cuerpo = _cuerpo(r);
    if (r.statusCode == 404) {
      throw const ErrorServidor('No encontramos el detalle de este mueble.');
    }
    if (r.statusCode != 200) {
      throw ErrorServidor(_errorDe(cuerpo) ?? const ErrorServidor().mensaje);
    }
    return DetalleProyecto.fromJson(cuerpo);
  }

  /// GET /api/cliente/citas/:id/llegada — se consulta seguido mientras el
  /// arquitecto va en camino; nunca se guarda.
  Future<LlegadaCita> llegada(String token, String citaId) async {
    final r = await _enviar(() => _http.get(
          Uri.parse('$_base/api/cliente/citas/$citaId/llegada'),
          headers: _headers(token: token),
        ));
    if (r.statusCode == 401) throw const SesionTerminada();
    final cuerpo = _cuerpo(r);
    // 404: servidor sin la ruta todavía o cita ajena → simplemente no se muestra nada.
    if (r.statusCode == 404) return const LlegadaCita(estado: 'no_aplica', texto: '');
    if (r.statusCode != 200) {
      throw ErrorServidor(_errorDe(cuerpo) ?? const ErrorServidor().mensaje);
    }
    return LlegadaCita.fromJson(cuerpo);
  }

  /// POST /api/cliente/citas/:id/llegada — "Confirmar que está aquí": manda la
  /// ubicación del teléfono UNA vez; el servidor la compara con la del
  /// arquitecto y no la guarda.
  Future<RespuestaProximidad> confirmarLlegada(
    String token,
    String citaId, {
    required double lat,
    required double lng,
    required double precision,
  }) async {
    final r = await _enviar(() => _http.post(
          Uri.parse('$_base/api/cliente/citas/$citaId/llegada'),
          headers: _headers(token: token, json: true),
          body: jsonEncode({'lat': lat, 'lng': lng, 'precision': precision}),
        ));
    if (r.statusCode == 401) throw const SesionTerminada();
    final cuerpo = _cuerpo(r);
    final resp = RespuestaProximidad.fromJson(cuerpo);
    if (r.statusCode != 200 || resp.resultado.isEmpty) {
      throw ErrorServidor(_errorDe(cuerpo) ?? 'No pudimos confirmar la llegada. Intenta de nuevo.');
    }
    return resp;
  }

  Future<Uri> urlPdf(String token, String cotizacionId) async {
    final r = await _enviar(() => _http.get(
          Uri.parse('$_base/api/cliente/cotizaciones/$cotizacionId/pdf'),
          headers: _headers(token: token),
        ));
    if (r.statusCode == 401) throw const SesionTerminada();
    final cuerpo = _cuerpo(r);
    if (r.statusCode == 404) {
      throw const ErrorServidor('Esta cotización todavía no tiene documento disponible.');
    }
    final url = cuerpo['url'];
    if (r.statusCode != 200 || url is! String) {
      throw ErrorServidor(_errorDe(cuerpo) ?? const ErrorServidor().mensaje);
    }
    return Uri.parse(url);
  }

  /// POST /api/cliente/cotizaciones/:id/firmar — 2b: el cliente firma su
  /// cotización formal con su nombre y la firma dibujada (PNG). Regresa la
  /// fecha de la firma (ISO).
  Future<String> firmarCotizacion(
    String token,
    String cotizacionId, {
    required String nombre,
    required List<int> firmaPng,
  }) async {
    final r = await _enviar(() => _http.post(
          Uri.parse('$_base/api/cliente/cotizaciones/$cotizacionId/firmar'),
          headers: _headers(token: token, json: true),
          body: jsonEncode({
            'nombre': nombre,
            'acepto': true,
            'firma': 'data:image/png;base64,${base64Encode(firmaPng)}',
          }),
        ));
    if (r.statusCode == 401) throw const SesionTerminada();
    final cuerpo = _cuerpo(r);
    final firma = cuerpo['firma'];
    if (r.statusCode != 200 || firma is! Map || firma['fecha'] is! String) {
      throw ErrorServidor(_errorDe(cuerpo) ?? 'No pudimos registrar tu firma. Intenta de nuevo.');
    }
    return firma['fecha'] as String;
  }

  /// POST /api/cliente/proyectos/:id/instalacion — "Quiero agendar mi
  /// instalación" (mueble listo): un asesor le llama. Regresa cuándo quedó la
  /// solicitud (ISO). Si ya la había pedido, regresa la misma.
  Future<String> solicitarInstalacion(String token, String compraId) async {
    final r = await _enviar(() => _http.post(
          Uri.parse('$_base/api/cliente/proyectos/$compraId/instalacion'),
          headers: _headers(token: token, json: true),
          body: '{}',
        ));
    if (r.statusCode == 401) throw const SesionTerminada();
    final cuerpo = _cuerpo(r);
    final at = cuerpo['solicitadaAt'];
    if (r.statusCode != 200 || at is! String) {
      throw ErrorServidor(_errorDe(cuerpo) ?? 'No pudimos enviar tu solicitud. Intenta de nuevo.');
    }
    return at;
  }

  /// POST /api/cliente/proyectos/:id/pago-tarjeta — con [cotizar] solo el
  /// desglose; sin él, el servidor genera el link de Clip.
  Future<Map<String, dynamic>> _pagoTarjeta(
    String token,
    String ruta, {
    num? monto,
    required bool liquidar,
    required bool cotizar,
    Map<String, Object> extra = const {},
  }) async {
    final r = await _enviar(() => _http.post(
          Uri.parse('$_base/api/cliente/$ruta/pago-tarjeta'),
          headers: _headers(token: token, json: true),
          body: jsonEncode({
            'monto': ?monto,
            'liquidar': liquidar,
            'cotizar': cotizar,
            ...extra,
          }),
        ));
    if (r.statusCode == 401) throw const SesionTerminada();
    final cuerpo = _cuerpo(r);
    if (r.statusCode == 422) throw AbonoInvalido(_errorDe(cuerpo) ?? 'Revisa el monto.');
    if (r.statusCode == 404) {
      throw ErrorServidor(_errorDe(cuerpo) ?? 'El pago con tarjeta no está disponible para esta compra.');
    }
    if (r.statusCode != 200) {
      throw ErrorServidor(_errorDe(cuerpo) ?? 'No pudimos generar tu pago. Intenta de nuevo.');
    }
    return cuerpo;
  }

  Future<CotizacionAbono> cotizarAbono(String token, String compraId, {num? monto, bool liquidar = false}) async =>
      CotizacionAbono.fromJson(
        await _pagoTarjeta(token, 'proyectos/$compraId', monto: monto, liquidar: liquidar, cotizar: true),
      );

  Future<LinkPagoTarjeta> crearPagoTarjeta(String token, String compraId, {num? monto, bool liquidar = false}) =>
      _link(_pagoTarjeta(token, 'proyectos/$compraId', monto: monto, liquidar: liquidar, cotizar: false));

  /// Demostración: abono a la oferta de la visita ya adquirida (la compra aún
  /// no existe en el ERP). Manda el saldo que ve la app; el servidor lo topa.
  Future<CotizacionAbono> cotizarAbonoOferta(
    String token,
    String citaId, {
    required num saldo,
    required bool factura,
    num? monto,
    bool liquidar = false,
  }) async =>
      CotizacionAbono.fromJson(await _pagoTarjeta(
        token,
        'citas/$citaId',
        monto: monto,
        liquidar: liquidar,
        cotizar: true,
        extra: {'saldo': saldo, 'factura': factura},
      ));

  Future<LinkPagoTarjeta> crearPagoTarjetaOferta(
    String token,
    String citaId, {
    required num saldo,
    required bool factura,
    num? monto,
    bool liquidar = false,
  }) =>
      _link(_pagoTarjeta(
        token,
        'citas/$citaId',
        monto: monto,
        liquidar: liquidar,
        cotizar: false,
        extra: {'saldo': saldo, 'factura': factura},
      ));

  Future<LinkPagoTarjeta> _link(Future<Map<String, dynamic>> respuesta) async {
    final l = LinkPagoTarjeta.fromJson(await respuesta);
    if (l.id.isEmpty || !l.url.startsWith('https://') || l.ticket.isEmpty) {
      throw const ErrorServidor('No pudimos generar tu pago. Intenta de nuevo.');
    }
    return l;
  }

  /// POST /api/cliente/citas/:id/adquirir — compra real de opciones.
  Future<Map<String, dynamic>> _adquirir(String token, String citaId, PedidoCompra p, {required bool cotizar}) async {
    final r = await _enviar(() => _http.post(
          Uri.parse('$_base/api/cliente/citas/$citaId/adquirir'),
          headers: _headers(token: token, json: true),
          body: jsonEncode(p.toJson(cotizar: cotizar)),
        ));
    if (r.statusCode == 401) throw const SesionTerminada();
    final cuerpo = _cuerpo(r);
    if (r.statusCode == 422) throw AbonoInvalido(_errorDe(cuerpo) ?? 'Revisa lo que elegiste.');
    if (r.statusCode != 200) {
      throw ErrorServidor(_errorDe(cuerpo) ?? 'No pudimos registrar tu compra. Intenta de nuevo.');
    }
    return cuerpo;
  }

  Future<CotizacionCompra> cotizarCompra(String token, String citaId, PedidoCompra p) async =>
      CotizacionCompra.fromJson(await _adquirir(token, citaId, p, cotizar: true));

  Future<ResultadoCompra> adquirir(String token, String citaId, PedidoCompra p) async {
    final j = await _adquirir(token, citaId, p, cotizar: false);
    final compra = j['compra'] is Map<String, dynamic> ? CompraOferta.fromJson(j['compra'] as Map<String, dynamic>) : null;
    if (compra == null || compra.id.isEmpty) {
      throw const ErrorServidor('No pudimos registrar tu compra. Intenta de nuevo.');
    }
    final l = j['link'];
    LinkPagoTarjeta? link;
    if (l is Map<String, dynamic>) {
      link = LinkPagoTarjeta.fromJson({...j, ...l, 'neto': j['pago']});
      if (link.id.isEmpty || !link.url.startsWith('https://') || link.ticket.isEmpty) {
        throw const ErrorServidor('No pudimos generar tu pago. Intenta de nuevo.');
      }
    }
    return ResultadoCompra(compra: compra, link: link);
  }

  /// POST /api/cliente/compras/:id/pagar-msi — «Pagar ahora» de una compra a
  /// meses ya autorizada (2026-11-10). El link se genera aquí, con los montos
  /// autorizados, y dura 30 minutos.
  Future<ResultadoCompra> pagarMsi(String token, String compraId) async {
    final r = await _enviar(() => _http.post(
          Uri.parse('$_base/api/cliente/compras/$compraId/pagar-msi'),
          headers: _headers(token: token, json: true),
          body: '{}',
        ));
    if (r.statusCode == 401) throw const SesionTerminada();
    final j = _cuerpo(r);
    final compra = j['compra'] is Map<String, dynamic> ? CompraOferta.fromJson(j['compra'] as Map<String, dynamic>) : null;
    final l = j['link'];
    if (r.statusCode != 200 || compra == null || l is! Map<String, dynamic>) {
      throw ErrorServidor(_errorDe(j) ?? 'No pudimos generar tu link de pago. Intenta de nuevo.');
    }
    final link = LinkPagoTarjeta.fromJson({...l, 'neto': compra.pago, 'cobro': compra.cobro ?? compra.pago});
    if (link.id.isEmpty || !link.url.startsWith('https://') || link.ticket.isEmpty) {
      throw const ErrorServidor('No pudimos generar tu link de pago. Intenta de nuevo.');
    }
    return ResultadoCompra(compra: compra, link: link);
  }

  /// Comprobante de una transferencia (2026-10-28), en tres pasos:
  /// 1) el ERP da una URL firmada; 2) el archivo sube DIRECTO al almacenamiento;
  /// 3) el ERP confirma que llegó y lo pone en la compra (Pagos lo ve).
  Future<void> subirComprobante(String token, String compraId, Uint8List bytes, String extension) async {
    final ruta = Uri.parse('$_base/api/cliente/compras/$compraId/comprobante');
    const fallo = 'No pudimos subir tu comprobante. Intenta de nuevo.';
    final r = await _enviar(() => _http.post(
          ruta,
          headers: _headers(token: token, json: true),
          body: jsonEncode({'extension': extension}),
        ));
    if (r.statusCode == 401) throw const SesionTerminada();
    final cuerpo = _cuerpo(r);
    if (r.statusCode != 200) throw ErrorServidor(_errorDe(cuerpo) ?? fallo);
    final url = cuerpo['url'];
    final guardado = cuerpo['ruta'];
    if (url is! String || !url.startsWith('http') || guardado is! String) throw const ErrorServidor(fallo);
    final subida = await _enviar(
      () => _http.put(Uri.parse(url), headers: {'Content-Type': tipoComprobante(extension)}, body: bytes),
      limite: const Duration(minutes: 2),
    );
    if (subida.statusCode < 200 || subida.statusCode >= 300) throw const ErrorServidor(fallo);
    final c = await _enviar(() => _http.post(
          ruta,
          headers: _headers(token: token, json: true),
          body: jsonEncode({'ruta': guardado}),
        ));
    if (c.statusCode == 401) throw const SesionTerminada();
    if (c.statusCode != 200) throw ErrorServidor(_errorDe(_cuerpo(c)) ?? fallo);
  }

  /// POST /api/cliente/citas/:id/pago-visita — el pago de la visita en
  /// EFECTIVO confirmado con el PIN del arquitecto (2026-11-14). Regresa el
  /// mensaje del ERP. El monto lo pone el ERP (costo de la cita).
  Future<String> pagoVisitaEfectivo(
    String token,
    String citaId, {
    required String pin,
    required String requestId,
  }) async {
    final r = await _enviar(() => _http.post(
          Uri.parse('$_base/api/cliente/citas/$citaId/pago-visita'),
          headers: _headers(token: token, json: true),
          body: jsonEncode({'pin': pin, 'requestId': requestId}),
        ));
    if (r.statusCode == 401) throw const SesionTerminada();
    final j = _cuerpo(r);
    if (r.statusCode != 200) throw ErrorServidor(_errorDe(j) ?? 'No pudimos registrar el pago de tu visita. Intenta de nuevo.');
    return (j['mensaje'] as String?) ?? 'Listo: registramos el pago de tu visita.';
  }

  /// POST /api/cliente/proyectos/:id/abonos — abono en EFECTIVO confirmado con
  /// el PIN del arquitecto (2026-11-11). Regresa el mensaje del ERP.
  Future<String> abonoEfectivo(
    String token,
    String proyectoId, {
    num? monto,
    bool liquidar = false,
    required String pin,
    required String requestId,
  }) async {
    final r = await _enviar(() => _http.post(
          Uri.parse('$_base/api/cliente/proyectos/$proyectoId/abonos'),
          headers: _headers(token: token, json: true),
          body: jsonEncode({
            'metodo': 'efectivo',
            if (monto != null && !liquidar) 'monto': monto,
            'liquidar': liquidar,
            'pin': pin,
            'requestId': requestId,
          }),
        ));
    if (r.statusCode == 401) throw const SesionTerminada();
    final j = _cuerpo(r);
    if (r.statusCode != 200) throw ErrorServidor(_errorDe(j) ?? 'No pudimos registrar tu abono. Intenta de nuevo.');
    return (j['mensaje'] as String?) ?? 'Listo: registramos tu abono.';
  }

  /// Abono por TRANSFERENCIA con su comprobante (2026-11-11), en tres pasos:
  /// 1) el ERP registra el abono y da una URL firmada; 2) el archivo sube
  /// DIRECTO al almacenamiento; 3) el ERP confirma y lo manda a Pagos.
  Future<String> abonoTransferencia(
    String token,
    String proyectoId, {
    num? monto,
    bool liquidar = false,
    required String requestId,
    required Uint8List bytes,
    required String extension,
  }) async {
    const fallo = 'No pudimos subir tu comprobante. Intenta de nuevo.';
    final r = await _enviar(() => _http.post(
          Uri.parse('$_base/api/cliente/proyectos/$proyectoId/abonos'),
          headers: _headers(token: token, json: true),
          body: jsonEncode({
            'metodo': 'transferencia',
            if (monto != null && !liquidar) 'monto': monto,
            'liquidar': liquidar,
            'requestId': requestId,
            'extension': extension,
          }),
        ));
    if (r.statusCode == 401) throw const SesionTerminada();
    final j = _cuerpo(r);
    if (r.statusCode != 200) throw ErrorServidor(_errorDe(j) ?? fallo);
    if (j['yaRecibido'] == true) return (j['mensaje'] as String?) ?? 'Ya recibimos tu comprobante.';
    final abonoId = j['abonoId'];
    final url = j['url'];
    final ruta = j['ruta'];
    if (abonoId is! String || url is! String || !url.startsWith('http') || ruta is! String) {
      throw const ErrorServidor(fallo);
    }
    final subida = await _enviar(
      () => _http.put(Uri.parse(url), headers: {'Content-Type': tipoComprobante(extension)}, body: bytes),
      limite: const Duration(minutes: 2),
    );
    if (subida.statusCode < 200 || subida.statusCode >= 300) throw const ErrorServidor(fallo);
    final c = await _enviar(() => _http.post(
          Uri.parse('$_base/api/cliente/abonos/$abonoId/comprobante'),
          headers: _headers(token: token, json: true),
          body: jsonEncode({'ruta': ruta}),
        ));
    if (c.statusCode == 401) throw const SesionTerminada();
    final cj = _cuerpo(c);
    if (c.statusCode != 200) throw ErrorServidor(_errorDe(cj) ?? fallo);
    return (cj['mensaje'] as String?) ?? 'Recibimos tu comprobante. Te avisamos en cuanto validemos tu abono.';
  }

  /// GET /api/cliente/pagos-tarjeta/:id?t= — 404 (link ajeno o función
  /// apagada) se trata como "desconocido".
  Future<EstadoPagoTarjeta> estadoPagoTarjeta(String token, String id, String ticket) async {
    final r = await _enviar(() => _http.get(
          Uri.parse('$_base/api/cliente/pagos-tarjeta/$id').replace(queryParameters: {'t': ticket}),
          headers: _headers(token: token),
        ));
    if (r.statusCode == 401) throw const SesionTerminada();
    if (r.statusCode == 404) return const EstadoPagoTarjeta(estado: 'desconocido');
    final cuerpo = _cuerpo(r);
    if (r.statusCode != 200) {
      throw ErrorServidor(_errorDe(cuerpo) ?? 'No pudimos revisar tu pago. Intenta de nuevo.');
    }
    return EstadoPagoTarjeta.fromJson(cuerpo);
  }
}

/// Tipo MIME del comprobante (el almacenamiento solo acepta estos).
String tipoComprobante(String extension) => switch (extension.toLowerCase()) {
      'pdf' => 'application/pdf',
      'png' => 'image/png',
      'webp' => 'image/webp',
      'heic' => 'image/heic',
      _ => 'image/jpeg',
    };
