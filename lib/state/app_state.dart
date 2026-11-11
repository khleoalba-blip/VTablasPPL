import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';

import '../data/actualizador.dart';
import '../data/repositorio.dart';
import '../data/scraper.dart';
import '../logic/color_engine.dart';
import '../logic/tabla_builders.dart';
import '../logic/tabla_model.dart';
import '../models/regla_color.dart';
import '../models/sorteo.dart';

/// Estado central de la app: datos, reglas y filtros activos.
class AppState extends ChangeNotifier {
  AppState(this._repo);

  final Repositorio _repo;
  final ScraperLotteryCorner _scraper = ScraperLotteryCorner();
  late final Actualizador _actualizador =
      Actualizador(scraper: _scraper);

  List<Sorteo> _datos = <Sorteo>[];
  List<ReglaColor> _reglas = <ReglaColor>[];
  ColorEngine _motor = ColorEngine(const <ReglaColor>[]);

  bool _cargando = true;
  String? _error;
  String? _anio;
  int? _mes;
  String _estado = 'FL';
  int _vista = 0;
  double _zoom = 1;

  List<Sorteo>? _cacheFiltrados;

  // --- getters -------------------------------------------------------------

  List<Sorteo> get datos => _datos;
  List<ReglaColor> get reglas => _reglas;
  bool get cargando => _cargando;
  String? get error => _error;
  String? get anio => _anio;
  int? get mes => _mes;
  String get estado => _estado;
  int get vista => _vista;
  double get zoom => _zoom;
  ColorEngine get motor => _motor;

  List<String> get anios {
    final conjunto = <int>{};
    for (final sorteo in _datos) {
      final fecha = sorteo.fecha;
      if (fecha != null) conjunto.add(fecha.year);
    }
    final lista = conjunto.toList()..sort();
    return lista.map((a) => '$a').toList();
  }

  List<int> get mesesVisibles =>
      _mes == null ? List<int>.generate(12, (i) => i + 1) : <int>[_mes!];

  List<Sorteo> get filtrados {
    final cache = _cacheFiltrados;
    if (cache != null) return cache;
    final anioNum = int.tryParse(_anio ?? '');
    final salida = <Sorteo>[];
    for (final sorteo in _datos) {
      if (sorteo.state != _estado) continue;
      final fecha = sorteo.fecha;
      if (fecha == null) continue;
      if (anioNum != null && fecha.year != anioNum) continue;
      if (_mes != null && fecha.month != _mes) continue;
      salida.add(sorteo);
    }
    _cacheFiltrados = salida;
    return salida;
  }

  int get totalRegistros => _datos.length;

  String? get ultimaFecha {
    DateTime? maxima;
    for (final sorteo in _datos) {
      final fecha = sorteo.fecha;
      if (fecha == null) continue;
      if (maxima == null || fecha.isAfter(maxima)) maxima = fecha;
    }
    if (maxima == null) return null;
    return '${maxima.day.toString().padLeft(2, '0')}/'
        '${maxima.month.toString().padLeft(2, '0')}/${maxima.year}';
  }

  // --- ciclo de vida -------------------------------------------------------

  Future<void> init() async {
    try {
      _reglas = await _repo.cargarReglas();
      _motor = ColorEngine(_reglas);
      _datos = await _repo.cargarDatos();
      _anio = anios.isEmpty ? null : anios.last;
      _error = null;
    } catch (e) {
      _error = 'No se pudo cargar la base local: $e';
    }
    _cargando = false;
    _invalidar();
    notifyListeners();
  }

  // --- filtros -------------------------------------------------------------

  void setAnio(String? valor) {
    if (_anio == valor) return;
    _anio = valor;
    _invalidar();
    notifyListeners();
  }

  void setMes(int? valor) {
    if (_mes == valor) return;
    _mes = valor;
    _invalidar();
    notifyListeners();
  }

  void setEstado(String valor) {
    if (_estado == valor) return;
    _estado = valor;
    _invalidar();
    notifyListeners();
  }

  void setVista(int valor) {
    if (_vista == valor) return;
    _vista = valor;
    notifyListeners();
  }

  void setZoom(double valor) {
    final nuevo = valor.clamp(0.6, 2.0);
    if ((_zoom - nuevo).abs() < 0.001) return;
    _zoom = nuevo;
    notifyListeners();
  }

  // --- reglas --------------------------------------------------------------

  Future<void> agregarRegla(ReglaColor regla) async {
    _reglas = <ReglaColor>[..._reglas, regla];
    _motor = ColorEngine(_reglas);
    await _repo.guardarReglas(_reglas);
    _invalidar();
    notifyListeners();
  }

  Future<void> eliminarRegla(int indice) async {
    if (indice < 0 || indice >= _reglas.length) return;
    final copia = <ReglaColor>[..._reglas]..removeAt(indice);
    _reglas = copia;
    _motor = ColorEngine(_reglas);
    await _repo.guardarReglas(_reglas);
    _invalidar();
    notifyListeners();
  }

  // --- tabla ---------------------------------------------------------------

  TablaExportable? construirTabla() {
    final anioNum = int.tryParse(_anio ?? '');
    if (anioNum == null) return null;
    final lista = filtrados;
    if (_vista == 0) {
      return construirCubabingo(
        estado: _estado,
        anio: anioNum,
        meses: mesesVisibles,
        sorteos: lista,
        colorDe: colorDe,
      );
    }
    return construirSensei(
      estado: _estado,
      anio: anioNum,
      meses: mesesVisibles,
      sorteos: lista,
      colorDe: colorDe,
    );
  }

  Color? colorDe(String fijo) => _motor.colorFijo(fijo);

  // --- actualización -------------------------------------------------------

  Future<ResultadoActualizacion> actualizar(ProgresoCallback onProgreso) async {
    final resultado = await _actualizador.ejecutar(
      actuales: _datos,
      onProgreso: onProgreso,
    );
    _datos = resultado.datos;
    await _repo.guardarDatos(_datos);
    if (_anio == null || !anios.contains(_anio)) {
      _anio = anios.isEmpty ? null : anios.last;
    }
    _error = null;
    _invalidar();
    notifyListeners();
    return resultado;
  }

  void _invalidar() {
    _cacheFiltrados = null;
  }

  @override
  void dispose() {
    _scraper.cerrar();
    super.dispose();
  }
}
