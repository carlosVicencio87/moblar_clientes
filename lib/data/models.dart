/// Modelos de lo que devuelve GET /api/cliente/inicio.
///
/// ESPEJO de los DTO de src/lib/repositories/clientePortal.ts del ERP. El
/// servidor ya decide qué ve el cliente (etapas traducidas, montos apagados,
/// nada interno); aquí solo se lee. Todo campo es tolerante a null para que
/// un cambio menor del servidor no tumbe la app.
library;

String _s(Object? v) => v is String ? v : '';
String? _sn(Object? v) => v is String && v.isNotEmpty ? v : null;
num? _n(Object? v) => v is num ? v : null;
List<Map<String, dynamic>> _lista(Object? v) =>
    v is List ? v.whereType<Map<String, dynamic>>().toList() : const [];
Map<String, dynamic> _mapa(Object? v) =>
    v is Map<String, dynamic> ? v : const {};

class Marca {
  const Marca({required this.clave, required this.nombre, this.logo});

  final String clave;
  final String nombre;

  /// Nombre de archivo del logo ("logo-voreal.jpeg"); la app trae los mismos.
  final String? logo;

  static const _logosIncluidos = {
    'logo-moblar.png',
    'logo-voreal.jpeg',
    'logo-osmon.jpeg',
    'logo-mmd.png',
  };

  /// Ruta del asset. Si el servidor manda una marca que esta versión de la
  /// app no conoce, se usa el logo de Moblar (marca central de la app).
  String get asset => 'assets/brand/${_logosIncluidos.contains(logo) ? logo : 'logo-moblar.png'}';

  factory Marca.fromJson(Map<String, dynamic> j) => Marca(
        clave: _s(j['clave']).isEmpty ? 'moblar' : _s(j['clave']),
        nombre: _s(j['nombre']).isEmpty ? 'MOBLAR' : _s(j['nombre']),
        logo: _sn(j['logo']),
      );

  static const moblar = Marca(clave: 'moblar', nombre: 'MOBLAR', logo: 'logo-moblar.png');
}

class EstadoCita {
  const EstadoCita({required this.clave, required this.titulo});

  /// por_confirmar | confirmada | en_camino | en_visita | realizada | cancelada
  final String clave;
  final String titulo;

  factory EstadoCita.fromJson(Map<String, dynamic> j) => EstadoCita(
        clave: _s(j['clave']),
        titulo: _s(j['titulo']),
      );
}

class Cita {
  const Cita({
    required this.id,
    required this.fecha,
    required this.horario,
    required this.estado,
    required this.arquitecto,
    required this.muebles,
    required this.costoVisita,
    required this.marca,
    this.arquitectoFoto,
    this.arquitectoHabilidades = const [],
    this.arquitectoTelefono,
    this.agendoPor,
    this.direccion,
    this.mapsUrl,
    this.pagoVisita,
  });

  final String id;
  final String fecha; // ISO
  final String? horario;
  final EstadoCita estado;
  final String? arquitecto;

  /// URL firmada temporal (vence en ~1 h); se pide de nuevo al refrescar.
  /// Solo llega en citas vigentes.
  final String? arquitectoFoto;

  /// Estrellas solo con datos reales; vacío en canceladas o servidor viejo.
  final List<Habilidad> arquitectoHabilidades;

  /// 10 dígitos; solo en citas vigentes o realizadas.
  final String? arquitectoTelefono;

  /// Quién agendó la cita en atención a clientes.
  final String? agendoPor;
  final String? direccion;
  final String? mapsUrl;
  final List<String> muebles;
  final num? costoVisita;
  final Marca marca;

  /// Pago de la visita; null = la sección no se muestra (por ahora solo
  /// llega en el deployment de prueba, modo demostración).
  final PagoVisita? pagoVisita;

  factory Cita.fromJson(Map<String, dynamic> j) => Cita(
        id: _s(j['id']),
        fecha: _s(j['fecha']),
        horario: _sn(j['horario']),
        estado: EstadoCita.fromJson(_mapa(j['estado'])),
        arquitecto: _sn(j['arquitecto']),
        arquitectoFoto: _sn(j['arquitectoFoto']),
        arquitectoHabilidades: _lista(j['arquitectoHabilidades']).map(Habilidad.fromJson).toList(),
        arquitectoTelefono: _sn(j['arquitectoTelefono']),
        agendoPor: _sn(j['agendoPor']),
        direccion: _sn(j['direccion']),
        mapsUrl: _sn(j['mapsUrl']),
        muebles: j['muebles'] is List
            ? (j['muebles'] as List).whereType<String>().toList()
            : const [],
        costoVisita: _n(j['costoVisita']),
        marca: Marca.fromJson(_mapa(j['marca'])),
        pagoVisita: j['pagoVisita'] is Map<String, dynamic>
            ? PagoVisita.fromJson(j['pagoVisita'] as Map<String, dynamic>)
            : null,
      );

  /// Todavía puede pasar algo (no realizada ni cancelada).
  bool get vigente => estado.clave != 'realizada' && estado.clave != 'cancelada';
}

/// Pago de la visita (clientePagoVisita.ts del ERP). Monto fijo; solo
/// transferencia o efectivo.
class PagoVisita {
  const PagoVisita({
    required this.demo,
    required this.monto,
    required this.estado,
    required this.promesaRegistrada,
    required this.metodos,
    this.transferencia,
    this.transferenciaAlLlegar = false,
    this.real = false,
    this.pagadaEl,
    this.recibio,
  });

  /// Modo demostración: nada se guarda todavía.
  final bool demo;

  /// Pago real (2026-11-14): solo efectivo con el PIN del arquitecto, después
  /// de la propuesta; el estado lo da el ERP.
  final bool real;
  final num monto;

  /// pendiente | pagada (en efectivo, sin compra) | aplicada (se descontó de
  /// su compra) | incluida (compró sin pagarla). La demo siempre manda pendiente.
  final String estado;

  /// Real: cuándo la pagó (ISO) y quién recibió el efectivo.
  final String? pagadaEl;
  final String? recibio;

  bool get pendiente => estado == 'pendiente';

  /// Contact center registró la promesa de pago al agendar.
  final bool promesaRegistrada;

  /// "transferencia" | "efectivo" (los que el servidor permite).
  final List<String> metodos;

  /// Cuenta PROPIA del arquitecto (la visita se le paga a él). Llega cuando el
  /// arquitecto ya está en sitio (escaneó el QR).
  final DatosTransferencia? transferencia;

  /// Todavía no llega: la transferencia se habilita al escanear el QR.
  final bool transferenciaAlLlegar;

  bool get aceptaTransferencia => metodos.contains('transferencia') && transferencia != null;
  bool get aceptaEfectivo => metodos.contains('efectivo');

  factory PagoVisita.fromJson(Map<String, dynamic> j) => PagoVisita(
        demo: j['demo'] == true,
        monto: _n(j['monto']) ?? 0,
        estado: _s(j['estado']).isEmpty ? 'pendiente' : _s(j['estado']),
        promesaRegistrada: j['promesaRegistrada'] == true,
        metodos: j['metodos'] is List
            ? (j['metodos'] as List).whereType<String>().toList()
            : const [],
        transferencia: j['transferencia'] is Map<String, dynamic>
            ? DatosTransferencia.fromJson(j['transferencia'] as Map<String, dynamic>)
            : null,
        transferenciaAlLlegar: j['transferenciaAlLlegar'] == true,
        real: j['real'] == true,
        pagadaEl: _s(j['pagadaEl']).isEmpty ? null : _s(j['pagadaEl']),
        recibio: _s(j['recibio']).isEmpty ? null : _s(j['recibio']),
      );
}

/// Oferta de la visita (clienteOfertaVisita.ts del ERP). El arquitecto captura
/// el precio de contado; el servidor calcula el precio de lista (24 MSI en
/// Clip) con la única fórmula aprobada. Aquí solo se lee: nunca se recalcula.
/// Es una cotización comercial temprana: va en la pestaña Cotizaciones.
class OfertaVisita {
  const OfertaVisita({
    this.citaId = '',
    this.fechaVisita = '',
    this.muebles = const [],
    this.marca = Marca.moblar,
    this.anticipoPct = 0,
    this.anticipoContado = 0,
    this.anticipoTarjeta = 0,
    this.apartadoMinimo = 0,
    this.precioTarjeta = 0,
    this.opcionesTarjeta = const [],
    this.transferencia,
    this.subtotal = 0,
    this.iva = 0,
    this.ivaPct = 0,
    this.conFactura = true,
    this.sinFactura,
    required this.demo,
    required this.precioLista,
    required this.mensualidad,
    required this.meses,
    required this.descuento,
    required this.descuentoPct,
    required this.precioContado,
    required this.emitida,
    required this.vigenteHasta,
    required this.vigente,
    this.imagenDiseno,
    this.arquitecto,
    this.incluye = const [],
    this.pagoTarjeta,
    this.opcion = 0,
    this.notas,
    this.notasGenerales,
    this.opciones = const [],
    this.compraReal = false,
    this.compras = const [],
    this.efectivo = true,
  });

  /// true: adquirir queda en el ERP (POST /citas/:id/adquirir), no en la demo.
  final bool compraReal;

  /// Se puede pagar en efectivo (2026-11-12): solo con el arquitecto en la
  /// visita (su llegada quedó dentro de la geocerca hace pocas horas). Lo
  /// decide el servidor; si no lo manda (servidor anterior), sí.
  final bool efectivo;

  /// Compras reales de esta oferta (la misma lista en cada opción).
  final List<CompraOferta> compras;

  /// Opciones que ya tienen una compra activa. Un pago con tarjeta que no se
  /// terminó (abrió Clip y no pagó) NO aparta la opción: se puede volver a
  /// pagar con cualquier forma (Carlos, 2026-10-27).
  Set<int> get opcionesAdquiridas => {
        for (final c in compras)
          if (c.activa && !c.tarjetaSinTerminar) ...c.opciones,
      };

  /// Pagos con tarjeta que se empezaron y no se terminaron.
  List<CompraOferta> get tarjetasSinTerminar => [for (final c in compras) if (c.tarjetaSinTerminar) c];

  /// Las compras que incluyen esta opción (la 1 si la oferta no tiene varias).
  List<CompraOferta> comprasDe(int opcion) =>
      [for (final c in compras) if (c.opciones.contains(opcion < 1 ? 1 : opcion)) c];

  /// A3: número de opción (1 a 3); 0 = la oferta no tiene varias opciones.
  final int opcion;

  /// A3: notas del arquitecto para esta opción.
  final String? notas;

  /// A3: notas generales de la oferta (las mismas en todas las opciones).
  final String? notasGenerales;

  /// A3: las opciones (solo si son 2 o 3; con una sola, la oferta es esta).
  final List<OfertaVisita> opciones;

  /// Llave de la compra de la demo: la cita, o la cita y la opción (#2, #3).
  /// La opción 1 usa la cita sola, así una oferta de una opción no cambia.
  String get clave => opcion <= 1 ? citaId : '$citaId#$opcion';

  /// Abonar con tarjeta después de adquirirla (solo demostración); null = no.
  final PagoTarjetaConfig? pagoTarjeta;

  /// Cita de la que salió (id de appointments).
  final String citaId;

  /// Fecha de la visita (ISO).
  final String fechaVisita;
  final List<String> muebles;
  final Marca marca;

  /// Anticipo para iniciar el proyecto (40%): de contado y con tarjeta.
  final num anticipoPct;
  final num anticipoContado;

  /// Con tarjeta en un solo pago (sobre [precioTarjeta]).
  final num anticipoTarjeta;

  /// Lo mínimo para apartar el proyecto (0 = el servidor no lo manda).
  final num apartadoMinimo;

  /// Se puede apartar con menos del anticipo.
  bool get permiteApartar => apartadoMinimo > 0 && apartadoMinimo < anticipoContado;

  /// Con tarjeta en un solo pago: solo la comisión base de Clip.
  final num precioTarjeta;

  /// Un solo pago y cada plazo de MSI con su propio total (Clip cobra menos
  /// comisión entre menos meses).
  final List<OpcionTarjeta> opcionesTarjeta;

  /// Datos para transferir el anticipo (concepto ANTICIPO-…).
  final DatosTransferencia? transferencia;

  /// Precio del arquitecto antes de IVA (0 si el servidor no lo manda).
  final num subtotal;

  /// IVA del subtotal: con factura, el IVA; sin factura, 0.
  final num iva;
  final num ivaPct;

  /// true: los precios de esta oferta llevan IVA (requiere factura).
  final bool conFactura;

  /// Los mismos precios SIN IVA, para cuando el cliente desmarca
  /// "Requiero factura" al adquirir. null si el servidor no la manda.
  final OfertaVisita? sinFactura;

  /// La oferta con o sin factura (sin la variante, siempre esta).
  OfertaVisita variante({required bool factura}) =>
      factura || sinFactura == null ? this : sinFactura!;

  /// Se puede elegir si se pide factura (el servidor mandó ambas variantes).
  bool get eligeFactura => sinFactura != null && iva > 0;
  final bool demo;
  final num precioLista;
  final num mensualidad;
  final int meses;
  final num descuento;
  final num descuentoPct;
  final num precioContado;

  /// URL firmada temporal de la foto del diseño; null en la demo.
  final String? imagenDiseno;
  final String? arquitecto;
  final String emitida;
  final String vigenteHasta;
  final bool vigente;
  final List<String> incluye;

  /// Solo se muestra si el servidor mandó los tres precios.
  bool get completa => precioLista > 0 && precioContado > 0 && meses > 0;

  /// Se puede adquirir desde la app: vigente y con el anticipo calculado.
  bool get adquirible => vigente && anticipoContado > 0 && anticipoTarjeta > 0 && precioTarjeta > 0;

  factory OfertaVisita.fromJson(Map<String, dynamic> j) {
    // A3: cada opción hereda lo de la oferta (cita, marca, vigencia,
    // transferencia…) y trae sus propios precios, foto y notas.
    final opciones = [
      for (final op in _lista(j['opciones']))
        OfertaVisita._variantes({...j, ...op}, opcion: (_n(op['numero']) ?? 0).toInt()),
    ].where((o) => o.completa && o.opcion >= 1 && o.opcion <= 3).toList()
      ..sort((a, b) => a.opcion.compareTo(b.opcion));
    return OfertaVisita._variantes(j, opciones: opciones.length >= 2 ? opciones : const []);
  }

  /// La oferta con factura y, adentro, su variante sin factura.
  factory OfertaVisita._variantes(
    Map<String, dynamic> j, {
    int opcion = 0,
    List<OfertaVisita> opciones = const [],
  }) {
    final sin = j['sinFactura'];
    return OfertaVisita._deJson(
      j,
      opcion: opcion,
      opciones: opciones,
      sinFactura: sin is Map<String, dynamic>
          ? OfertaVisita._deJson(
              {...j, ...sin, 'iva': 0},
              conFactura: false,
              opcion: opcion,
            )
          : null,
    );
  }

  factory OfertaVisita._deJson(
    Map<String, dynamic> j, {
    OfertaVisita? sinFactura,
    bool conFactura = true,
    int opcion = 0,
    List<OfertaVisita> opciones = const [],
  }) =>
      OfertaVisita(
        opcion: opcion,
        opciones: opciones,
        notas: _sn((j['notas'] as Object?) is String ? (j['notas'] as String).trim() : null),
        notasGenerales: _sn((j['notasGenerales'] as Object?) is String ? (j['notasGenerales'] as String).trim() : null),
        subtotal: _n(j['subtotal']) ?? 0,
        iva: _n(j['iva']) ?? 0,
        ivaPct: _n(j['ivaPct']) ?? 0,
        conFactura: conFactura,
        sinFactura: sinFactura,
        citaId: _s(j['citaId']),
        fechaVisita: _s(j['fechaVisita']),
        muebles: j['muebles'] is List
            ? (j['muebles'] as List).whereType<String>().toList()
            : const [],
        marca: Marca.fromJson(_mapa(j['marca'])),
        anticipoPct: _n(j['anticipoPct']) ?? 0,
        anticipoContado: _n(j['anticipoContado']) ?? 0,
        anticipoTarjeta: _n(j['anticipoTarjeta']) ?? 0,
        apartadoMinimo: _n(j['apartadoMinimo']) ?? 0,
        precioTarjeta: _n(j['precioTarjeta']) ?? 0,
        opcionesTarjeta: _lista(j['opcionesTarjeta'])
            .map(OpcionTarjeta.fromJson)
            .where((x) => x.meses > 0 && x.total > 0)
            .toList(),
        transferencia: j['transferencia'] is Map<String, dynamic>
            ? DatosTransferencia.fromJson(j['transferencia'] as Map<String, dynamic>)
            : null,
        demo: j['demo'] == true,
        precioLista: _n(j['precioLista']) ?? 0,
        mensualidad: _n(j['mensualidad']) ?? 0,
        meses: (_n(j['meses']) ?? 0).toInt(),
        descuento: _n(j['descuento']) ?? 0,
        descuentoPct: _n(j['descuentoPct']) ?? 0,
        precioContado: _n(j['precioContado']) ?? 0,
        imagenDiseno: _sn(j['imagenDiseno']),
        arquitecto: _sn(j['arquitecto']),
        emitida: _s(j['emitida']),
        vigenteHasta: _s(j['vigenteHasta']),
        vigente: j['vigente'] != false,
        incluye: j['incluye'] is List
            ? (j['incluye'] as List).whereType<String>().where((t) => t.trim().isNotEmpty).toList()
            : const [],
        pagoTarjeta: j['pagoTarjeta'] is Map<String, dynamic>
            ? PagoTarjetaConfig.fromJson(j['pagoTarjeta'] as Map<String, dynamic>)
            : null,
        compraReal: j['compraReal'] == true,
        efectivo: j['efectivo'] != false,
        compras: _lista(j['compras']).map(CompraOferta.fromJson).where((c) => c.id.isNotEmpty).toList(),
      );
}

/// Pago a meses sin intereses: el ERP lo autoriza con una verificación
/// automática (2026-12-06, sin firmas con PIN). Lo que dice el ERP
/// (msiParaCliente en cobroMsi.ts).
class MsiCompra {
  const MsiCompra({
    required this.estado,
    required this.titulo,
    required this.mensaje,
    this.puedePagar = false,
    this.pagarAntesDe,
    this.enCola = false,
  });

  /// en_revision | lista | link_activo | rechazada | vencida | pagada | cancelada
  final String estado;
  final String titulo;
  final String mensaje;

  /// Puede tocar «Pagar ahora».
  final bool puedePagar;
  final String? pagarAntesDe;

  /// Llegó fuera de horario: la revisión empieza al abrir.
  final bool enCola;

  bool get enRevision => estado == 'en_revision';

  /// Todavía cuenta: en revisión o autorizado para pagar.
  bool get enCurso => estado == 'en_revision' || estado == 'lista' || estado == 'link_activo';

  static MsiCompra? fromJson(Object? v) {
    if (v is! Map<String, dynamic>) return null;
    final e = _s(v['estado']);
    if (e.isEmpty) return null;
    return MsiCompra(
      estado: e,
      titulo: _s(v['titulo']),
      mensaje: _s(v['mensaje']),
      puedePagar: v['puedePagar'] == true,
      pagarAntesDe: _sn(v['pagarAntesDe']),
      enCola: v['enCola'] == true,
    );
  }
}

/// Compra real de opciones de la oferta (compraOferta.ts del ERP).
class CompraOferta {
  const CompraOferta({
    required this.id,
    required this.fecha,
    required this.opciones,
    required this.modalidad,
    required this.metodo,
    required this.estadoPago,
    required this.total,
    required this.pago,
    this.factura = true,
    this.plazo = 0,
    this.cobro,
    this.motivoRechazo,
    this.comprobante = false,
    this.msi,
  });

  final String id;
  final String fecha;
  final List<int> opciones;

  /// A meses: la autorización del cobro (null = no aplica).
  final MsiCompra? msi;

  /// liquidar (todo) | fabricacion (50 %) | apartado; msi = todo a meses (anterior).
  final String modalidad;

  /// efectivo | transferencia | tarjeta
  final String metodo;

  /// pendiente | en_revision | validado | rechazado
  final String estadoPago;
  final bool factura;
  final int plazo;

  /// Contado de lo adquirido.
  final num total;

  /// Lo que se abona al saldo.
  final num pago;

  /// Lo cobrado con la comisión de la tarjeta.
  final num? cobro;
  final String? motivoRechazo;

  /// Ya subió el comprobante de su transferencia.
  final bool comprobante;

  bool get activa => estadoPago != 'rechazado';

  /// Transferencia en revisión que todavía no trae su comprobante.
  bool get faltaComprobante => metodo == 'transferencia' && estadoPago == 'en_revision' && !comprobante;

  /// A meses en revisión o autorizado: cuenta como adquirida mientras paga.
  bool get msiEnCurso => estadoPago == 'pendiente' && (msi?.enCurso ?? false);

  /// Abrió el link de Clip y (todavía) no pagó.
  bool get tarjetaSinTerminar => metodo == 'tarjeta' && estadoPago == 'pendiente' && !msiEnCurso;
  bool get validada => estadoPago == 'validado';

  /// Cubre el 50 % para fabricar (a meses, el total).
  bool get cubreAnticipo => validada && (modalidad == 'msi' || modalidad == 'liquidar' || pago * 2 >= total - 0.005);

  String get resumen {
    final que = switch (modalidad) {
      'msi' || 'liquidar' => plazo > 0 ? 'Pago total a $plazo meses' : 'Pago total',
      'apartado' => 'Apartado',
      _ => plazo > 0 ? 'Anticipo del 50 % a $plazo meses' : 'Anticipo del 50 %',
    };
    final como = switch (metodo) {
      'tarjeta' => 'tarjeta',
      'transferencia' => 'transferencia',
      _ => 'efectivo',
    };
    final estado = switch (estadoPago) {
      'validado' => metodo == 'efectivo' ? 'pagado a tu arquitecto' : 'pagado',
      'en_revision' => metodo == 'transferencia' && !comprobante ? 'falta tu comprobante' : 'en revisión',
      'rechazado' => 'rechazado',
      _ => msiEnCurso ? (msi!.enRevision ? 'en revisión' : 'link de pago listo') : 'esperando tu pago',
    };
    return '$que · $como · $estado';
  }

  factory CompraOferta.fromJson(Map<String, dynamic> j) => CompraOferta(
        id: _s(j['id']),
        fecha: _s(j['fecha']),
        opciones: j['opciones'] is List
            ? (j['opciones'] as List).whereType<num>().map((n) => n.toInt()).toList()
            : const [],
        modalidad: _s(j['modalidad']),
        metodo: _s(j['metodo']),
        estadoPago: _s(j['estadoPago']),
        factura: j['factura'] != false,
        plazo: (_n(j['plazo']) ?? 0).toInt(),
        total: _n(j['total']) ?? 0,
        pago: _n(j['pago']) ?? 0,
        cobro: _n(j['cobro']),
        motivoRechazo: _sn(j['motivoRechazo']),
        comprobante: j['comprobante'] == true,
        msi: MsiCompra.fromJson(j['msi']),
      );
}

/// Lo que costaría la compra a un plazo de MSI (2026-12-22): lo calcula el
/// servidor con la comisión de Clip de ese plazo.
class PlazoCompra {
  const PlazoCompra({
    required this.meses,
    required this.cobro,
    required this.mensualidad,
    required this.totalCobro,
  });

  final int meses;

  /// Lo que se carga hoy a la tarjeta.
  final num cobro;
  final num mensualidad;

  /// Total del proyecto a este plazo.
  final num totalCobro;

  static List<PlazoCompra> lista(Object? v) => v is! List
      ? const []
      : [
          for (final x in v.whereType<Map<String, dynamic>>())
            if ((_n(x['meses']) ?? 0) > 0 && (_n(x['cobro']) ?? 0) > 0)
              PlazoCompra(
                meses: _n(x['meses'])!.toInt(),
                cobro: _n(x['cobro'])!,
                mensualidad: _n(x['mensualidad']) ?? 0,
                totalCobro: _n(x['totalCobro']) ?? _n(x['cobro'])!,
              ),
        ];
}

/// Desglose de una compra (POST /citas/:id/adquirir con cotizar).
class CotizacionCompra {
  const CotizacionCompra({
    required this.total,
    required this.pago,
    required this.cobro,
    required this.comision,
    required this.liquida,
    required this.anticipo,
    required this.apartadoMinimo,
    required this.faltaFabricacion,
    this.lista = 0,
    this.descuentoPct = 0,
    this.totalCobro,
    this.visita = 0,
    this.plazos = const [],
  });

  /// Cada plazo de MSI con su precio; vacío = servidor anterior o al apartar.
  final List<PlazoCompra> plazos;

  /// Visita ya pagada en efectivo que se descuenta de lo que paga hoy
  /// (2026-11-14); 0 si no hay.
  final num visita;

  /// Precio de lista (24 MSI) de lo elegido; 0 = el servidor no lo manda.
  final num lista;

  /// Descuento de contado sobre la lista, en % (2026-11-12).
  final num descuentoPct;

  /// Total del proyecto con la forma de pago elegida (a meses, con la
  /// comisión de ese plazo).
  /// null = servidor anterior: se usa [total].
  final num? totalCobro;

  final num total;
  final num pago;
  final num cobro;
  final num comision;
  final bool liquida;
  final num anticipo;
  final num apartadoMinimo;
  final num faltaFabricacion;

  factory CotizacionCompra.fromJson(Map<String, dynamic> j) => CotizacionCompra(
        total: _n(j['total']) ?? 0,
        pago: _n(j['pago']) ?? 0,
        cobro: _n(j['cobro']) ?? 0,
        comision: _n(j['comision']) ?? 0,
        liquida: j['liquida'] == true,
        anticipo: _n(j['anticipo']) ?? 0,
        apartadoMinimo: _n(j['apartadoMinimo']) ?? 0,
        faltaFabricacion: _n(j['faltaFabricacion']) ?? 0,
        lista: _n(j['lista']) ?? 0,
        descuentoPct: _n(j['descuentoPct']) ?? 0,
        totalCobro: _n(j['totalCobro']),
        visita: _n(j['visita']) ?? 0,
        plazos: PlazoCompra.lista(j['plazos']),
      );
}

/// Lo que pide el cliente al adquirir.
class PedidoCompra {
  const PedidoCompra({
    required this.opciones,
    required this.modalidad,
    required this.metodo,
    this.factura = true,
    this.plazo = 0,
    this.monto,
    this.requestId = '',
    this.pin,
  });

  final List<int> opciones;
  final String modalidad;
  final String metodo;
  final bool factura;
  final int plazo;
  final num? monto;
  final String requestId;

  /// Efectivo: el PIN que escribe el arquitecto al recibir el dinero.
  final String? pin;

  Map<String, dynamic> toJson({required bool cotizar}) => {
        'opciones': opciones,
        'modalidad': modalidad,
        'metodo': metodo,
        'factura': factura,
        'plazo': plazo,
        'monto': ?monto,
        if (!cotizar) 'requestId': requestId,
        if (!cotizar && pin != null) 'pin': pin,
        'cotizar': cotizar,
      };
}

/// Compra registrada; con tarjeta, su link de Clip.
class ResultadoCompra {
  const ResultadoCompra({required this.compra, this.link});

  final CompraOferta compra;
  final LinkPagoTarjeta? link;
}

/// Pagar con tarjeta: un solo pago (meses = 1) o a meses sin intereses.
class OpcionTarjeta {
  const OpcionTarjeta({
    required this.meses,
    required this.total,
    required this.mensualidad,
    this.cobro = 0,
    this.liquida = false,
  });

  final int meses;
  final num total;
  final num mensualidad;

  /// Lo que se cobra al adquirir: en un solo pago, el anticipo (40%); a
  /// meses, el total (Clip le paga el proyecto completo a Moblar).
  final num cobro;

  /// true: el cobro liquida el mueble (a meses).
  final bool liquida;

  bool get unPago => meses == 1;

  factory OpcionTarjeta.fromJson(Map<String, dynamic> j) => OpcionTarjeta(
        meses: (_n(j['meses']) ?? 0).toInt(),
        total: _n(j['total']) ?? 0,
        mensualidad: _n(j['mensualidad']) ?? 0,
        cobro: _n(j['cobro']) ?? 0,
        liquida: j['liquida'] == true,
      );
}

class DatosTransferencia {
  const DatosTransferencia({
    required this.banco,
    required this.beneficiario,
    required this.clabe,
    required this.concepto,
    this.ejemplo = false,
  });

  final String banco;
  final String beneficiario;

  /// 18 dígitos sin espacios.
  final String clabe;
  final String concepto;

  /// Datos de ejemplo (faltan los reales en el servidor).
  final bool ejemplo;

  /// "012 180 00123456789 1" → grupos 3-3-11-1 como en el estado de cuenta.
  String get clabeLegible => clabe.length == 18
      ? '${clabe.substring(0, 3)} ${clabe.substring(3, 6)} ${clabe.substring(6, 17)} ${clabe.substring(17)}'
      : clabe;

  factory DatosTransferencia.fromJson(Map<String, dynamic> j) => DatosTransferencia(
        banco: _s(j['banco']),
        beneficiario: _s(j['beneficiario']),
        clabe: _s(j['clabe']),
        concepto: _s(j['concepto']),
        ejemplo: j['ejemplo'] == true,
      );
}

/// Habilidad del arquitecto (arquitectoHabilidades.ts del ERP).
class Habilidad {
  const Habilidad({
    required this.clave,
    required this.titulo,
    required this.estrellas,
    required this.detalle,
  });

  final String clave;
  final String titulo;

  /// 0–5 en medios; null = aún sin calificaciones (nunca se inventa).
  final double? estrellas;
  final String detalle;

  factory Habilidad.fromJson(Map<String, dynamic> j) {
    final e = _n(j['estrellas'])?.toDouble();
    return Habilidad(
      clave: _s(j['clave']),
      titulo: _s(j['titulo']),
      estrellas: e?.clamp(0, 5).toDouble(),
      detalle: _s(j['detalle']),
    );
  }
}

class Cotizacion {
  const Cotizacion({
    required this.id,
    required this.codigo,
    required this.mueble,
    required this.tienePdf,
    required this.precio,
    required this.comprado,
    required this.marca,
    this.comercial,
    this.citaId,
    this.firmadaEl,
    this.opcion,
    this.firmaPendiente = false,
  });

  /// Ya pagó (transferencia con comprobante, tarjeta, efectivo con el PIN del
  /// arquitecto o un abono) y falta su firma: la app se la pide (2026-12-18).
  /// Lo decide el ERP.
  final bool firmaPendiente;

  /// Hay que pedirle la firma ahora: pagó, la cotización formal existe y no
  /// ha firmado.
  bool get pideFirma => firmaPendiente && tienePdf && !firmada;

  /// Opción de la oferta a la que corresponde (2026-10-27); null = no se sabe.
  final int? opcion;

  /// 2b: cuándo firmó el cliente su cotización formal (ISO); null = no ha firmado.
  final String? firmadaEl;
  bool get firmada => firmadaEl != null;

  final String id;
  final String? codigo;
  final String? mueble;

  /// La cita de la que salió (para ligarla con la oferta de la visita).
  final String? citaId;
  final bool tienePdf;
  final num? precio;
  final bool comprado;
  final Marca marca;

  /// Cotización comercial (null si el servidor aún no la manda).
  final CotizacionComercial? comercial;

  factory Cotizacion.fromJson(Map<String, dynamic> j) => Cotizacion(
        id: _s(j['id']),
        codigo: _sn(j['codigo']),
        mueble: _sn(j['mueble']),
        tienePdf: j['tienePdf'] == true,
        citaId: _sn(j['citaId']),
        firmadaEl: j['firma'] is Map ? _sn((j['firma'] as Map)['fecha']) : null,
        opcion: _n(j['opcion'])?.toInt(),
        firmaPendiente: j['firmaPendiente'] == true,
        precio: _n(j['precio']),
        comprado: j['comprado'] == true,
        marca: Marca.fromJson(_mapa(j['marca'])),
        comercial: j['comercial'] is Map<String, dynamic>
            ? CotizacionComercial.fromJson(j['comercial'] as Map<String, dynamic>)
            : null,
      );
}

/// Cotización comercial: resumen sencillo con imagen, precio, vigencia de 15
/// días, arquitecto y qué incluye (clienteEstadoCuenta.ts del ERP).
class CotizacionComercial {
  const CotizacionComercial({
    this.imagenDiseno,
    this.precio,
    this.conIva = false,
    this.arquitecto,
    required this.emitida,
    required this.vigenteHasta,
    required this.vigente,
    this.incluye = const [],
  });

  /// URL firmada temporal (≈1 h).
  final String? imagenDiseno;
  final num? precio;
  final bool conIva;
  final String? arquitecto;
  final String emitida;
  final String vigenteHasta;
  final bool vigente;
  final List<String> incluye;

  factory CotizacionComercial.fromJson(Map<String, dynamic> j) => CotizacionComercial(
        imagenDiseno: _sn(j['imagenDiseno']),
        precio: _n(j['precio']),
        conIva: j['conIva'] == true,
        arquitecto: _sn(j['arquitecto']),
        emitida: _s(j['emitida']),
        vigenteHasta: _s(j['vigenteHasta']),
        vigente: j['vigente'] != false,
        incluye: j['incluye'] is List
            ? (j['incluye'] as List).whereType<String>().where((t) => t.trim().isNotEmpty).toList()
            : const [],
      );
}

// ---------------------------------------------------------------------------
// Estado de cuenta de UNA compra (cuentaDeCompra en clienteEstadoCuenta.ts)
// ---------------------------------------------------------------------------

class PagoCliente {
  const PagoCliente({
    this.id,
    required this.fecha,
    required this.monto,
    required this.concepto,
    this.metodo,
    required this.validado,
    this.visitaIncluida,
    this.referencia,
    this.tieneComprobante = false,
  });

  /// Para pedir el comprobante (URL firmada aparte).
  final String? id;

  /// "2026-09-01" (fecha del pago).
  final String fecha;

  /// Lo que se le acredita al cliente (incluye la visita si aplica).
  final num monto;
  final String concepto;
  final String? metodo;

  /// false = Pagos todavía lo revisa (no suma al pagado).
  final bool validado;

  /// Parte del monto que corresponde al costo de la visita.
  final num? visitaIncluida;

  /// Número de referencia de la transferencia o depósito.
  final String? referencia;

  /// Hay foto o PDF del comprobante.
  final bool tieneComprobante;

  factory PagoCliente.fromJson(Map<String, dynamic> j) => PagoCliente(
        id: _sn(j['id']),
        fecha: _s(j['fecha']),
        monto: _n(j['monto']) ?? 0,
        concepto: _s(j['concepto']).isEmpty ? 'Pago' : _s(j['concepto']),
        metodo: _sn(j['metodo']),
        validado: j['estado'] == 'validado',
        visitaIncluida: _n(j['visitaIncluida']),
        referencia: _sn(j['referencia']),
        tieneComprobante: j['tieneComprobante'] == true,
      );
}

class CuentaCompra {
  const CuentaCompra({
    required this.subtotal,
    required this.iva,
    required this.total,
    required this.pagado,
    required this.enRevision,
    required this.saldo,
    required this.conFactura,
    this.visitaAbonada,
    this.pagos = const [],
  });

  final num subtotal;
  final num iva;
  final num total;
  final num pagado;
  final num enRevision;
  final num saldo;
  final bool conFactura;

  /// Costo de visita abonado a esta compra (pago validado).
  final num? visitaAbonada;
  final List<PagoCliente> pagos;

  /// 0–1 para la barra (pagado / total).
  double get avance => total <= 0 ? 0 : (pagado / total).clamp(0, 1).toDouble();

  factory CuentaCompra.fromJson(Map<String, dynamic> j) => CuentaCompra(
        subtotal: _n(j['subtotal']) ?? 0,
        iva: _n(j['iva']) ?? 0,
        total: _n(j['total']) ?? 0,
        pagado: _n(j['pagado']) ?? 0,
        enRevision: _n(j['enRevision']) ?? 0,
        saldo: _n(j['saldo']) ?? 0,
        conFactura: j['conFactura'] == true,
        visitaAbonada: _n(j['visitaAbonada']),
        pagos: _lista(j['pagos']).map(PagoCliente.fromJson).toList(),
      );
}

enum Situacion { hecha, actual, pendiente }

class EtapaLineaTiempo {
  const EtapaLineaTiempo({
    required this.clave,
    required this.titulo,
    required this.descripcion,
    required this.situacion,
    required this.desde,
    int? meta,
  }) : _meta = meta;

  final String clave;
  final String titulo;
  final String descripcion;
  final Situacion situacion;
  final String? desde; // ISO o null
  final int? _meta;

  /// Porcentajes al terminar cada etapa (escala de Carlos, 2026-11-10: el
  /// 100 % es "tu mueble está listo"; la instalación va aparte). Respaldo si
  /// el servidor todavía no manda `meta`.
  static const metasPorOmision = {
    'pedido': 10,
    'diseno': 65,
    'fabricacion': 92,
    'calidad': 99,
    'listo': 100,
  };

  /// Porcentaje al terminar esta etapa (se pinta junto a su bolita).
  int? get meta => _meta ?? metasPorOmision[clave];

  factory EtapaLineaTiempo.fromJson(Map<String, dynamic> j) => EtapaLineaTiempo(
        clave: _s(j['clave']),
        titulo: _s(j['titulo']),
        descripcion: _s(j['descripcion']),
        situacion: switch (j['situacion']) {
          'hecha' => Situacion.hecha,
          'actual' => Situacion.actual,
          _ => Situacion.pendiente,
        },
        desde: _sn(j['desde']),
        meta: _n(j['meta'])?.round().clamp(0, 100).toInt(),
      );
}

/// La instalación, fuera del porcentaje (2026-11-10). Solo existe con el
/// mueble listo.
class EstadoInstalacion {
  const EstadoInstalacion({
    required this.clave,
    required this.titulo,
    required this.mensaje,
    required this.puedeSolicitar,
    this.solicitadaAt,
  });

  /// por_agendar · solicitada · programada · en_ruta · instalando · instalado · garantia
  final String clave;
  final String titulo;
  final String mensaje;

  /// true = mostrar el botón "Quiero agendar mi instalación".
  final bool puedeSolicitar;
  final String? solicitadaAt;

  bool get terminada => clave == 'instalado' || clave == 'garantia';

  /// Tras tocar el botón, sin esperar a recargar.
  EstadoInstalacion solicitada(String at) => EstadoInstalacion(
        clave: 'solicitada',
        titulo: 'Solicitud recibida',
        mensaje: 'Recibimos tu solicitud. Un asesor te contactará para agendar la fecha de tu instalación.',
        puedeSolicitar: false,
        solicitadaAt: at,
      );

  static EstadoInstalacion? fromJsonOrNull(Object? v) {
    if (v is! Map<String, dynamic>) return null;
    final clave = _sn(v['clave']);
    if (clave == null) return null;
    return EstadoInstalacion(
      clave: clave,
      titulo: _s(v['titulo']),
      mensaje: _s(v['mensaje']),
      puedeSolicitar: v['puedeSolicitar'] == true,
      solicitadaAt: _sn(v['solicitadaAt']),
    );
  }
}

class LineaTiempo {
  const LineaTiempo({
    required this.etapaActual,
    required this.mensaje,
    required this.etapas,
    int? porcentaje,
    this.instalacion,
  }) : _porcentaje = porcentaje;

  final int etapaActual;
  final String mensaje;
  final List<EtapaLineaTiempo> etapas;
  final int? _porcentaje;

  /// La instalación (aparte de la barra); null mientras el mueble no está listo.
  final EstadoInstalacion? instalacion;

  LineaTiempo conInstalacion(EstadoInstalacion i) =>
      LineaTiempo(etapaActual: etapaActual, mensaje: mensaje, etapas: etapas, porcentaje: _porcentaje, instalacion: i);

  /// Avance 0–100 que calcula el ERP (tramos por estado + días en el
  /// estado). Si el servidor aún no lo manda, se estima por etapas.
  int get porcentaje {
    final p = _porcentaje;
    if (p != null) return p.clamp(0, 100).toInt();
    if (etapas.isEmpty) return 0;
    if (entregado) return 100;
    final hechas = etapas.where((e) => e.situacion == Situacion.hecha).length;
    return ((hechas + 0.5) / etapas.length * 100).floor().clamp(0, 99).toInt();
  }

  /// La barra llegó al 100 %: el mueble está listo.
  bool get listo => etapas.isNotEmpty && etapas.every((e) => e.situacion == Situacion.hecha);

  /// Ya quedó instalado (o en post-venta). Sin dato de instalación (servidor
  /// anterior), basta con que esté listo.
  bool get entregado => listo && (instalacion == null || instalacion!.terminada);

  /// Título de la etapa en la que está (o la última si ya se entregó).
  String get tituloActual {
    if (etapas.isEmpty) return '';
    final i = etapaActual.clamp(0, etapas.length - 1);
    return etapas[i].titulo;
  }

  factory LineaTiempo.fromJson(Map<String, dynamic> j) => LineaTiempo(
        etapaActual: _n(j['etapaActual'])?.toInt() ?? 0,
        mensaje: _s(j['mensaje']),
        etapas: _lista(j['etapas']).map(EtapaLineaTiempo.fromJson).toList(),
        porcentaje: _n(j['porcentaje'])?.round(),
        instalacion: EstadoInstalacion.fromJsonOrNull(j['instalacion']),
      );
}

class Pagos {
  const Pagos({this.total, this.pagado, this.saldo});

  final num? total;
  final num? pagado;
  final num? saldo;

  /// El servidor manda los tres en null mientras los montos estén apagados.
  bool get visibles => total != null || pagado != null || saldo != null;

  factory Pagos.fromJson(Map<String, dynamic> j) => Pagos(
        total: _n(j['total']),
        pagado: _n(j['pagado']),
        saldo: _n(j['saldo']),
      );
}

class Instalacion {
  const Instalacion({required this.fecha, this.horario});

  final String fecha; // yyyy-mm-dd
  final String? horario;

  static Instalacion? fromJsonOrNull(Object? v) {
    if (v is! Map<String, dynamic>) return null;
    final f = _sn(v['fecha']);
    return f == null ? null : Instalacion(fecha: f, horario: _sn(v['horario']));
  }
}

class Compra {
  const Compra({
    required this.id,
    required this.codigo,
    required this.mueble,
    required this.lineaTiempo,
    required this.instalacion,
    required this.pagos,
    required this.marca,
    this.cuenta,
    this.pagoTarjeta,
    this.abonoDemo,
    this.abonar,
    this.demoCitaId,
    this.demoClave,
    this.metaFabricacion,
    this.compraAppId,
    this.msi,
  });

  final String id;

  /// Compra de la app a meses (2026-11-10): la autorización del cobro.
  final MsiCompra? msi;
  final String? codigo;
  final String? mueble;
  final LineaTiempo lineaTiempo;

  /// Compra REAL hecha en la app (2026-10-29) que todavía no es un proyecto en
  /// marcha del ERP: el id de la compra. null = compra del ERP o demo.
  final String? compraAppId;
  bool get esCompraApp => compraAppId != null;

  /// Abonar en efectivo o transferencia como demostración (Preview); null = no.
  final AbonoDemoConfig? abonoDemo;

  /// Abonar de verdad desde la app (2026-11-11); null = no se puede abonar.
  final OpcionesAbono? abonar;

  /// Compra de la DEMOSTRACIÓN armada en la app (oferta adquirida): la cita de
  /// la oferta. null = compra real del ERP.
  final String? demoCitaId;

  /// Demo: la llave de la compra (la cita, o la cita y la opción; A3).
  final String? demoClave;

  /// Cuánto hay que haber pagado para iniciar la fabricación (50%).
  final num? metaFabricacion;
  bool get esDemo => demoCitaId != null;
  final Instalacion? instalacion;
  final Pagos pagos;
  final Marca marca;

  /// Estado de cuenta de esta compra; null con montos apagados.
  final CuentaCompra? cuenta;

  /// Abonar con tarjeta (link de Clip); null = no disponible.
  final PagoTarjetaConfig? pagoTarjeta;

  factory Compra.fromJson(Map<String, dynamic> j) => Compra(
        id: _s(j['id']),
        codigo: _sn(j['codigo']),
        mueble: _sn(j['mueble']),
        lineaTiempo: LineaTiempo.fromJson(_mapa(j['lineaTiempo'])),
        instalacion: Instalacion.fromJsonOrNull(j['instalacion']),
        pagos: Pagos.fromJson(_mapa(j['pagos'])),
        marca: Marca.fromJson(_mapa(j['marca'])),
        cuenta: j['cuenta'] is Map<String, dynamic>
            ? CuentaCompra.fromJson(j['cuenta'] as Map<String, dynamic>)
            : null,
        pagoTarjeta: j['pagoTarjeta'] is Map<String, dynamic>
            ? PagoTarjetaConfig.fromJson(j['pagoTarjeta'] as Map<String, dynamic>)
            : null,
        abonoDemo: j['abonoDemo'] is Map<String, dynamic>
            ? AbonoDemoConfig.fromJson(j['abonoDemo'] as Map<String, dynamic>)
            : null,
        abonar: OpcionesAbono.fromJson(j['abonar']),
      );
}

/// Formas de abonar a un proyecto desde la app (2026-11-11). Cada una es null
/// si no está disponible.
class OpcionesAbono {
  const OpcionesAbono({this.tarjeta, this.efectivo = false, this.arquitecto, this.transferencia});

  /// Con tarjeta (link de Clip), con su abono mínimo.
  final PagoTarjetaConfig? tarjeta;

  /// En efectivo: lo recibe el arquitecto y lo confirma con su PIN.
  final bool efectivo;
  final String? arquitecto;

  /// Cuenta de Moblar para transferir (y subir el comprobante).
  final DatosTransferencia? transferencia;

  bool get alguna => tarjeta != null || efectivo || transferencia != null;

  static OpcionesAbono? fromJson(Object? v) {
    if (v is! Map<String, dynamic>) return null;
    final ef = v['efectivo'];
    final o = OpcionesAbono(
      tarjeta: v['tarjeta'] is Map<String, dynamic> ? PagoTarjetaConfig.fromJson(v['tarjeta'] as Map<String, dynamic>) : null,
      efectivo: ef is Map<String, dynamic>,
      arquitecto: ef is Map<String, dynamic> ? _sn(ef['arquitecto']) : null,
      transferencia: v['transferencia'] is Map<String, dynamic>
          ? DatosTransferencia.fromJson(v['transferencia'] as Map<String, dynamic>)
          : null,
    );
    return o.alguna ? o : null;
  }
}

/// Abonos de demostración a una compra real (solo Preview).
class AbonoDemoConfig {
  const AbonoDemoConfig({this.transferencia, this.arquitecto});

  final DatosTransferencia? transferencia;
  final String? arquitecto;

  factory AbonoDemoConfig.fromJson(Map<String, dynamic> j) => AbonoDemoConfig(
        transferencia: j['transferencia'] is Map<String, dynamic>
            ? DatosTransferencia.fromJson(j['transferencia'] as Map<String, dynamic>)
            : null,
        arquitecto: _sn(j['arquitecto']),
      );
}

class Contacto {
  const Contacto({required this.empresa, required this.telefono, required this.whatsapp});

  final String empresa;

  /// 10 dígitos nacionales.
  final String telefono;
  final String whatsapp;

  factory Contacto.fromJson(Map<String, dynamic> j) => Contacto(
        empresa: _s(j['empresa']).isEmpty ? 'MOBLAR' : _s(j['empresa']),
        telefono: _s(j['telefono']),
        whatsapp: _s(j['whatsapp']),
      );
}

class Inicio {
  const Inicio({
    required this.nombre,
    required this.contacto,
    required this.citas,
    required this.cotizaciones,
    required this.compras,
    this.ofertasVisita = const [],
    this.avisos = const [],
  });

  /// Centro de avisos (2026-10-29), del más nuevo al más viejo.
  final List<Aviso> avisos;

  final String? nombre;
  final Contacto contacto;
  final List<Cita> citas;
  final List<Cotizacion> cotizaciones;
  final List<Compra> compras;

  /// Ofertas que dejó el arquitecto al terminar cada visita (solo las
  /// completas). Por ahora solo llegan en el deployment de prueba.
  final List<OfertaVisita> ofertasVisita;

  /// Compras en curso primero (lo que el cliente quiere ver), luego las
  /// entregadas; dentro de cada grupo, en el orden del servidor.
  List<Compra> get comprasOrdenadas => [
        ...compras.where((c) => !c.lineaTiempo.entregado),
        ...compras.where((c) => c.lineaTiempo.entregado),
      ];

  factory Inicio.fromJson(Map<String, dynamic> j) => Inicio(
        nombre: _sn(_mapa(j['cliente'])['nombre']),
        contacto: Contacto.fromJson(_mapa(j['contacto'])),
        citas: _lista(j['citas']).map(Cita.fromJson).toList(),
        cotizaciones: _lista(j['cotizaciones']).map(Cotizacion.fromJson).toList(),
        compras: _lista(j['compras']).map(Compra.fromJson).toList(),
        ofertasVisita: _lista(j['ofertasVisita'])
            .map(OfertaVisita.fromJson)
            .where((o) => o.completa)
            .toList(),
        avisos: _lista(j['avisos']).map(Aviso.fromJson).where((a) => a.id.isNotEmpty && a.momento != null).toList(),
      );
}

/// Un aviso del centro de avisos (lo arma el ERP con lo que ya tiene fecha).
class Aviso {
  const Aviso({required this.id, required this.fecha, required this.titulo, required this.texto, required this.destino});

  final String id;
  final String fecha;
  final String titulo;
  final String texto;

  /// citas | cotizaciones | compra
  final String destino;

  DateTime? get momento => DateTime.tryParse(fecha);

  factory Aviso.fromJson(Map<String, dynamic> j) => Aviso(
        id: _s(j['id']),
        fecha: _s(j['fecha']),
        titulo: _s(j['titulo']),
        texto: _s(j['texto']),
        destino: _s(j['destino']),
      );
}

// ---------------------------------------------------------------------------
// Detalle del mueble: GET /api/cliente/proyectos/:id/detalle
// (espejo de clienteProyectoDetalle.ts del ERP)
// ---------------------------------------------------------------------------

class Tono {
  const Tono({required this.nombre, this.hex, this.miniatura, this.galeria = const []});

  final String nombre;

  /// "#RRGGBB" o null si el catálogo no trae muestra.
  final String? hex;

  /// Ruta de la foto de la muestra (300×300) en el ERP; null = solo color.
  final String? miniatura;

  /// Rutas de la galería a pantalla completa (1600×1200).
  final List<String> galeria;

  bool get tieneFotos => miniatura != null || galeria.isNotEmpty;

  factory Tono.fromJson(Map<String, dynamic> j) => Tono(
        nombre: _s(j['nombre']),
        hex: _sn(j['hex']),
        miniatura: _sn(j['miniatura']),
        galeria: j['galeria'] is List
            ? (j['galeria'] as List).whereType<String>().where((t) => t.trim().isNotEmpty).toList()
            : const [],
      );
}

class PiezaPedido {
  const PiezaPedido({
    required this.nombre,
    required this.cantidad,
    this.medidas,
    this.fondo,
    this.tono,
  });

  final String nombre;
  final int cantidad;
  final String? medidas;
  final String? fondo;
  final String? tono;

  factory PiezaPedido.fromJson(Map<String, dynamic> j) => PiezaPedido(
        nombre: _s(j['nombre']),
        cantidad: (_n(j['cantidad'])?.toInt() ?? 1).clamp(1, 9999).toInt(),
        medidas: _sn(j['medidas']),
        fondo: _sn(j['fondo']),
        tono: _sn(j['tono']),
      );
}

class DetalleProyecto {
  const DetalleProyecto({
    required this.id,
    this.mueble,
    this.imagenDiseno,
    this.medidas,
    this.piezas = const [],
    this.tonos = const [],
    this.incluye = const [],
    this.porTuCuenta = const [],
  });

  final String id;
  final String? mueble;

  /// URL firmada temporal (≈1 h) de la imagen del diseño en Moblo.
  final String? imagenDiseno;
  final String? medidas;
  final List<PiezaPedido> piezas;
  final List<Tono> tonos;
  final List<String> incluye;
  final List<String> porTuCuenta;

  bool get tieneContenido =>
      imagenDiseno != null ||
      medidas != null ||
      piezas.isNotEmpty ||
      tonos.isNotEmpty ||
      incluye.isNotEmpty ||
      porTuCuenta.isNotEmpty;

  static List<String> _textos(Object? v) =>
      v is List ? v.whereType<String>().where((t) => t.trim().isNotEmpty).toList() : const [];

  factory DetalleProyecto.fromJson(Map<String, dynamic> j) => DetalleProyecto(
        id: _s(j['id']),
        mueble: _sn(j['mueble']),
        imagenDiseno: _sn(j['imagenDiseno']),
        medidas: _sn(j['medidas']),
        piezas: _lista(j['piezas']).map(PiezaPedido.fromJson).where((p) => p.nombre.isNotEmpty).toList(),
        tonos: _lista(j['tonos']).map(Tono.fromJson).where((t) => t.nombre.isNotEmpty).toList(),
        incluye: _textos(j['incluye']),
        porTuCuenta: _textos(j['porTuCuenta']),
      );
}

/// URL firmada (vence en minutos) del comprobante de un pago.
class Comprobante {
  const Comprobante({required this.url, required this.esPdf});

  final Uri url;
  final bool esPdf;
}

/// QR de llegada del arquitecto (GET /api/cliente/citas/:id/llegada).
///
/// El QR solo existe cuando el servidor ya comprobó la llegada: el arquitecto
/// a menos de 300 m del domicilio, o (proximidad, 2026-11-22) el cliente
/// confirmó con su ubicación que están juntos. `estado`: no_aplica | esperando
/// | confirmar | listo | renovar | llego. "confirmar" = mostrar el botón
/// "Confirmar que está aquí".
class LlegadaCita {
  const LlegadaCita({required this.estado, required this.texto, this.qr, this.codigo});

  final String estado;
  final String texto;
  final String? qr;
  final String? codigo;

  bool get listo => estado == 'listo' && qr != null && codigo != null;

  /// El arquitecto tocó "Llegué" y el cliente puede confirmar con su ubicación.
  bool get confirmar => estado == 'confirmar';

  factory LlegadaCita.fromJson(Map<String, dynamic> j) => LlegadaCita(
        estado: j['estado'] is String ? j['estado'] as String : 'no_aplica',
        texto: j['texto'] is String ? j['texto'] as String : '',
        qr: j['qr'] is String ? j['qr'] as String : null,
        codigo: j['codigo'] is String ? j['codigo'] as String : null,
      );
}

/// Lo que respondió POST /api/cliente/citas/:id/llegada ("Confirmar que está
/// aquí"). `resultado`: ok | sin_lectura | lectura_vieja | precision_baja | lejos.
class RespuestaProximidad {
  const RespuestaProximidad({required this.resultado, required this.texto});

  final String resultado;
  final String texto;

  bool get ok => resultado == 'ok';

  factory RespuestaProximidad.fromJson(Map<String, dynamic> j) => RespuestaProximidad(
        resultado: j['resultado'] is String ? j['resultado'] as String : '',
        texto: j['texto'] is String ? j['texto'] as String : '',
      );
}

// ---------------------------------------------------------------------------
// Abonar con tarjeta: link de pago de Clip (clientePagoTarjeta.ts del ERP).
// La comisión la paga el cliente; los montos los calcula el servidor.
// ---------------------------------------------------------------------------

class PagoTarjetaConfig {
  const PagoTarjetaConfig({required this.abonoMinimo});

  /// Abono mínimo (si debe menos, el mínimo es su saldo).
  final num abonoMinimo;

  factory PagoTarjetaConfig.fromJson(Map<String, dynamic> j) =>
      PagoTarjetaConfig(abonoMinimo: _n(j['abonoMinimo']) ?? 1000);
}

/// Desglose de un abono con tarjeta.
class CotizacionAbono {
  const CotizacionAbono({
    required this.neto,
    required this.cobro,
    required this.comision,
    required this.liquida,
    required this.saldo,
  });

  /// Lo que se aplica al saldo.
  final num neto;

  /// Lo que se carga a la tarjeta (neto + comisión).
  final num cobro;
  final num comision;
  final bool liquida;
  final num saldo;

  factory CotizacionAbono.fromJson(Map<String, dynamic> j) => CotizacionAbono(
        neto: _n(j['neto']) ?? 0,
        cobro: _n(j['cobro']) ?? 0,
        comision: _n(j['comision']) ?? 0,
        liquida: j['liquida'] == true,
        saldo: _n(j['saldo']) ?? 0,
      );
}

/// Link de pago generado: se abre la página segura de Clip.
class LinkPagoTarjeta {
  const LinkPagoTarjeta({
    required this.id,
    required this.url,
    required this.ticket,
    required this.cotizacion,
    this.expira,
  });

  final String id;
  final String url;

  /// Para consultar el estado de ESTE link (firmado con la cuenta).
  final String ticket;
  final CotizacionAbono cotizacion;
  final String? expira;

  factory LinkPagoTarjeta.fromJson(Map<String, dynamic> j) => LinkPagoTarjeta(
        id: _s(j['id']),
        url: _s(j['url']),
        ticket: _s(j['ticket']),
        cotizacion: CotizacionAbono.fromJson(j),
        expira: _sn(j['expira']),
      );
}

/// Estado de un link: pendiente | pagado | vencido | cancelado | desconocido.
class EstadoPagoTarjeta {
  const EstadoPagoTarjeta({required this.estado, this.recibo, this.registrado = false});

  final String estado;
  final String? recibo;

  /// Ya se aplicó al estado de cuenta (en la fase de pruebas, nunca).
  final bool registrado;

  bool get pagado => estado == 'pagado';
  bool get pendiente => estado == 'pendiente';

  factory EstadoPagoTarjeta.fromJson(Map<String, dynamic> j) => EstadoPagoTarjeta(
        estado: _s(j['estado']).isEmpty ? 'desconocido' : _s(j['estado']),
        recibo: _sn(j['recibo']),
        registrado: j['registrado'] == true,
      );
}

/// Pago con tarjeta en curso. Se guarda en el teléfono porque en la versión
/// web la página de Clip se abre en la misma pestaña: al regresar, la app
/// arranca de nuevo y revisa este pago.
class PagoPendiente {
  const PagoPendiente({
    required this.id,
    required this.ticket,
    required this.compraId,
    required this.neto,
    required this.cobro,
    this.oferta = false,
  });

  final String id;
  final String ticket;

  /// Compra (projects.id) o, con [oferta], la cita de la oferta de la demo.
  final String compraId;
  final num neto;
  final num cobro;

  /// Abono a la oferta de la demostración (no a una compra del ERP).
  final bool oferta;

  Map<String, dynamic> toJson() => {
        'id': id,
        'ticket': ticket,
        'compraId': compraId,
        'neto': neto,
        'cobro': cobro,
        'oferta': oferta,
      };

  /// null si el guardado está incompleto.
  static PagoPendiente? fromJson(Map<String, dynamic> j) {
    final id = _s(j['id']);
    final ticket = _s(j['ticket']);
    if (id.isEmpty || ticket.isEmpty) return null;
    return PagoPendiente(
      id: id,
      ticket: ticket,
      compraId: _s(j['compraId']),
      neto: _n(j['neto']) ?? 0,
      cobro: _n(j['cobro']) ?? 0,
      oferta: j['oferta'] == true,
    );
  }
}

/// A qué se abona con tarjeta: una compra del ERP o (demostración) la oferta
/// de la visita ya adquirida.
class DestinoAbono {
  DestinoAbono.compra(Compra c)
      : id = c.id,
        claveLocal = c.id,
        oferta = false,
        saldo = c.cuenta?.saldo ?? 0,
        abonoMinimo = c.abonar?.tarjeta?.abonoMinimo ?? c.pagoTarjeta?.abonoMinimo ?? 1000,
        factura = true;

  const DestinoAbono.oferta({
    required String citaId,
    required this.saldo,
    required this.abonoMinimo,
    required this.factura,
    String? clave,
  })  : id = citaId,
        claveLocal = clave ?? citaId,
        oferta = true;

  /// projects.id (compra) o appointments.id (oferta). Es lo que va al servidor.
  final String id;

  /// Llave de los abonos de la demo en el teléfono: la compra, o la cita con
  /// su opción (A3, `OfertaVisita.clave`).
  final String claveLocal;
  final bool oferta;
  final num saldo;
  final num abonoMinimo;

  /// Solo oferta: la variante que eligió al adquirir.
  final bool factura;
}

/// Demostración: un abono hecho desde la app a la oferta ya adquirida (solo
/// en memoria, igual que el anticipo de la demo).
class AbonoDemo {
  const AbonoDemo({
    required this.fecha,
    required this.monto,
    required this.metodo,
    required this.validado,
  });

  final DateTime fecha;

  /// Lo que se aplica al saldo (sin la comisión de la tarjeta).
  final num monto;

  /// "Efectivo" | "Transferencia" | "Tarjeta"
  final String metodo;

  /// false = transferencia en revisión (no resta del saldo hasta validarla).
  final bool validado;

  Map<String, dynamic> toJson() => {
        'fecha': fecha.toIso8601String(),
        'monto': monto,
        'metodo': metodo,
        'validado': validado,
      };

  static AbonoDemo? fromJson(Object? v) {
    if (v is! Map) return null;
    final f = DateTime.tryParse('${v['fecha']}');
    final m = v['monto'];
    if (f == null || m is! num || v['metodo'] is! String) return null;
    return AbonoDemo(fecha: f, monto: m, metodo: v['metodo'] as String, validado: v['validado'] == true);
  }
}
