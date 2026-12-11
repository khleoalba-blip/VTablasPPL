// GENERADO AUTOMÁTICAMENTE — no editar a mano.
//
// Fuente: buscador de métodos sobre assets/data/sorteos_seed.json
// (66132 sorteos, 7 series, último año 2026).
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
  cortes: 38420,
  cortesConfirmacion: 25612,
  series: 7,
  hipotesis: 40,
  pruebas: 120,
  supervivientes: 0,
  maxZ: 1.63,
  maxZ10: 1.85,
  mediaZ: 0.10,
  desviacionZ: 0.85,
  pFamiliar: 1.000,
  exceso1: 0.15,
  exceso10: 0.46,
  veredicto: 'De 40 métodos probados sobre 38420 cortes de la ventana Todo el histórico, ninguno supera al azar después de corregir por la cantidad de intentos. El mejor z es 1.63, y con 120 pruebas se espera encontrar uno así por puro azar. Esta ventana puede ver diferencias de 0.46 puntos en los diez primeros; lo más fino que eso queda sin distinguir.',
  top: <CandidatoMedido>[
    CandidatoMedido(
      nombre: 'Transición de decena',
      codigo: 'MDEC',
      familia: 'Transición',
      tasa1: 1.03,
      z1: 0.61,
      tasa10: 10.28,
      z10: 1.85,
      q: 0.900,
      zConfirmacion: -0.30,
    ),
    CandidatoMedido(
      nombre: 'Ciclo +7',
      codigo: 'CICLO7',
      familia: 'Ciclo de suma',
      tasa1: 1.08,
      z1: 1.63,
      tasa10: 10.26,
      z10: 1.72,
      q: 0.900,
      zConfirmacion: 0.27,
    ),
    CandidatoMedido(
      nombre: 'Arrastre de un dígito',
      codigo: 'ARRASTRE',
      familia: 'Forma del número',
      tasa1: 1.04,
      z1: 0.71,
      tasa10: 10.25,
      z10: 1.63,
      q: 0.900,
      zConfirmacion: -0.69,
    ),
    CandidatoMedido(
      nombre: 'Ciclo +29',
      codigo: 'CICLO29',
      familia: 'Ciclo de suma',
      tasa1: 1.05,
      z1: 1.07,
      tasa10: 10.23,
      z10: 1.48,
      q: 0.900,
      zConfirmacion: 0.29,
    ),
    CandidatoMedido(
      nombre: 'Transición combinada',
      codigo: 'MCOMB',
      familia: 'Transición',
      tasa1: 1.02,
      z1: 0.30,
      tasa10: 10.21,
      z10: 1.38,
      q: 0.900,
      zConfirmacion: 0.45,
    ),
    CandidatoMedido(
      nombre: 'Transición de terminal (orden 2)',
      codigo: 'TRANS2TER',
      familia: 'Transición',
      tasa1: 0.99,
      z1: -0.16,
      tasa10: 10.18,
      z10: 1.21,
      q: 0.900,
      zConfirmacion: -0.13,
    ),
  ],
);

/// Ventana: últimos 5 años.
const ResultadoVentana kBusquedaCincoAnios = ResultadoVentana(
  etiqueta: 'Últimos 5 años',
  cortes: 7574,
  cortesConfirmacion: 5047,
  series: 7,
  hipotesis: 40,
  pruebas: 120,
  supervivientes: 0,
  maxZ: 1.76,
  maxZ10: 1.70,
  mediaZ: -0.14,
  desviacionZ: 0.74,
  pFamiliar: 1.000,
  exceso1: 0.34,
  exceso10: 1.03,
  veredicto: 'De 40 métodos probados sobre 7574 cortes de la ventana Últimos 5 años, ninguno supera al azar después de corregir por la cantidad de intentos. El mejor z es 1.76, y con 120 pruebas se espera encontrar uno así por puro azar. Esta ventana puede ver diferencias de 1.03 puntos en los diez primeros; lo más fino que eso queda sin distinguir.',
  top: <CandidatoMedido>[
    CandidatoMedido(
      nombre: 'Misma docena de decena',
      codigo: 'DOCENA',
      familia: 'Forma del número',
      tasa1: 0.91,
      z1: -0.78,
      tasa10: 9.41,
      z10: -1.70,
      q: 0.996,
      zConfirmacion: 1.00,
    ),
    CandidatoMedido(
      nombre: 'Transición de decena',
      codigo: 'MDEC',
      familia: 'Transición',
      tasa1: 1.12,
      z1: 1.07,
      tasa10: 9.48,
      z10: -1.51,
      q: 0.996,
      zConfirmacion: 0.67,
    ),
    CandidatoMedido(
      nombre: 'Frecuencia 30',
      codigo: 'FREC30',
      familia: 'Frecuencia',
      tasa1: 0.82,
      z1: -1.59,
      tasa10: 9.53,
      z10: -1.36,
      q: 0.996,
      zConfirmacion: -0.60,
    ),
    CandidatoMedido(
      nombre: 'Frecuencia 50',
      codigo: 'FREC50',
      familia: 'Frecuencia',
      tasa1: 0.95,
      z1: -0.43,
      tasa10: 9.53,
      z10: -1.36,
      q: 0.996,
      zConfirmacion: 0.30,
    ),
    CandidatoMedido(
      nombre: 'Ciclo +60',
      codigo: 'CICLO60',
      familia: 'Ciclo de suma',
      tasa1: 1.12,
      z1: 1.07,
      tasa10: 10.44,
      z10: 1.29,
      q: 0.996,
      zConfirmacion: 0.34,
    ),
    CandidatoMedido(
      nombre: 'Frecuencia 100',
      codigo: 'FREC100',
      familia: 'Frecuencia',
      tasa1: 1.06,
      z1: 0.49,
      tasa10: 9.56,
      z10: -1.28,
      q: 0.996,
      zConfirmacion: -0.74,
    ),
  ],
);

/// Ventana: últimos 3 años.
const ResultadoVentana kBusquedaTresAnios = ResultadoVentana(
  etiqueta: 'Últimos 3 años',
  cortes: 4508,
  cortesConfirmacion: 3003,
  series: 7,
  hipotesis: 40,
  pruebas: 120,
  supervivientes: 0,
  maxZ: 2.68,
  maxZ10: 2.00,
  mediaZ: 0.26,
  desviacionZ: 1.12,
  pFamiliar: 1.000,
  exceso1: 0.44,
  exceso10: 1.34,
  veredicto: 'De 40 métodos probados sobre 4508 cortes de la ventana Últimos 3 años, ninguno supera al azar después de corregir por la cantidad de intentos. El mejor z es 2.68, y con 120 pruebas se espera encontrar uno así por puro azar. Esta ventana puede ver diferencias de 1.34 puntos en los diez primeros; lo más fino que eso queda sin distinguir.',
  top: <CandidatoMedido>[
    CandidatoMedido(
      nombre: 'Transición de decena (orden 2)',
      codigo: 'MDEC2',
      familia: 'Transición',
      tasa1: 1.33,
      z1: 2.23,
      tasa10: 10.89,
      z10: 2.00,
      q: 0.731,
      zConfirmacion: -2.69,
    ),
    CandidatoMedido(
      nombre: 'Salto +9',
      codigo: 'SALTO9',
      familia: 'Ciclo de suma',
      tasa1: 1.04,
      z1: 0.29,
      tasa10: 10.63,
      z10: 1.40,
      q: 0.916,
      zConfirmacion: 0.29,
    ),
    CandidatoMedido(
      nombre: 'Frecuencia 50',
      codigo: 'FREC50',
      familia: 'Frecuencia',
      tasa1: 1.00,
      z1: -0.01,
      tasa10: 9.43,
      z10: -1.28,
      q: 0.916,
      zConfirmacion: 1.14,
    ),
    CandidatoMedido(
      nombre: 'Mes',
      codigo: 'MES',
      familia: 'Calendario',
      tasa1: 1.29,
      z1: 1.93,
      tasa10: 10.56,
      z10: 1.25,
      q: 0.840,
      zConfirmacion: 0.95,
    ),
    CandidatoMedido(
      nombre: 'Frecuencia 30',
      codigo: 'FREC30',
      familia: 'Frecuencia',
      tasa1: 0.73,
      z1: -1.81,
      tasa10: 9.47,
      z10: -1.18,
      q: 0.916,
      zConfirmacion: -0.50,
    ),
    CandidatoMedido(
      nombre: 'Frecuencia 200',
      codigo: 'FREC200',
      familia: 'Frecuencia',
      tasa1: 1.00,
      z1: -0.01,
      tasa10: 9.47,
      z10: -1.18,
      q: 0.916,
      zConfirmacion: 0.65,
    ),
  ],
);

/// Ventana: año actual y anterior.
const ResultadoVentana kBusquedaActual = ResultadoVentana(
  etiqueta: '2026 y 2025',
  cortes: 2968,
  cortesConfirmacion: 1981,
  series: 7,
  hipotesis: 40,
  pruebas: 120,
  supervivientes: 0,
  maxZ: 2.83,
  maxZ10: 2.40,
  mediaZ: 0.43,
  desviacionZ: 1.03,
  pFamiliar: 0.869,
  exceso1: 0.55,
  exceso10: 1.65,
  veredicto: 'De 40 métodos probados sobre 2968 cortes de la ventana 2026 y 2025, ninguno supera al azar después de corregir por la cantidad de intentos. El mejor z es 2.83, y con 120 pruebas se espera encontrar uno así por puro azar. Esta ventana puede ver diferencias de 1.65 puntos en los diez primeros; lo más fino que eso queda sin distinguir.',
  top: <CandidatoMedido>[
    CandidatoMedido(
      nombre: 'Ciclo +49',
      codigo: 'CICLO49',
      familia: 'Ciclo de suma',
      tasa1: 0.98,
      z1: -0.13,
      tasa10: 11.32,
      z10: 2.40,
      q: 0.537,
      zConfirmacion: -0.01,
    ),
    CandidatoMedido(
      nombre: 'Ciclo +29',
      codigo: 'CICLO29',
      familia: 'Ciclo de suma',
      tasa1: 1.18,
      z1: 0.98,
      tasa10: 11.08,
      z10: 1.97,
      q: 0.678,
      zConfirmacion: 0.74,
    ),
    CandidatoMedido(
      nombre: 'Bajada',
      codigo: 'BAJADA',
      familia: 'Forma del número',
      tasa1: 1.18,
      z1: 0.98,
      tasa10: 10.98,
      z10: 1.79,
      q: 0.678,
      zConfirmacion: -0.23,
    ),
    CandidatoMedido(
      nombre: 'Ciclo +13',
      codigo: 'CICLO13',
      familia: 'Ciclo de suma',
      tasa1: 1.08,
      z1: 0.43,
      tasa10: 10.98,
      z10: 1.79,
      q: 0.678,
      zConfirmacion: -0.91,
    ),
    CandidatoMedido(
      nombre: 'Cruce de los dos últimos',
      codigo: 'CRUCE',
      familia: 'Forma del número',
      tasa1: 1.08,
      z1: 0.43,
      tasa10: 10.92,
      z10: 1.66,
      q: 0.767,
      zConfirmacion: 0.22,
    ),
    CandidatoMedido(
      nombre: 'Transición combinada',
      codigo: 'MCOMB',
      familia: 'Transición',
      tasa1: 1.52,
      z1: 2.83,
      tasa10: 10.85,
      z10: 1.54,
      q: 0.537,
      zConfirmacion: -0.23,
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
