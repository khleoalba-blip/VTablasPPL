import 'dart:math' as math;

import '../models/sorteo.dart';
import 'atrasos.dart';

/// Constantes del sistema FFG, tal como vienen en la app de referencia.
class ConfigFfg {
  const ConfigFfg._();

  static const double medianaDigito = 6.58;
  static const double medianaFijo = 69.0;
  static const double probDigito = 0.10;
  static const double probFijo = 0.01;
  static const double probDoble = 0.10;
}

/// Estados de la escala FFG según el DC acumulado.
enum EstadoFfg {
  extremo('EXTREMO', 0xFF7F1D1D),
  critico('CRÍTICO', 0xFFDC2626),
  alto('ALTO', 0xFFEA580C),
  normal('NORMAL', 0xFFCA8A04),
  frio('FRÍO', 0xFF2563EB);

  const EstadoFfg(this.etiqueta, this.color);
  final String etiqueta;
  final int color;

  static EstadoFfg desdeDc(double dc) {
    if (dc >= 75) return EstadoFfg.extremo;
    if (dc >= 50) return EstadoFfg.critico;
    if (dc >= 25) return EstadoFfg.alto;
    if (dc >= 10) return EstadoFfg.normal;
    return EstadoFfg.frio;
  }
}

/// Escala propia del análisis de dígitos (se mide sobre porcentaje real).
enum EstadoDigito {
  supercaliente('SUPERCALIENTE', 0xFF991B1B),
  caliente('CALIENTE', 0xFFDC2626),
  normal('NORMAL', 0xFF16A34A),
  frio('FRÍO', 0xFF2563EB),
  muyFrio('MUY FRÍO', 0xFF1E3A8A);

  const EstadoDigito(this.etiqueta, this.color);
  final String etiqueta;
  final int color;

  static EstadoDigito desdePorcentaje(double pct) {
    if (pct > 22) return EstadoDigito.supercaliente;
    if (pct > 19) return EstadoDigito.caliente;
    if (pct > 15) return EstadoDigito.normal;
    if (pct > 12) return EstadoDigito.frio;
    return EstadoDigito.muyFrio;
  }
}

class AnalisisPosicion {
  const AnalisisPosicion({
    required this.digito,
    required this.veces,
    required this.porcentajeReal,
    required this.desvio,
    required this.atraso,
    required this.skipMaximo,
    required this.skipPromedio,
    required this.dc,
    required this.estado,
    required this.perfil,
  });

  final int digito;
  final int veces;
  final double porcentajeReal;
  final double desvio;
  final int atraso;
  final int skipMaximo;
  final double skipPromedio;
  final double dc;
  final EstadoFfg estado;
  final PerfilAtraso perfil;
}

class AnalisisFijo {
  const AnalisisFijo({
    required this.fijo,
    required this.veces,
    required this.porcentajeReal,
    required this.indiceCalor,
    required this.atraso,
    required this.skipMaximo,
    required this.skipPromedio,
    required this.dc,
    required this.estado,
    required this.puntaje,
    required this.esDoble,
    required this.perfil,
  });

  final int fijo;
  final int veces;
  final double porcentajeReal;
  final double indiceCalor;
  final int atraso;
  final int skipMaximo;
  final double skipPromedio;
  final double dc;
  final EstadoFfg estado;
  final double puntaje;
  final bool esDoble;
  final PerfilAtraso perfil;

  String get etiqueta => fijo.toString().padLeft(2, '0');
}

class AnalisisDoble {
  const AnalisisDoble({
    required this.fijo,
    required this.veces,
    required this.porcentajeReal,
    required this.desvio,
    required this.atraso,
    required this.skipMaximo,
    required this.skipPromedio,
    required this.dc,
    required this.estado,
    required this.perfil,
  });

  final int fijo;
  final int veces;
  final double porcentajeReal;
  final double desvio;
  final int atraso;
  final int skipMaximo;
  final double skipPromedio;
  final double dc;
  final EstadoFfg estado;
  final PerfilAtraso perfil;

  String get etiqueta => fijo.toString().padLeft(2, '0');
}

class AnalisisDoblesGeneral {
  const AnalisisDoblesGeneral({
    required this.totalDobles,
    required this.porcentajeReal,
    required this.desvio,
    required this.atraso,
    required this.skipMaximo,
    required this.skipPromedio,
    required this.dc,
    required this.estado,
    required this.ultimoDoble,
  });

  final int totalDobles;
  final double porcentajeReal;
  final double desvio;
  final int atraso;
  final int skipMaximo;
  final double skipPromedio;
  final double dc;
  final EstadoFfg estado;
  final int ultimoDoble;
}

class AnalisisDigito {
  const AnalisisDigito({
    required this.digito,
    required this.veces,
    required this.porcentajeReal,
    required this.desvio,
    required this.atraso,
    required this.skipMaximo,
    required this.skipPromedio,
    required this.dc,
    required this.indiceCalor,
    required this.estado,
    required this.perfil,
  });

  final int digito;
  final int veces;
  final double porcentajeReal;
  final double desvio;
  final int atraso;
  final int skipMaximo;
  final double skipPromedio;
  final double dc;
  final double indiceCalor;
  final EstadoDigito estado;
  final PerfilAtraso perfil;

  int get mediana => perfil.mediana;
}

class _Registro {
  const _Registro(this.centena, this.decena, this.terminal);
  final int centena;
  final int decena;
  final int terminal;
  int get fijo => decena * 10 + terminal;
}

/// Motor de estadísticas FFG sobre los sorteos de un estado y turno.
///
/// Port de la app de referencia: DC acumulado, saltos (atraso, máximo y
/// promedio), puntaje de fijos, dobles, análisis por posición y por dígito.
class AnalisisEstadistico {
  AnalisisEstadistico._({
    required this.total,
    required this.primeraFecha,
    required this.ultimaFecha,
    required this.fijos,
    required this.dobles,
    required this.doblesGeneral,
    required this.centenas,
    required this.decenas,
    required this.terminales,
    required this.digitos,
    required this.topPuntaje,
    required this.topFrecuentes,
    required this.fijosCriticos,
  });

  final int total;
  final String? primeraFecha;
  final String? ultimaFecha;
  final List<AnalisisFijo> fijos;
  final List<AnalisisDoble> dobles;
  final AnalisisDoblesGeneral doblesGeneral;
  final List<AnalisisPosicion> centenas;
  final List<AnalisisPosicion> decenas;
  final List<AnalisisPosicion> terminales;
  final List<AnalisisDigito> digitos;
  final List<AnalisisFijo> topPuntaje;
  final List<AnalisisFijo> topFrecuentes;
  final List<AnalisisFijo> fijosCriticos;

  bool get vacio => total == 0;

  factory AnalisisEstadistico.calcular(List<Sorteo> sorteos) {
    final registros = <_Registro>[];
    for (final sorteo in sorteos) {
      final partes = sorteo.numbers.split('-');
      if (partes.length < 3) continue;
      final centena = int.tryParse(partes[0]);
      final decena = int.tryParse(partes[1]);
      final terminal = int.tryParse(partes[2]);
      if (centena == null || decena == null || terminal == null) continue;
      registros.add(_Registro(centena, decena, terminal));
    }

    final total = registros.length;
    if (total == 0) {
      return AnalisisEstadistico._(
        total: 0,
        primeraFecha: null,
        ultimaFecha: null,
        fijos: const <AnalisisFijo>[],
        dobles: const <AnalisisDoble>[],
        doblesGeneral: const AnalisisDoblesGeneral(
          totalDobles: 0,
          porcentajeReal: 0,
          desvio: 0,
          atraso: 0,
          skipMaximo: 0,
          skipPromedio: 0,
          dc: 0,
          estado: EstadoFfg.frio,
          ultimoDoble: -1,
        ),
        centenas: const <AnalisisPosicion>[],
        decenas: const <AnalisisPosicion>[],
        terminales: const <AnalisisPosicion>[],
        digitos: const <AnalisisDigito>[],
        topPuntaje: const <AnalisisFijo>[],
        topFrecuentes: const <AnalisisFijo>[],
        fijosCriticos: const <AnalisisFijo>[],
      );
    }

    // --- posiciones ---
    List<AnalisisPosicion> analizarPosicion(List<int> secuencia) {
      final salida = <AnalisisPosicion>[];
      for (var digito = 0; digito <= 9; digito++) {
        final veces = secuencia.where((x) => x == digito).length;
        final pct = total > 0 ? veces / total * 100 : 0.0;
        final skip = _calcularSkips(secuencia, digito);
        final dc = _calcularDc(ConfigFfg.probDigito, skip.atraso);
        salida.add(
          AnalisisPosicion(
            digito: digito,
            veces: veces,
            porcentajeReal: _redondear(pct),
            desvio: _redondear(pct - 10),
            atraso: skip.atraso,
            skipMaximo: skip.maximo,
            skipPromedio: skip.promedio,
            dc: dc,
            estado: EstadoFfg.desdeDc(dc),
            perfil: calcularPerfilAtraso(skip.saltos, skip.atraso),
          ),
        );
      }
      return salida;
    }

    final centenas = analizarPosicion(<int>[for (final r in registros) r.centena]);
    final decenas = analizarPosicion(<int>[for (final r in registros) r.decena]);
    final terminales = analizarPosicion(<int>[for (final r in registros) r.terminal]);

    // --- fijos ---
    final secuenciaFijos = <int>[for (final r in registros) r.fijo];
    final conteoFijos = <int, int>{};
    for (final fijo in secuenciaFijos) {
      conteoFijos[fijo] = (conteoFijos[fijo] ?? 0) + 1;
    }

    final fijos = <AnalisisFijo>[];
    for (var fijo = 0; fijo < 100; fijo++) {
      final veces = conteoFijos[fijo] ?? 0;
      final pct = total > 0 ? veces / total * 100 : 0.0;
      final skip = _calcularSkips(secuenciaFijos, fijo);
      final dc = _calcularDc(ConfigFfg.probFijo, skip.atraso);
      final esperado = total / 100;

      fijos.add(
        AnalisisFijo(
          fijo: fijo,
          veces: veces,
          porcentajeReal: _redondear(pct),
          indiceCalor: esperado > 0 ? _redondear(veces / esperado) : 0,
          atraso: skip.atraso,
          skipMaximo: skip.maximo,
          skipPromedio: skip.promedio,
          dc: dc,
          estado: EstadoFfg.desdeDc(dc),
          puntaje: _puntajeFijo(
            veces: veces,
            atraso: skip.atraso,
            dc: dc,
            total: total,
          ),
          esDoble: fijo ~/ 10 == fijo % 10,
          perfil: calcularPerfilAtraso(skip.saltos, skip.atraso),
        ),
      );
    }

    // --- dobles individuales ---
    final dobles = <AnalisisDoble>[];
    for (var d = 0; d <= 9; d++) {
      final fijo = d * 11;
      final veces = conteoFijos[fijo] ?? 0;
      final pct = total > 0 ? veces / total * 100 : 0.0;
      final skip = _calcularSkips(secuenciaFijos, fijo);
      final dc = _calcularDc(ConfigFfg.probDoble, skip.atraso);
      dobles.add(
        AnalisisDoble(
          fijo: fijo,
          veces: veces,
          porcentajeReal: _redondear(pct),
          desvio: _redondear(pct - 10),
          atraso: skip.atraso,
          skipMaximo: skip.maximo,
          skipPromedio: skip.promedio,
          dc: dc,
          estado: EstadoFfg.desdeDc(dc),
          perfil: calcularPerfilAtraso(skip.saltos, skip.atraso),
        ),
      );
    }

    // --- dobles en conjunto ---
    final binariaDobles = <int>[
      for (final r in registros) (r.decena == r.terminal) ? 1 : 0,
    ];
    var ultimoDoble = -1;
    for (final r in registros) {
      if (r.decena == r.terminal) ultimoDoble = r.fijo;
    }
    final skipsDobles = _calcularSkips(binariaDobles, 1);
    final totalDobles = binariaDobles.where((x) => x == 1).length;
    final pctDobles = totalDobles / total * 100;
    final dcDobles = _calcularDc(ConfigFfg.probDoble, skipsDobles.atraso);
    final doblesGeneral = AnalisisDoblesGeneral(
      totalDobles: totalDobles,
      porcentajeReal: _redondear(pctDobles),
      desvio: _redondear(pctDobles - 10),
      atraso: skipsDobles.atraso,
      skipMaximo: skipsDobles.maximo,
      skipPromedio: skipsDobles.promedio,
      dc: dcDobles,
      estado: EstadoFfg.desdeDc(dcDobles),
      ultimoDoble: ultimoDoble,
    );

    // --- dígitos (decena o terminal) ---
    final digitos = <AnalisisDigito>[];
    for (var digito = 0; digito <= 9; digito++) {
      final binaria = <int>[
        for (final r in registros)
          (r.decena == digito || r.terminal == digito) ? 1 : 0,
      ];
      final veces = binaria.where((x) => x == 1).length;
      final pct = total > 0 ? veces / total * 100 : 0.0;
      final skip = _calcularSkips(binaria, 1);
      final dc = _calcularDc(0.19, skip.atraso);
      digitos.add(
        AnalisisDigito(
          digito: digito,
          veces: veces,
          porcentajeReal: _redondear(pct),
          desvio: _redondear(pct - 19),
          atraso: skip.atraso,
          skipMaximo: skip.maximo,
          skipPromedio: skip.promedio,
          dc: dc,
          indiceCalor: pct / 19,
          estado: EstadoDigito.desdePorcentaje(pct),
          perfil: calcularPerfilAtraso(skip.saltos, skip.atraso),
        ),
      );
    }

    // --- rankings ---
    final porPuntaje = <AnalisisFijo>[...fijos]
      ..sort((a, b) {
        final cmp = b.puntaje.compareTo(a.puntaje);
        return cmp != 0 ? cmp : a.fijo.compareTo(b.fijo);
      });
    final porFrecuencia = <AnalisisFijo>[...fijos]
      ..sort((a, b) {
        final cmp = b.veces.compareTo(a.veces);
        if (cmp != 0) return cmp;
        return a.fijo.compareTo(b.fijo);
      });
    final criticos = fijos.where((f) => f.dc >= 50).toList()
      ..sort((a, b) => b.dc.compareTo(a.dc));

    return AnalisisEstadistico._(
      total: total,
      primeraFecha: sorteos.isEmpty ? null : sorteos.first.date,
      ultimaFecha: sorteos.isEmpty ? null : sorteos.last.date,
      fijos: fijos,
      dobles: dobles,
      doblesGeneral: doblesGeneral,
      centenas: centenas,
      decenas: decenas,
      terminales: terminales,
      digitos: digitos,
      topPuntaje: porPuntaje.take(10).toList(),
      topFrecuentes: porFrecuencia.take(20).toList(),
      fijosCriticos: criticos,
    );
  }

  // --- fórmulas FFG --------------------------------------------------------

  /// Probabilidad acumulada de que el evento haya salido al menos una vez
  /// en [n] sorteos, en porcentaje.
  static double _calcularDc(double p, int n) {
    if (p <= 0 || p >= 1) return n > 0 ? 100 : 0;
    if (n < 0) return 0;
    final valor = (1 - math.pow(1 - p, n)) * 100;
    return _redondear(valor.toDouble());
  }

  static double _puntajeFijo({
    required int veces,
    required int atraso,
    required double dc,
    required int total,
  }) {
    final esperado = total / 100;
    final freqScore =
        esperado > 0 ? math.min(veces / esperado * 20, 25).toDouble() : 0.0;

    final ratio = atraso / ConfigFfg.medianaFijo;
    final atrasoScore =
        ratio > 1 ? math.min(30 * ratio, 30).toDouble() : 30 * ratio * 0.5;

    final dcScore = math.min(dc / 50 * 25, 25).toDouble();
    final totalPuntaje = freqScore + atrasoScore + dcScore + 20;
    return _redondear(math.min(totalPuntaje, 100).toDouble(), 1);
  }

  static _Skips _calcularSkips(List<int> secuencia, int valor) {
    var ultima = -1;
    final saltos = <int>[];

    for (var i = 0; i < secuencia.length; i++) {
      if (secuencia[i] == valor) {
        if (ultima >= 0) saltos.add(i - ultima);
        ultima = i;
      }
    }

    final atraso =
        ultima == -1 ? secuencia.length : secuencia.length - 1 - ultima;

    int maximo;
    double promedio;
    if (saltos.isEmpty) {
      maximo = atraso;
      promedio = atraso > 0 ? atraso.toDouble() : 0;
    } else {
      maximo = saltos.reduce(math.max);
      promedio = saltos.reduce((a, b) => a + b) / saltos.length;
      promedio = _redondear(promedio);
    }

    return _Skips(
      atraso: atraso,
      maximo: maximo,
      promedio: promedio,
      saltos: saltos,
    );
  }

  static double _redondear(double valor, [int decimales = 2]) {
    final factor = math.pow(10, decimales);
    return (valor * factor).round() / factor;
  }
}

class _Skips {
  const _Skips({
    required this.atraso,
    required this.maximo,
    required this.promedio,
    required this.saltos,
  });

  final int atraso;
  final int maximo;
  final double promedio;
  final List<int> saltos;
}
