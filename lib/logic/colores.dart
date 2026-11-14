import '../models/sorteo.dart';

/// Colores de la charada: cada dígito tiene un color.
enum ColorLoteria {
  amarillo('Amarillo', 0xFFEAB308),
  morado('Morado', 0xFF8B5CF6),
  verde('Verde', 0xFF22C55E),
  rojo('Rojo', 0xFFEF4444),
  azul('Azul', 0xFF3B82F6);

  const ColorLoteria(this.nombre, this.color);
  final String nombre;
  final int color;

  static ColorLoteria deDigito(String digito) {
    switch (digito) {
      case '0':
      case '5':
        return ColorLoteria.amarillo;
      case '1':
      case '6':
        return ColorLoteria.morado;
      case '2':
      case '7':
        return ColorLoteria.verde;
      case '3':
      case '8':
        return ColorLoteria.rojo;
      default:
        return ColorLoteria.azul;
    }
  }
}

class PrediccionColor {
  const PrediccionColor({
    required this.siguientes,
    required this.frecuencia,
    this.anteriores = const <ColorLoteria>[],
  });

  final List<ColorLoteria> siguientes;
  final int frecuencia;
  final List<ColorLoteria> anteriores;
}

class PatronesColor {
  const PatronesColor({
    required this.porPosicion,
    required this.sugerencia,
    required this.rotaciones,
    required this.repeticionesCiclicas,
    required this.totalSorteos,
  });

  final List<Map<ColorLoteria, int>> porPosicion;

  /// Color más frecuente por posición en los últimos 10 sorteos.
  final List<ColorLoteria> sugerencia;

  /// Tríos de colores consecutivos más repetidos (color, cantidad).
  final List<({List<ColorLoteria> colores, int veces})> rotaciones;

  /// Pares de sorteos separados por 3 o 7 días con la misma secuencia de color.
  final int repeticionesCiclicas;

  final int totalSorteos;
}

class MotorColores {
  const MotorColores._();

  /// Convierte una lista de sorteos en la secuencia plana de colores.
  ///
  /// Con `fijos` toma los dos dígitos del fijo; si no, los tres del número.
  static List<ColorLoteria> secuenciaPlana(
    List<Sorteo> sorteos, {
    required bool fijos,
  }) {
    final salida = <ColorLoteria>[];
    for (final sorteo in sorteos) {
      final digitos = fijos
          ? (sorteo.fijos.isEmpty ? '' : sorteo.fijos.first)
          : sorteo.numbers.replaceAll('-', '');
      for (final digito in digitos.split('')) {
        salida.add(ColorLoteria.deDigito(digito));
      }
    }
    return salida;
  }

  /// Busca la secuencia de colores en el historial y devuelve los colores
  /// que vinieron después, ordenados por frecuencia.
  static List<PrediccionColor> predecir({
    required List<ColorLoteria> plano,
    required List<ColorLoteria> secuencia,
    required int salto,
    required bool inverso,
  }) {
    if (secuencia.isEmpty) return const <PrediccionColor>[];
    final tam = secuencia.length;
    final conteo = <String, PrediccionColor>{};

    for (var i = 0; i + tam + salto <= plano.length; i++) {
      var coincide = true;
      for (var j = 0; j < tam; j++) {
        if (plano[i + j] != secuencia[j]) {
          coincide = false;
          break;
        }
      }
      if (!coincide) continue;

      final siguientes = plano.sublist(i + tam, i + tam + salto);
      final anteriores = i >= salto
          ? plano.sublist(i - salto, i)
          : const <ColorLoteria>[];
      final clave = inverso
          ? '${anteriores.map((c) => c.name).join(',')}|'
              '${siguientes.map((c) => c.name).join(',')}'
          : siguientes.map((c) => c.name).join(',');

      final previo = conteo[clave];
      conteo[clave] = PrediccionColor(
        siguientes: siguientes,
        frecuencia: (previo?.frecuencia ?? 0) + 1,
        anteriores: anteriores,
      );
    }

    final lista = conteo.values.toList()
      ..sort((a, b) {
        final cmp = b.frecuencia.compareTo(a.frecuencia);
        if (cmp != 0) return cmp;
        return a.siguientes.length.compareTo(b.siguientes.length);
      });

    // En modo inverso solo interesan los casos con contexto previo.
    if (inverso) {
      return lista.where((p) => p.anteriores.isNotEmpty).toList();
    }
    return lista;
  }

  static PatronesColor patrones(
    List<Sorteo> sorteos, {
    required bool fijos,
  }) {
    final porPosicion = <Map<ColorLoteria, int>>[
      <ColorLoteria, int>{},
      <ColorLoteria, int>{},
      <ColorLoteria, int>{},
    ];

    for (final sorteo in sorteos) {
      final digitos = fijos
          ? (sorteo.fijos.isEmpty ? '' : sorteo.fijos.first)
          : sorteo.numbers.replaceAll('-', '');
      final colores = <ColorLoteria>[
        for (final digito in digitos.split('')) ColorLoteria.deDigito(digito),
      ];
      for (var i = 0; i < colores.length && i < 3; i++) {
        porPosicion[i][colores[i]] = (porPosicion[i][colores[i]] ?? 0) + 1;
      }
    }

    // Sugerencia: color dominante por posición en los últimos 10 sorteos.
    final ultimos = sorteos.length > 10
        ? sorteos.sublist(sorteos.length - 10)
        : sorteos;
    final sugerencia = <ColorLoteria>[];
    for (var posicion = 0; posicion < 3; posicion++) {
      final conteo = <ColorLoteria, int>{};
      for (final sorteo in ultimos) {
        final digitos = fijos
            ? (sorteo.fijos.isEmpty ? '' : sorteo.fijos.first)
            : sorteo.numbers.replaceAll('-', '');
        final colores = <ColorLoteria>[
          for (final digito in digitos.split('')) ColorLoteria.deDigito(digito),
        ];
        if (posicion < colores.length) {
          conteo[colores[posicion]] = (conteo[colores[posicion]] ?? 0) + 1;
        }
      }
      if (conteo.isEmpty) continue;
      final ordenado = conteo.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      sugerencia.add(ordenado.first.key);
    }

    // Rotaciones: tríos consecutivos en la secuencia plana.
    final plano = secuenciaPlana(sorteos, fijos: fijos);
    final rotaciones = <String, ({List<ColorLoteria> colores, int veces})>{};
    for (var i = 0; i + 3 <= plano.length; i++) {
      final trio = plano.sublist(i, i + 3);
      final clave = trio.map((c) => c.name).join(',');
      final previo = rotaciones[clave];
      rotaciones[clave] = (
        colores: trio,
        veces: (previo?.veces ?? 0) + 1,
      );
    }
    final topRotaciones = rotaciones.values.toList()
      ..sort((a, b) => b.veces.compareTo(a.veces));

    // Repeticiones cíclicas: misma secuencia de colores a 3 o 7 días.
    final porFirma = <String, Map<int, int>>{};
    final entradas = <({int dia, String firma})>[];
    final epoca = DateTime(2000);

    for (final sorteo in sorteos) {
      if (!sorteo.fechaValida) continue;
      final digitos = fijos
          ? (sorteo.fijos.isEmpty ? '' : sorteo.fijos.first)
          : sorteo.numbers.replaceAll('-', '');
      final firma = digitos
          .split('')
          .map((d) => ColorLoteria.deDigito(d).name)
          .join(',');
      final dia = sorteo.fecha!.difference(epoca).inDays;
      (porFirma[firma] ??= <int, int>{})[dia] =
          ((porFirma[firma]![dia]) ?? 0) + 1;
      entradas.add((dia: dia, firma: firma));
    }

    var ciclicas = 0;
    for (final entrada in entradas) {
      final dias = porFirma[entrada.firma];
      if (dias == null) continue;
      for (final delta in <int>[3, 7]) {
        ciclicas += dias[entrada.dia - delta] ?? 0;
      }
    }

    return PatronesColor(
      porPosicion: porPosicion,
      sugerencia: sugerencia,
      rotaciones: topRotaciones.take(5).toList(),
      repeticionesCiclicas: ciclicas,
      totalSorteos: sorteos.length,
    );
  }
}
