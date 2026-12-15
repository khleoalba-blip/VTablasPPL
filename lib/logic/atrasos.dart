import 'dart:math' as math;

/// Perfil de atraso de un dígito o fijo, calculado con sus propios saltos.
///
/// En lugar del atraso promedio (que no dice nada útil: la espera es
/// geométrica y sin memoria), se usan la mediana y los percentiles empíricos
/// de los saltos, más la espera restante estimada.
class PerfilAtraso {
  const PerfilAtraso({
    required this.atraso,
    required this.mediana,
    required this.p80,
    required this.p95,
    required this.maximo,
    required this.percentil,
    required this.restanteMediana,
    required this.muestras,
  });

  final int atraso;
  final int mediana;
  final int p80;
  final int p95;
  final int maximo;

  /// Porcentaje de saltos históricos menores o iguales al atraso actual.
  final double percentil;

  /// Mediana de lo que tardaron en salir los casos que superaron este atraso.
  final int? restanteMediana;

  final int muestras;

  bool get fulminante => muestras >= 5 && atraso >= p80;
  bool get vencido => muestras >= 5 && atraso >= p95;

  /// Estimación de en cuántos sorteos podría aparecer.
  int? get proximaSalida {
    if (muestras == 0) return null;
    if (atraso >= p95) return 1;
    final base = restanteMediana;
    if (base == null) return null;
    return math.max(1, base);
  }

  String get estado {
    if (muestras == 0) return 'NORMAL';
    if (vencido) return 'VENCIDO';
    if (fulminante) return 'FULMINANTE';
    if (atraso >= mediana) return 'MADURO';
    return 'NORMAL';
  }
}

/// Calcula el perfil a partir de los saltos entre apariciones y el atraso.
PerfilAtraso calcularPerfilAtraso(List<int> saltos, int atraso) {
  if (saltos.isEmpty) {
    return PerfilAtraso(
      atraso: atraso,
      mediana: atraso,
      p80: atraso,
      p95: atraso,
      maximo: atraso,
      percentil: atraso > 0 ? 100 : 0,
      restanteMediana: null,
      muestras: 0,
    );
  }

  final ordenados = <int>[...saltos]..sort();

  int percentilDe(double p) {
    if (ordenados.length == 1) return ordenados.first;
    final indice = ((ordenados.length - 1) * p).round();
    return ordenados[indice.clamp(0, ordenados.length - 1)];
  }

  final mediana = percentilDe(0.5);
  final p80 = percentilDe(0.8);
  final p95 = percentilDe(0.95);
  final maximo = ordenados.last;

  final menores = ordenados.where((s) => s <= atraso).length;
  final percentil = menores / ordenados.length * 100;

  final posteriores = <int>[
    for (final salto in ordenados)
      if (salto > atraso) salto - atraso,
  ];
  int? restante;
  if (posteriores.isNotEmpty) {
    posteriores.sort();
    restante = posteriores[(posteriores.length - 1) ~/ 2];
  }

  return PerfilAtraso(
    atraso: atraso,
    mediana: mediana,
    p80: p80,
    p95: p95,
    maximo: maximo,
    percentil: percentil,
    restanteMediana: restante,
    muestras: ordenados.length,
  );
}
