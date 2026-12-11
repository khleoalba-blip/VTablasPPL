// GENERADO AUTOMÁTICAMENTE — no editar a mano.
//
// Fuente: buscador de métodos sobre assets/data/sorteos_seed.json
// (63907 sorteos, 7 series, último año 2026).
// Cada ventana se mide por separado: la evaluación se recorta,
// el aprendizaje no.
//
// Para regenerarlo: flutter test tool/generar_laboratorio_test.dart
library;

/// Fecha de la búsqueda.
const String kFechaBusqueda = '2026-12-11';

/// Un método que pasó por el buscador.
class CandidatoMedido {
  const CandidatoMedido({
    required this.nombre,
    required this.codigo,
    required this.familia,
    required this.tasa1,
    required this.z1,
    required this.tasa10,
    required this.z10,
    required this.q,
    required this.zConfirmacion,
  });

  final String nombre;
  final String codigo;
  final String familia;

  /// Acierto del primer fijo, en porcentaje.
  final double tasa1;
  final double z1;

  /// Acierto jugando los diez primeros, en porcentaje.
  final double tasa10;
  final double z10;

  /// p-valor corregido por falsos descubrimientos.
  final double q;

  /// z en la mitad que la búsqueda no vio.
  final double zConfirmacion;

  bool get sobrevive => q < 0.10 && z10 > 0 && zConfirmacion > 0;
}

/// Lo que encontró el buscador en una ventana.
class ResultadoVentana {
  const ResultadoVentana({
    required this.etiqueta,
    required this.cortes,
    required this.cortesConfirmacion,
    required this.series,
    required this.hipotesis,
    required this.pruebas,
    required this.supervivientes,
    required this.maxZ,
    required this.maxZ10,
    required this.mediaZ,
    required this.desviacionZ,
    required this.pFamiliar,
    required this.exceso1,
    required this.exceso10,
    required this.veredicto,
    required this.top,
  });

  final String etiqueta;

  /// Cortes evaluados en la mitad de descubrimiento.
  final int cortes;
  final int cortesConfirmacion;
  final int series;
  final int hipotesis;
  final int pruebas;
  final int supervivientes;
  final double maxZ;

  /// Mejor z jugando los diez primeros.
  final double maxZ10;
  final double mediaZ;
  final double desviacionZ;
  final double pFamiliar;

  /// Exceso de acierto que esta ventana puede detectar, en puntos.
  final double exceso1;
  final double exceso10;

  final String veredicto;
  final List<CandidatoMedido> top;

  int get totalCortes => cortes + cortesConfirmacion;

  /// Tasa que habría que ver en los diez primeros para creerle.
  double get tasaNecesaria10 => 10 + exceso10;
}

/// Ventana: todo el histórico.
const ResultadoVentana kBusquedaTodo = ResultadoVentana(
  etiqueta: 'Todo el histórico',
  cortes: 37085,
  cortesConfirmacion: 24722,
  series: 7,
  hipotesis: 30,
  pruebas: 90,
  supervivientes: 0,
  maxZ: 1.73,
  maxZ10: 1.91,
  mediaZ: 0.20,
  desviacionZ: 0.86,
  pFamiliar: 1.000,
  exceso1: 0.16,
  exceso10: 0.47,
  veredicto: 'De 30 métodos probados sobre 37085 cortes de la ventana Todo el histórico, ninguno supera al azar después de corregir por la cantidad de intentos. El mejor z es 1.73, y con 90 pruebas se espera encontrar uno así por puro azar. Esta ventana puede ver diferencias de 0.47 puntos en los diez primeros; lo más fino que eso queda sin distinguir.',
  top: <CandidatoMedido>[
    CandidatoMedido(
      nombre: 'Transición de decena',
      codigo: 'MDEC',
      familia: 'Transición',
      tasa1: 1.04,
      z1: 0.84,
      tasa10: 10.30,
      z10: 1.91,
      q: 0.861,
      zConfirmacion: -0.28,
    ),
    CandidatoMedido(
      nombre: 'Ciclo +7',
      codigo: 'CICLO7',
      familia: 'Ciclo de suma',
      tasa1: 1.09,
      z1: 1.73,
      tasa10: 10.27,
      z10: 1.70,
      q: 0.861,
      zConfirmacion: 0.12,
    ),
    CandidatoMedido(
      nombre: 'Ciclo +29',
      codigo: 'CICLO29',
      familia: 'Ciclo de suma',
      tasa1: 1.05,
      z1: 1.05,
      tasa10: 10.25,
      z10: 1.62,
      q: 0.861,
      zConfirmacion: -0.28,
    ),
    CandidatoMedido(
      nombre: 'Transición combinada',
      codigo: 'MCOMB',
      familia: 'Transición',
      tasa1: 1.00,
      z1: 0.01,
      tasa10: 10.24,
      z10: 1.53,
      q: 0.861,
      zConfirmacion: 0.36,
    ),
    CandidatoMedido(
      nombre: 'Inverso',
      codigo: 'INV',
      familia: 'Forma del número',
      tasa1: 1.08,
      z1: 1.52,
      tasa10: 10.21,
      z10: 1.36,
      q: 0.861,
      zConfirmacion: -0.20,
    ),
    CandidatoMedido(
      nombre: 'Misma docena de decena',
      codigo: 'DOCENA',
      familia: 'Forma del número',
      tasa1: 0.99,
      z1: -0.20,
      tasa10: 9.80,
      z10: -1.29,
      q: 0.861,
      zConfirmacion: -1.26,
    ),
  ],
);

/// Ventana: últimos 5 años.
const ResultadoVentana kBusquedaCincoAnios = ResultadoVentana(
  etiqueta: 'Últimos 5 años',
  cortes: 6238,
  cortesConfirmacion: 4158,
  series: 7,
  hipotesis: 30,
  pruebas: 90,
  supervivientes: 0,
  maxZ: 2.08,
  maxZ10: 1.89,
  mediaZ: -0.18,
  desviacionZ: 0.61,
  pFamiliar: 1.000,
  exceso1: 0.38,
  exceso10: 1.14,
  veredicto: 'De 30 métodos probados sobre 6238 cortes de la ventana Últimos 5 años, ninguno supera al azar después de corregir por la cantidad de intentos. El mejor z es 2.08, y con 90 pruebas se espera encontrar uno así por puro azar. Esta ventana puede ver diferencias de 1.14 puntos en los diez primeros; lo más fino que eso queda sin distinguir.',
  top: <CandidatoMedido>[
    CandidatoMedido(
      nombre: 'Misma docena de decena',
      codigo: 'DOCENA',
      familia: 'Forma del número',
      tasa1: 0.91,
      z1: -0.68,
      tasa10: 9.28,
      z10: -1.89,
      q: 1.000,
      zConfirmacion: 1.04,
    ),
    CandidatoMedido(
      nombre: 'Transición de decena (orden 2)',
      codigo: 'MDEC2',
      familia: 'Transición',
      tasa1: 1.01,
      z1: 0.08,
      tasa10: 9.35,
      z10: -1.72,
      q: 1.000,
      zConfirmacion: 1.41,
    ),
    CandidatoMedido(
      nombre: 'Ciclo +60',
      codigo: 'CICLO60',
      familia: 'Ciclo de suma',
      tasa1: 1.11,
      z1: 0.84,
      tasa10: 10.63,
      z10: 1.65,
      q: 1.000,
      zConfirmacion: 0.37,
    ),
    CandidatoMedido(
      nombre: 'Ciclo +13',
      codigo: 'CICLO13',
      familia: 'Ciclo de suma',
      tasa1: 0.96,
      z1: -0.30,
      tasa10: 9.41,
      z10: -1.55,
      q: 1.000,
      zConfirmacion: 1.56,
    ),
    CandidatoMedido(
      nombre: 'Frecuencia 100',
      codigo: 'FREC100',
      familia: 'Frecuencia',
      tasa1: 0.99,
      z1: -0.05,
      tasa10: 9.49,
      z10: -1.34,
      q: 1.000,
      zConfirmacion: -1.02,
    ),
    CandidatoMedido(
      nombre: 'Transición de decena',
      codigo: 'MDEC',
      familia: 'Transición',
      tasa1: 1.04,
      z1: 0.33,
      tasa10: 9.54,
      z10: -1.22,
      q: 1.000,
      zConfirmacion: 0.32,
    ),
  ],
);

/// Ventana: últimos 3 años.
const ResultadoVentana kBusquedaTresAnios = ResultadoVentana(
  etiqueta: 'Últimos 3 años',
  cortes: 3172,
  cortesConfirmacion: 2114,
  series: 7,
  hipotesis: 30,
  pruebas: 90,
  supervivientes: 0,
  maxZ: 2.91,
  maxZ10: 1.73,
  mediaZ: 0.15,
  desviacionZ: 1.00,
  pFamiliar: 0.438,
  exceso1: 0.53,
  exceso10: 1.60,
  veredicto: 'De 30 métodos probados sobre 3172 cortes de la ventana Últimos 3 años, ninguno supera al azar después de corregir por la cantidad de intentos. El mejor z es 2.91, y con 90 pruebas se espera encontrar uno así por puro azar. Esta ventana puede ver diferencias de 1.60 puntos en los diez primeros; lo más fino que eso queda sin distinguir.',
  top: <CandidatoMedido>[
    CandidatoMedido(
      nombre: 'Frecuencia 30',
      codigo: 'FREC30',
      familia: 'Frecuencia',
      tasa1: 0.88,
      z1: -0.66,
      tasa10: 9.08,
      z10: -1.73,
      q: 0.805,
      zConfirmacion: 1.20,
    ),
    CandidatoMedido(
      nombre: 'Frecuencia 50',
      codigo: 'FREC50',
      familia: 'Frecuencia',
      tasa1: 1.07,
      z1: 0.41,
      tasa10: 9.08,
      z10: -1.73,
      q: 0.805,
      zConfirmacion: 1.78,
    ),
    CandidatoMedido(
      nombre: 'Misma docena de decena',
      codigo: 'DOCENA',
      familia: 'Forma del número',
      tasa1: 0.66,
      z1: -1.91,
      tasa10: 9.24,
      z10: -1.43,
      q: 0.805,
      zConfirmacion: 1.42,
    ),
    CandidatoMedido(
      nombre: 'Ciclo +37',
      codigo: 'CICLO37',
      familia: 'Ciclo de suma',
      tasa1: 1.20,
      z1: 1.12,
      tasa10: 9.30,
      z10: -1.31,
      q: 0.947,
      zConfirmacion: 0.62,
    ),
    CandidatoMedido(
      nombre: 'Ciclo +1',
      codigo: 'CICLO1',
      familia: 'Ciclo de suma',
      tasa1: 0.85,
      z1: -0.84,
      tasa10: 9.30,
      z10: -1.31,
      q: 0.947,
      zConfirmacion: 1.71,
    ),
    CandidatoMedido(
      nombre: 'Transición de decena (orden 2)',
      codigo: 'MDEC2',
      familia: 'Transición',
      tasa1: 1.32,
      z1: 1.83,
      tasa10: 10.59,
      z10: 1.11,
      q: 0.805,
      zConfirmacion: 0.26,
    ),
  ],
);

/// Ventana: año actual y anterior.
const ResultadoVentana kBusquedaActual = ResultadoVentana(
  etiqueta: '2026 y 2025',
  cortes: 1632,
  cortesConfirmacion: 1092,
  series: 7,
  hipotesis: 30,
  pruebas: 90,
  supervivientes: 0,
  maxZ: 2.57,
  maxZ10: 2.95,
  mediaZ: 0.19,
  desviacionZ: 1.11,
  pFamiliar: 0.323,
  exceso1: 0.74,
  exceso10: 2.23,
  veredicto: 'De 30 métodos probados sobre 1632 cortes de la ventana 2026 y 2025, ninguno supera al azar después de corregir por la cantidad de intentos. El mejor z es 2.57, y con 90 pruebas se espera encontrar uno así por puro azar. Esta ventana puede ver diferencias de 2.23 puntos en los diez primeros; lo más fino que eso queda sin distinguir.',
  top: <CandidatoMedido>[
    CandidatoMedido(
      nombre: 'Ciclo +49',
      codigo: 'CICLO49',
      familia: 'Ciclo de suma',
      tasa1: 1.16,
      z1: 0.67,
      tasa10: 12.19,
      z10: 2.95,
      q: 0.264,
      zConfirmacion: 0.38,
    ),
    CandidatoMedido(
      nombre: 'Transición de decena (orden 2)',
      codigo: 'MDEC2',
      familia: 'Transición',
      tasa1: 1.16,
      z1: 0.67,
      tasa10: 11.89,
      z10: 2.54,
      q: 0.295,
      zConfirmacion: -1.33,
    ),
    CandidatoMedido(
      nombre: 'Ciclo +29',
      codigo: 'CICLO29',
      familia: 'Ciclo de suma',
      tasa1: 1.16,
      z1: 0.67,
      tasa10: 11.83,
      z10: 2.46,
      q: 0.295,
      zConfirmacion: -0.83,
    ),
    CandidatoMedido(
      nombre: 'Ciclo +13',
      codigo: 'CICLO13',
      familia: 'Ciclo de suma',
      tasa1: 1.10,
      z1: 0.42,
      tasa10: 11.40,
      z10: 1.88,
      q: 0.538,
      zConfirmacion: 0.18,
    ),
    CandidatoMedido(
      nombre: 'Misma paridad',
      codigo: 'PAR',
      familia: 'Forma del número',
      tasa1: 0.49,
      z1: -2.07,
      tasa10: 8.64,
      z10: -1.83,
      q: 0.359,
      zConfirmacion: 0.38,
    ),
    CandidatoMedido(
      nombre: 'Misma docena de decena',
      codigo: 'DOCENA',
      familia: 'Forma del número',
      tasa1: 0.86,
      z1: -0.58,
      tasa10: 11.27,
      z10: 1.72,
      q: 0.650,
      zConfirmacion: 0.48,
    ),
  ],
);

/// Las cuatro ventanas, de la más larga a la más corta.
const List<ResultadoVentana> kVentanasMedidas = <ResultadoVentana>[
  kBusquedaTodo,
  kBusquedaCincoAnios,
  kBusquedaTresAnios,
  kBusquedaActual,
];
