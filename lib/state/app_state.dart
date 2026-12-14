import 'dart:async';
import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../data/actualizador.dart';
import '../data/repositorio.dart';
import '../data/scraper.dart';
import '../logic/color_engine.dart';
import '../logic/economia.dart';
import '../logic/prediccion.dart';
import '../logic/tabla_builders.dart';
import '../logic/tabla_model.dart';
import '../models/prediccion_guardada.dart';
import '../models/regla_color.dart';
import '../models/sorteo.dart';

/// Estado central de la app: datos, reglas y filtros activos.
///
/// La base puede tener decenas de miles de sorteos, así que se indexa por
/// año y lotería al cargarla. Filtrar una tabla pasa a ser una búsqueda en
/// el índice en lugar de recorrer toda la lista en cada `build`.
class AppState extends ChangeNotifier {
  AppState(this._repo);

  final Repositorio _repo;
  final ScraperLotteryCorner _scraper = ScraperLotteryCorner();
  late final Actualizador _actualizador = Actualizador(scraper: _scraper);

  List<Sorteo> _datos = <Sorteo>[];
  Map<String, List<Sorteo>> _porAnioEstado = <String, List<Sorteo>>{};
  List<int> _aniosInt = <int>[];
  List<String> _aniosTexto = <String>[];
  Map<int, int> _conteoPorAnio = <int, int>{};
  Map<String, int> _conteoPorEstado = <String, int>{};
  List<ReglaColor> _reglas = <ReglaColor>[];
  Map<String, String> _coloresManuales = <String, String>{};
  List<PrediccionGuardada> _historial = <PrediccionGuardada>[];
  DateTime? _ultimaLecturaAlertas;
  DateTime? _panelLimpiado;
  ColorEngine _motor = ColorEngine(const <ReglaColor>[]);
  PagoBanca _pago = const PagoBanca();

  bool _cargando = true;
  String? _error;
  String? _anio;
  int? _mes;
  String _estado = 'FL';
  bool _secuencia1 = false;
  int _vista = 1;
  double _zoom = 1;

  List<Sorteo>? _cacheFiltrados;
  TablaExportable? _tablaCache;
  String _firmaTabla = '';
  String? _ultimaFecha;
  int _reglasVersion = 0;
  int _coloresVersion = 0;
  Timer? _guardadoFiltros;

  // --- getters -------------------------------------------------------------

  List<Sorteo> get datos => _datos;
  List<ReglaColor> get reglas => _reglas;

  /// Color puesto a mano en cada casilla (`aaaammdd|turno` → hex). Manda por
  /// encima de cualquier regla.
  Map<String, String> get coloresManuales => _coloresManuales;
  List<PrediccionGuardada> get historial => _historial;
  bool get cargando => _cargando;
  String? get error => _error;
  String? get anio => _anio;
  int? get mes => _mes;
  String get estado => _estado;
  int get vista => _vista;

  /// Si el motor incluye ademas la secuencia de un solo fijo.
  bool get secuencia1 => _secuencia1;

  List<int> get tamaniosPrediccion =>
      MotorPrediccion.tamanios(conSecuencia1: _secuencia1);
  double get zoom => _zoom;
  ColorEngine get motor => _motor;
  PagoBanca get pago => _pago;
  int get totalRegistros => _datos.length;
  String? get ultimaFecha => _ultimaFecha;
  int get cantidadAnios => _aniosInt.length;

  List<String> get anios => _aniosTexto;

  Map<int, int> get conteoPorAnio => _conteoPorAnio;

  Map<String, int> get conteoPorEstado => _conteoPorEstado;

  List<int> get mesesVisibles =>
      _mes == null ? List<int>.generate(12, (i) => i + 1) : <int>[_mes!];

  List<Sorteo> get filtrados {    final cache = _cacheFiltrados;
    if (cache != null) return cache;

    final bucket = _porAnioEstado['${_anio ?? ''}|$_estado'] ?? const <Sorteo>[];
    final salida = _mes == null
        ? bucket
        : bucket.where((sorteo) => sorteo.mes == _mes).toList();
    _cacheFiltrados = salida;
    return salida;
  }

  /// Sorteos de un estado y turno, en orden cronológico.
  ///
  /// Usa el índice por año para no recorrer toda la base desde la pantalla de
  /// estadísticas.
  List<Sorteo> registrosDe(String estado, String turno, {int? anio}) {
    final salida = <Sorteo>[];
    if (anio != null) {
      final bucket = _porAnioEstado['$anio|$estado'];
      if (bucket == null) return salida;
      for (final sorteo in bucket) {
        if (sorteo.draw == turno) salida.add(sorteo);
      }
      return salida;
    }

    for (final anioActual in _aniosInt) {
      final bucket = _porAnioEstado['$anioActual|$estado'];
      if (bucket == null) continue;
      for (final sorteo in bucket) {
        if (sorteo.draw == turno) salida.add(sorteo);
      }
    }
    return salida;
  }

  // --- ciclo de vida -------------------------------------------------------

  Future<void> init() async {
    try {
      _reglas = await _repo.cargarReglas();
      _motor = ColorEngine(_reglas);
      _reglasVersion++;
      // Los colores manuales se cargan aparte: si el almacenamiento no
      // contesta, la app arranca igual y la tabla se ve como siempre.
      _cargarColoresManuales();

      _historial = await _repo.cargarHistorial();
      // La fusión con la copia externa también va aparte: si el teléfono no
      // contesta, la app arranca igual con el historial de adentro.
      unawaited(_fusionarHistorialDescargas());
      final pagoGuardado = await _repo.cargarPago();
      if (pagoGuardado != null) _pago = pagoGuardado;
    // La marca de leídas se carga aparte: si el almacenamiento no responde,
    // no debe bloquear el arranque de la app.
    _cargarMarcaAlertas();

      _datos = await _repo.cargarDatos();
      _reindexar();

      _anio = _anioPorDefecto();
      await _cargarFiltros();
      _error = null;
    } catch (e) {
      _error = 'No se pudo cargar la base local: $e';
    }
    _cargando = false;
    notifyListeners();
  }

  void _reindexar() {
    final mapa = <String, List<Sorteo>>{};
    for (final sorteo in _datos) {
      final clave = '${sorteo.anio}|${sorteo.state}';
      (mapa[clave] ??= <Sorteo>[]).add(sorteo);
    }
    _porAnioEstado = mapa;

    final anios = <int>{};
    final conteoAnio = <int, int>{};
    final conteoEstado = <String, int>{};
    for (final sorteo in _datos) {
      anios.add(sorteo.anio);
      conteoAnio[sorteo.anio] = (conteoAnio[sorteo.anio] ?? 0) + 1;
      conteoEstado[sorteo.state] = (conteoEstado[sorteo.state] ?? 0) + 1;
    }
    _aniosInt = anios.toList()..sort();
    _aniosTexto = _aniosInt.map((a) => '$a').toList();
    _conteoPorAnio = conteoAnio;
    _conteoPorEstado = conteoEstado;

    final ultimo = _datos.isEmpty ? null : _datos.last;
    _ultimaFecha = ultimo == null
        ? null
        : '${ultimo.dia.toString().padLeft(2, '0')}/'
            '${ultimo.mes.toString().padLeft(2, '0')}/${ultimo.anio}';

    _invalidar();
  }

  /// Año que se muestra al abrir: el más reciente con datos suficientes.  ///
  /// La base suele terminar a mitad de año, así que un año con solo unas
  /// semanas de sorteos dejaría la tabla casi vacía en el primer arranque.
  String? _anioPorDefecto() {
    if (_aniosInt.isEmpty) return null;
    // Se abre en el ano en curso: es la foto que el jugador quiere ver.
    final hoy = '${DateTime.now().year}';
    if (_aniosTexto.contains(hoy)) return hoy;
    var maximo = 0;
    for (final valor in _conteoPorAnio.values) {
      if (valor > maximo) maximo = valor;
    }
    final umbral = maximo * 0.6;
    for (var i = _aniosInt.length - 1; i >= 0; i--) {
      final anio = _aniosInt[i];
      if ((_conteoPorAnio[anio] ?? 0) >= umbral) return '$anio';
    }
    return _aniosTexto.last;
  }

  // --- filtros -------------------------------------------------------------

  void setAnio(String? valor) {
    if (_anio == valor) return;
    _anio = valor;
    _invalidar();
    _persistirFiltros();
    notifyListeners();
  }

  void setMes(int? valor) {
    if (_mes == valor) return;
    _mes = valor;
    _invalidar();
    _persistirFiltros();
    notifyListeners();
  }

  void setEstado(String valor) {
    if (_estado == valor) return;
    _estado = valor;
    _invalidar();
    _persistirFiltros();
    notifyListeners();
  }

  void setVista(int valor) {
    if (_vista == valor) return;
    _vista = valor;
    _invalidar();
    _persistirFiltros();
    notifyListeners();
  }

  void setSecuencia1(bool valor) {
    if (_secuencia1 == valor) return;
    _secuencia1 = valor;
    _persistirFiltros();
    notifyListeners();
  }

  void setZoom(double valor) {
    final nuevo = valor.clamp(0.6, 2.0);
    if ((_zoom - nuevo).abs() < 0.001) return;
    _zoom = nuevo;
    _persistirFiltros();
    notifyListeners();
  }

  // --- reglas --------------------------------------------------------------

  Future<void> agregarRegla(ReglaColor regla) async {
    _reglas = <ReglaColor>[..._reglas, regla];
    _motor = ColorEngine(_reglas);
    _reglasVersion++;
    await _repo.guardarReglas(_reglas);
    _invalidar();
    notifyListeners();
  }

  Future<void> eliminarRegla(int indice) async {
    if (indice < 0 || indice >= _reglas.length) return;
    final copia = <ReglaColor>[..._reglas]..removeAt(indice);
    _reglas = copia;
    _motor = ColorEngine(_reglas);
    _reglasVersion++;
    await _repo.guardarReglas(_reglas);
    _invalidar();
    notifyListeners();
  }

  // --- tabla ---------------------------------------------------------------

  TablaExportable? construirTabla() {
    final anioNum = int.tryParse(_anio ?? '');
    if (anioNum == null) return null;

    final firma =
        '$anioNum|$_mes|$_estado|$_vista|$_reglasVersion|$_coloresVersion';
    final cache = _tablaCache;
    if (cache != null && _firmaTabla == firma) return cache;

    final tabla = _vista == 0
        ? construirCubabingo(
            estado: _estado,
            anio: anioNum,
            meses: mesesVisibles,
            sorteos: filtrados,
            colorDe: colorDe,
            colorManual: colorManualDe,
          )
        : construirSensei(
            estado: _estado,
            anio: anioNum,
            meses: mesesVisibles,
            sorteos: filtrados,
            colorDe: colorDe,
            colorManual: colorManualDe,
          );

    _tablaCache = tabla;
    _firmaTabla = firma;
    return tabla;
  }

  Color? colorDe(String fijo) => _motor.colorFijo(fijo);

  /// Color manual de una casilla, si se le puso uno.
  Color? colorManualDe(String clave) {
    final hex = _coloresManuales[clave];
    if (hex == null) return null;
    try {
      return ReglaColor.colorDe(hex);
    } catch (_) {
      return null;
    }
  }

  /// Pinta (o despinta, con `hex` nulo) una casilla a mano. El color queda por
  /// encima de cualquier regla y se guarda para la próxima vez.
  Future<void> setColorManual(String clave, String? hex) async {
    if (hex == null) {
      _coloresManuales.remove(clave);
    } else {
      _coloresManuales[clave] = hex;
    }
    _coloresVersion++;
    _invalidar();
    notifyListeners();
    try {
      await _repo.guardarColoresManuales(_coloresManuales);
    } catch (_) {
      // Si no se puede guardar, el color queda puesto hasta cerrar la app.
    }
  }

  // --- pago de la banca ----------------------------------------------------

  /// Cambia el pago configurado. Afecta a todas las cuentas de dinero de la
  /// app: coberturas, simulador y auditoría.
  Future<void> setPago(PagoBanca pago) async {
    _pago = pago;
    notifyListeners();
    try {
      await _repo.guardarPago(pago);
    } catch (_) {
      // Si no se puede persistir, la sesión queda con el pago nuevo.
    }
  }

  // --- historial de predicciones -------------------------------------------

  /// Guarda el historial adentro y manda su copia a `Descargas/vtablasppl`.
  ///
  /// La copia va por su cuenta: escribir en la carpeta pública puede tardar o
  /// no estar permitido, y la pantalla no tiene por qué esperarla.
  Future<void> _guardarHistorial() async {
    await _repo.guardarHistorial(_historial);
    unawaited(_repo.guardarHistorialDescargas(_historial));
  }

  Future<void> registrarPrediccion(PrediccionGuardada prediccion) async {
    _historial = <PrediccionGuardada>[prediccion, ..._historial];
    if (_historial.length > 100) {
      _historial = _historial.sublist(0, 100);
    }
    await _guardarHistorial();
    notifyListeners();
  }

  /// Reemplaza la predicción del mismo sorteo, en su lugar del historial.
  ///
  /// Se usa cuando cambia el modo de cálculo (secuencia 1 encendida o
  /// apagada): la tarjeta vieja quedaría mintiendo sobre lo que eligió el
  /// motor. Si no hay ninguna de ese sorteo, no hace nada.
  Future<bool> reemplazarPrediccionDelSorteo(
    PrediccionGuardada prediccion,
  ) async {
    final indice = _historial.indexWhere(
      (p) =>
          p.estado == prediccion.estado &&
          p.turno == prediccion.turno &&
          p.ordenUltimo == prediccion.ordenUltimo,
    );
    if (indice < 0) return false;

    _historial = <PrediccionGuardada>[
      for (var i = 0; i < _historial.length; i++)
        if (i == indice) prediccion else _historial[i],
    ];
    await _guardarHistorial();
    notifyListeners();
    return true;
  }

  /// Borra una sola predicción (identificada por su fecha ISO).
  Future<void> eliminarPrediccion(String fecha) async {
    _historial = <PrediccionGuardada>[
      for (final prediccion in _historial)
        if (prediccion.fecha != fecha) prediccion,
    ];
    await _guardarHistorial();
    notifyListeners();
  }

  Future<void> _cargarColoresManuales() async {
    try {
      final colores = await _repo.cargarColoresManuales();
      if (colores.isEmpty) return;
      _coloresManuales = colores;
      _coloresVersion++;
      _invalidar();
      notifyListeners();
    } catch (_) {
      // Sin colores guardados la tabla se ve igual.
    }
  }

  DateTime? get ultimaLecturaAlertas => _ultimaLecturaAlertas;

  Future<void> _cargarMarcaAlertas() async {
    try {
      final marca = await _repo.cargarUltimaLecturaAlertas();
      if (marca != null) {
        _ultimaLecturaAlertas = marca;
        notifyListeners();
      }
      final limpieza = await _repo.cargarPanelLimpiado();
      if (limpieza != null) {
        _panelLimpiado = limpieza;
        notifyListeners();
      }
    } catch (_) {
      // Sin marca guardada, todo cuenta como no leído.
    }
  }

  /// Alertas que llegaron después de la última vez que se abrió el panel.
  int get alertasNoLeidas {
    final desde = _ultimaLecturaAlertas;
    if (desde == null) return alertas.length;
    var total = 0;
    for (final alerta in alertas) {
      final fecha = DateTime.tryParse(alerta.fecha);
      if (fecha == null || fecha.isAfter(desde)) total++;
    }
    return total;
  }

  Future<void> marcarAlertasLeidas() async {
    _ultimaLecturaAlertas = DateTime.now();
    try {
      await _repo.guardarUltimaLecturaAlertas(_ultimaLecturaAlertas!);
    } catch (_) {
      // Si no se puede guardar, al menos la sesión queda marcada.
    }
    notifyListeners();
  }

  /// Limpia el panel de notificaciones.
  ///
  /// Solo deja de mostrar las alertas: las predicciones siguen en Prdcn, que
  /// es el registro de lo que se jugó. Antes esta acción las borraba del
  /// historial, y con ellas la jugada y su resultado.
  Future<void> limpiarPanelAlertas() async {
    _panelLimpiado = DateTime.now();
    try {
      await _repo.guardarPanelLimpiado(_panelLimpiado!);
    } catch (_) {
      // Si no se puede guardar, al menos la sesión queda limpia.
    }
    notifyListeners();
  }

  /// Alertas = predicciones que se guardaron solas por una señal y que siguen
  /// visibles en el panel (las anteriores a la última limpieza ya no).
  List<PrediccionGuardada> get alertas => <PrediccionGuardada>[
        for (final prediccion in _historial)
          if (prediccion.motivo != null && _visibleEnPanel(prediccion))
            prediccion,
      ];

  bool _visibleEnPanel(PrediccionGuardada prediccion) {
    final desde = _panelLimpiado;
    if (desde == null) return true;
    final fecha = DateTime.tryParse(prediccion.fecha);
    if (fecha == null) return true;
    return fecha.isAfter(desde);
  }

  Future<void> borrarHistorial() async {
    _historial = <PrediccionGuardada>[];
    await _guardarHistorial();
    notifyListeners();
  }

  /// Suma al historial lo que haya en `Descargas/vtablasppl/Prdcn.json`.
  ///
  /// El archivo externo es la copia que sobrevive a una desinstalación: si
  /// trae predicciones que el teléfono no tiene, se recuperan. Si el teléfono
  /// tiene más, se quedan las dos y se vuelve a escribir el archivo.
  Future<void> _fusionarHistorialDescargas() async {
    try {
      final externo = await _repo.cargarHistorialDescargas();
      if (externo.isEmpty) {
        if (_historial.isNotEmpty) {
          await _repo.guardarHistorialDescargas(_historial);
        }
        return;
      }
      final conocidas = <String>{for (final p in _historial) p.fecha};
      final nuevas = <PrediccionGuardada>[
        for (final prediccion in externo)
          if (conocidas.add(prediccion.fecha)) prediccion,
      ];
      if (nuevas.isEmpty) return;
      _historial = <PrediccionGuardada>[..._historial, ...nuevas]
        ..sort((a, b) => b.fecha.compareTo(a.fecha));
      if (_historial.length > 100) {
        _historial = _historial.sublist(0, 100);
      }
      await _guardarHistorial();
    } catch (_) {
      // Si el archivo externo está roto, el historial interno sigue mandando.
    }
  }

  // --- actualización -------------------------------------------------------

  Future<ResultadoActualizacion> actualizar(ProgresoCallback onProgreso) async {
    final resultado = await _actualizador.ejecutar(
      actuales: _datos,
      onProgreso: onProgreso,
    );
    _datos = resultado.datos;
    _reindexar();

    if (_anio == null || !_aniosTexto.contains(_anio)) {
      _anio = _anioPorDefecto();
    }
    _error = null;
    notifyListeners();
    await _repo.guardarDatos(_datos);
    return resultado;
  }

  void _invalidar() {
    _cacheFiltrados = null;
    _tablaCache = null;
    _firmaTabla = '';
  }

  Future<void> _cargarFiltros() async {
    Map<String, dynamic>? guardado;
    try {
      guardado = await _repo.cargarFiltros();
    } catch (_) {
      return;
    }
    if (guardado == null) return;

    final anio = guardado['anio'];
    if (anio is String && _aniosTexto.contains(anio)) _anio = anio;

    final mes = guardado['mes'];
    if (mes is int && mes >= 1 && mes <= 12) _mes = mes;

    final estado = guardado['estado'];
    if (estado is String && kEstados.contains(estado)) _estado = estado;

    final vista = guardado['vista'];
    if (vista is int && (vista == 0 || vista == 1)) _vista = vista;

    final secuencia1 = guardado['secuencia1'];
    if (secuencia1 is bool) _secuencia1 = secuencia1;

    final zoom = guardado['zoom'];
    if (zoom is num && zoom >= 0.6 && zoom <= 2.0) {
      _zoom = zoom.toDouble();
    }

    _invalidar();
  }

  /// Guarda el filtro con un pequeño retardo (el zoom cambia muchas veces).
  void _persistirFiltros() {
    _guardadoFiltros?.cancel();
    _guardadoFiltros = Timer(const Duration(milliseconds: 400), () {
      _repo.guardarFiltros(<String, dynamic>{
        'anio': _anio,
        'mes': _mes,
        'estado': _estado,
        'vista': _vista,
        'secuencia1': _secuencia1,
        'zoom': _zoom,
      });
    });
  }

  @override
  void dispose() {
    _guardadoFiltros?.cancel();
    _scraper.cerrar();
    super.dispose();
  }
}
