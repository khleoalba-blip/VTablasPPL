import 'dart:math';

import '../core/constants.dart';
import '../logic/color_engine.dart';
import '../models/regla_color.dart';
import '../models/sorteo.dart';

class Radar {
  const Radar(this.decenas, this.terminales);
  final List<_Conteo> decenas;
  final List<_Conteo> terminales;

  static const Radar vacio = Radar(<_Conteo>[], <_Conteo>[]);
}

class _Conteo {
  const _Conteo(this.valor, this.cuenta);
  final String valor;
  final int cuenta;
}

class Prediccion {
  const Prediccion({
    required this.fMidday,
    required this.fEvening,
    required this.diaSemana,
    required this.colorDominante,
    required this.terminalesColor,
    required this.decenasRadar,
    required this.terminalesRadar,
    required this.terminalesTransicion,
    required this.microMidday,
    required this.serieColorMidday,
    required this.microEvening,
    required this.parCromatico,
    required this.totalSorteos,
  });

  final String fMidday;
  final String fEvening;
  final String diaSemana;
  final String colorDominante;
  final List<String> terminalesColor;
  final List<String> decenasRadar;
  final List<String> terminalesRadar;
  final List<String> terminalesTransicion;
  final List<String> microMidday;
  final String serieColorMidday;
  final List<String> microEvening;
  final String parCromatico;
  final int totalSorteos;
}

/// Predictor por intersección de series cruzadas.
///
/// Port de la lógica de la app de escritorio: resonancia cromática del día,
/// radar temporal (+7, +8, +9) y transición Midday → Evening del mismo día.
///
/// Los índices se construyen una sola vez por cálculo y no se crean objetos
/// por coordenada: con 60.000+ sorteos la versión anterior (O(n²) y con una
/// asignación por comparación) congelaba la app al abrir.
class Predictor {
  Predictor({
    required this.datos,
    required this.reglas,
    this.estado = 'FL',
  });

  final List<Sorteo> datos;
  final List<ReglaColor> reglas;
  final String estado;

  Prediccion? calcular() {
    final ctx = _Contexto(datos, estado);

    final ultimosM = ctx.ultimos('M', 2);
    final ultimosE = ctx.ultimos('E', 2);
    if (ultimosM.isEmpty || ultimosE.isEmpty) return null;

    final fMidday = _fijo(ultimosM.first);
    final fEvening = _fijo(ultimosE.first);
    if (fMidday == null || fEvening == null) return null;

    final ultimoMidday = ultimosM.first;
    final diaSemana = ultimoMidday.fechaValida
        ? kDiasSemanaLargo[_indiceDiaSemana(
            ultimoMidday.anio, ultimoMidday.mes, ultimoMidday.dia)]
        : 'N/A';

    final radar8 = _radar(ctx, 'M', 8);
    final radar7 = _radar(ctx, 'M', 7);
    final radar9 = _radar(ctx, 'M', 9);

    final transicion = _transicion(ctx, ultimoMidday.date);

    final coloresDia = _analisisColorDiaSemana(ctx);
    final colorDominante = _colorDominante(coloresDia, diaSemana);
    final terminalesColor = _digitosDeColor(colorDominante);

    final decenasRadar = <String>[
      ...radar8.decenas.map((c) => c.valor),
      ...radar7.decenas.map((c) => c.valor),
      ...radar9.decenas.map((c) => c.valor),
    ];
    final terminalesRadar = <String>[
      ...radar8.terminales.map((c) => c.valor),
      ...radar7.terminales.map((c) => c.valor),
      ...radar9.terminales.map((c) => c.valor),
      if (terminalesColor.isNotEmpty) terminalesColor.first,
    ];

    final decenasEvening = transicion.decenas.isNotEmpty
        ? transicion.decenas.map((c) => c.valor).toList()
        : <String>[fEvening[0]];
    final terminalesEvening = transicion.terminales.isNotEmpty
        ? transicion.terminales.map((c) => c.valor).toList()
        : terminalesColor;

    return Prediccion(
      fMidday: fMidday,
      fEvening: fEvening,
      diaSemana: diaSemana,
      colorDominante: colorDominante,
      terminalesColor: terminalesColor,
      decenasRadar: _unicos(decenasRadar),
      terminalesRadar: _unicos(terminalesRadar),
      terminalesTransicion: _unicos(terminalesEvening),
      microMidday: _microSerie(decenasRadar, terminalesRadar),
      serieColorMidday: _serieTerminal(terminalesColor),
      microEvening: _microSerie(decenasEvening, terminalesEvening),
      parCromatico: terminalesColor.isEmpty
          ? '00'
          : '${terminalesColor.first}${terminalesColor.first}',
      totalSorteos: ctx.delEstado.length,
    );
  }

  // --- helpers -------------------------------------------------------------

  String? _fijo(Sorteo sorteo) =>
      sorteo.fijos.isEmpty ? null : sorteo.fijos.first;

  String? _decena(Sorteo sorteo) {
    final fijos = sorteo.fijos;
    if (fijos.isEmpty || fijos.first.length < 2) return null;
    return fijos.first[0];
  }

  String? _terminal(Sorteo sorteo) {
    final fijos = sorteo.fijos;
    if (fijos.isEmpty || fijos.first.length < 2) return null;
    return fijos.first[1];
  }

  bool _mismaCoord(Sorteo? a, Sorteo? b) {
    if (a == null || b == null) return a == b;
    return _decena(a) == _decena(b) && _terminal(a) == _terminal(b);
  }

  Radar _radar(_Contexto ctx, String turno, int saltos, {int entrada = 2}) {
    final sorteos = ctx.lista(turno);
    if (sorteos.length <= saltos + entrada) return Radar.vacio;

    final inicioSecuencia = sorteos.length - entrada;

    final decenas = <String, int>{};
    final terminales = <String, int>{};

    for (var i = 0; i <= sorteos.length - saltos - entrada; i++) {
      var coincide = true;
      for (var j = 0; j < entrada; j++) {
        if (!_mismaCoord(sorteos[i + j], sorteos[inicioSecuencia + j])) {
          coincide = false;
          break;
        }
      }
      if (!coincide) continue;

      final objetivo = i + entrada + saltos - 1;
      if (objetivo >= sorteos.length) continue;

      final decena = _decena(sorteos[objetivo]);
      final terminal = _terminal(sorteos[objetivo]);
      if (decena != null) decenas[decena] = (decenas[decena] ?? 0) + 1;
      if (terminal != null) {
        terminales[terminal] = (terminales[terminal] ?? 0) + 1;
      }
    }

    return Radar(_top(decenas, 3), _top(terminales, 3));
  }

  Radar _transicion(_Contexto ctx, String fecha) {
    final conteo = ctx.conteoPorFecha[fecha] ?? 0;
    final ultimo = ctx.ultimoPorFecha[fecha];
    if (conteo < 2 || ultimo == null) return Radar.vacio;

    final decenas = <String, int>{};
    final terminales = <String, int>{};

    for (final sorteo in ctx.lista('E')) {
      if (sorteo.date == fecha) continue;
      final midday = ctx.middayPorFecha[sorteo.date];
      if (midday == null) continue;
      if (!_mismaCoord(midday, ultimo)) continue;

      final decena = _decena(sorteo);
      final terminal = _terminal(sorteo);
      if (decena != null) decenas[decena] = (decenas[decena] ?? 0) + 1;
      if (terminal != null) {
        terminales[terminal] = (terminales[terminal] ?? 0) + 1;
      }
    }

    return Radar(_top(decenas, 2), _top(terminales, 2));
  }

  Map<String, Map<String, int>> _analisisColorDiaSemana(_Contexto ctx) {
    final resultado = <String, Map<String, int>>{};
    for (final sorteo in ctx.delEstado) {
      final fijo = _fijo(sorteo);
      if (!sorteo.fechaValida || fijo == null || fijo.length < 2) continue;
      final dia = kDiasSemanaLargo[
          _indiceDiaSemana(sorteo.anio, sorteo.mes, sorteo.dia)];
      final mapa = resultado.putIfAbsent(dia, () => <String, int>{});
      final colorDecena = kColorPorDigito[fijo[0]] ?? 'N/A';
      final colorTerminal = kColorPorDigito[fijo[1]] ?? 'N/A';
      mapa[colorDecena] = (mapa[colorDecena] ?? 0) + 1;
      mapa[colorTerminal] = (mapa[colorTerminal] ?? 0) + 1;
    }
    return resultado;
  }

  /// Día de la semana (0 = lunes … 6 = domingo) sin construir `DateTime`.
  static int _indiceDiaSemana(int anio, int mes, int dia) {
    var a = anio;
    var m = mes;
    if (m < 3) {
      m += 12;
      a -= 1;
    }
    final k = a % 100;
    final j = a ~/ 100;
    final h = (dia + (13 * (m + 1)) ~/ 5 + k + k ~/ 4 + j ~/ 4 + 5 * j) % 7;
    return (h + 5) % 7;
  }

  String _colorDominante(
    Map<String, Map<String, int>> colores,
    String diaSemana,
  ) {
    final mapa = colores[diaSemana];
    if (mapa == null || mapa.isEmpty) return 'N/A';
    final top = _top(mapa, 1);
    return top.isEmpty ? 'N/A' : top.first.valor;
  }

  List<String> _digitosDeColor(String color) {
    final salida = <String>[];
    kColorPorDigito.forEach((digito, nombre) {
      if (nombre == color) salida.add(digito);
    });
    salida.sort();
    return salida;
  }

  List<String> _microSerie(List<String> decenas, List<String> terminales) {
    final azar = Random();
    final decenasValidas = _unicos(decenas).take(3).toList();
    final terminalesValidas = _unicos(terminales).take(2).toList();

    final d = decenasValidas.isEmpty
        ? List<String>.generate(2, (_) => '${azar.nextInt(10)}')
        : decenasValidas;
    final t = terminalesValidas.isEmpty
        ? List<String>.generate(2, (_) => '${azar.nextInt(10)}')
        : terminalesValidas;

    final jugadas = <String>{};
    for (final decena in d) {
      for (final terminal in t) {
        jugadas.add('$decena$terminal');
      }
    }
    return jugadas.take(5).toList();
  }

  String _serieTerminal(List<String> terminales) {
    if (terminales.isEmpty) return '00, 11, 22...';
    final terminal = terminales.first;
    return List<String>.generate(10, (d) => '$d$terminal').join(', ');
  }

  static List<_Conteo> _top(Map<String, int> contador, int cantidad) {
    final entradas = contador.entries.toList();
    final orden = <String, int>{};
    for (var i = 0; i < entradas.length; i++) {
      orden[entradas[i].key] = i;
    }
    entradas.sort((a, b) {
      final porValor = b.value.compareTo(a.value);
      if (porValor != 0) return porValor;
      return (orden[a.key] ?? 0).compareTo(orden[b.key] ?? 0);
    });
    return entradas
        .take(cantidad)
        .map((e) => _Conteo(e.key, e.value))
        .toList();
  }

  static List<String> _unicos(List<String> valores) {
    final vistos = <String>{};
    final salida = <String>[];
    for (final valor in valores) {
      if (vistos.add(valor)) salida.add(valor);
    }
    return salida;
  }

  /// Se expone para que la UI pueda mostrar el motor de color activo.
  ColorEngine get motor => ColorEngine(reglas);
}

/// Índices por turno y por fecha del estado pedido. Se construyen una vez.
class _Contexto {
  _Contexto(List<Sorteo> datos, this.estado) {
    for (final sorteo in datos) {
      if (sorteo.state != estado) continue;
      delEstado.add(sorteo);
      (porTurno[sorteo.draw] ??= <Sorteo>[]).add(sorteo);

      final previo = ultimoPorFecha[sorteo.date];
      if (previo == null ||
          (kPrioridad[sorteo.clavePrioridad] ?? 99) >
              (kPrioridad[previo.clavePrioridad] ?? 99)) {
        ultimoPorFecha[sorteo.date] = sorteo;
      }
      conteoPorFecha[sorteo.date] = (conteoPorFecha[sorteo.date] ?? 0) + 1;
    }
    for (final lista in porTurno.values) {
      lista.sort((a, b) => a.orden.compareTo(b.orden));
    }
    for (final sorteo in porTurno['M'] ?? const <Sorteo>[]) {
      middayPorFecha[sorteo.date] = sorteo;
    }
  }

  final String estado;
  final List<Sorteo> delEstado = <Sorteo>[];
  final Map<String, List<Sorteo>> porTurno = <String, List<Sorteo>>{};
  final Map<String, int> conteoPorFecha = <String, int>{};
  final Map<String, Sorteo> ultimoPorFecha = <String, Sorteo>{};
  final Map<String, Sorteo> middayPorFecha = <String, Sorteo>{};

  List<Sorteo> lista(String turno) => porTurno[turno] ?? const <Sorteo>[];

  List<Sorteo> ultimos(String turno, int cantidad) {
    final lista = this.lista(turno);
    if (lista.length <= cantidad) return lista.reversed.toList();
    return lista.sublist(lista.length - cantidad).reversed.toList();
  }
}
