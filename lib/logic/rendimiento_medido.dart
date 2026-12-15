// GENERADO AUTOMÁTICAMENTE — no editar a mano.
//
// Fuente: backtest walk-forward sobre assets/data/sorteos_seed.json
// (66132 sorteos, calentamiento de 300 por serie).
// Cada corte usa solo los sorteos anteriores a él.
//
// Para regenerarlo: flutter test tool/generar_rendimiento_test.dart
library;

import 'rendimiento.dart';

/// Fecha de la medición.
const String kFechaMedicion = '2026-12-11';

/// Sorteos evaluados (todos los del histórico con datos suficientes).
const int kSorteosAuditados = 66132;

/// Pago usado en la medición: fijo 80 por 1.
const double kPagoMedicion = 80;

/// Rendimiento de cada método del motor, medido sobre el histórico.
const List<RendimientoMetodo> kRendimientoMetodos =
    <RendimientoMetodo>[
  RendimientoMetodo(
    sigla: 'EH',
    nombre: 'Por horario',
    primera: 0.97,
    top3: 1.70,
    top10: 1.80,
    candidatos: 1.80,
    muestras: 37804,
    z: -0.67,
    coincidencias: 1.81,
    roiTop1: -22.8,
  ),
  RendimientoMetodo(
    sigla: 'EST',
    nombre: 'Por estado',
    primera: 0.97,
    top3: 2.09,
    top10: 2.68,
    candidatos: 2.74,
    muestras: 52271,
    z: -0.60,
    coincidencias: 2.78,
    roiTop1: -22.1,
  ),
  RendimientoMetodo(
    sigla: 'ARR',
    nombre: 'Hacia arriba',
    primera: 1.03,
    top3: 1.72,
    top10: 1.86,
    candidatos: 1.79,
    muestras: 37750,
    z: 0.49,
    coincidencias: 1.80,
    roiTop1: -18.0,
  ),
  RendimientoMetodo(
    sigla: 'LI',
    nombre: 'Lateral izquierdo',
    primera: 1.02,
    top3: 1.68,
    top10: 1.80,
    candidatos: 1.80,
    muestras: 37778,
    z: 0.48,
    coincidencias: 1.81,
    roiTop1: -18.0,
  ),
  RendimientoMetodo(
    sigla: 'LD',
    nombre: 'Lateral derecho',
    primera: 0.91,
    top3: 1.65,
    top10: 1.77,
    candidatos: 1.79,
    muestras: 37742,
    z: -1.78,
    coincidencias: 1.81,
    roiTop1: -27.3,
  ),
];

/// Estrategias de cobertura medidas fuera de muestra.
const List<EstrategiaMedida> kEstrategiasMedidas =
    <EstrategiaMedida>[
  EstrategiaMedida(
    nombre: '5 más atrasados',
    descripcion: 'Los 5 fijos con más sorteos sin salir.',
    acierto: 5.08,
    azar: 5.00,
    roi: -18.7,
    z: 0.91,
    p: 0.366,
    muestras: 64032,
  ),
  EstrategiaMedida(
    nombre: 'Un fijo al azar',
    descripcion: 'Cobertura mínima determinista: el fijo del sorteo anterior.',
    acierto: 1.02,
    azar: 1.00,
    roi: -18.8,
    z: 0.38,
    p: 0.715,
    muestras: 64032,
  ),
  EstrategiaMedida(
    nombre: 'Solo dobles',
    descripcion: '00, 11, 22, 33, 44, 55, 66, 77, 88 y 99.',
    acierto: 10.10,
    azar: 10.00,
    roi: -19.2,
    z: 0.88,
    p: 0.382,
    muestras: 64032,
  ),
  EstrategiaMedida(
    nombre: 'Cuadrante dominante (50)',
    descripcion: 'Los 25 fijos del cuadrante que más salió en los últimos 50 sorteos.',
    acierto: 25.22,
    azar: 25.00,
    roi: -19.3,
    z: 1.26,
    p: 0.210,
    muestras: 64032,
  ),
  EstrategiaMedida(
    nombre: 'Cuadrante dominante (30)',
    descripcion: 'Igual que el anterior con ventana de 30.',
    acierto: 25.18,
    azar: 25.00,
    roi: -19.4,
    z: 1.04,
    p: 0.300,
    muestras: 64032,
  ),
  EstrategiaMedida(
    nombre: 'Decena caliente (30)',
    descripcion: 'Los 10 fijos de la decena más salida en 30 sorteos.',
    acierto: 10.07,
    azar: 10.00,
    roi: -19.5,
    z: 0.55,
    p: 0.586,
    muestras: 64032,
  ),
  EstrategiaMedida(
    nombre: '10 más salidos (30)',
    descripcion: 'Los 10 fijos más repetidos en los últimos 30 sorteos.',
    acierto: 9.97,
    azar: 10.00,
    roi: -20.2,
    z: -0.23,
    p: 0.826,
    muestras: 64032,
  ),
  EstrategiaMedida(
    nombre: 'Decena fría (30)',
    descripcion: 'Los 10 fijos de la decena menos salida en 30 sorteos.',
    acierto: 9.96,
    azar: 10.00,
    roi: -20.3,
    z: -0.31,
    p: 0.765,
    muestras: 64032,
  ),
  EstrategiaMedida(
    nombre: '10 más atrasados',
    descripcion: 'Los 10 fijos con más sorteos sin salir.',
    acierto: 9.94,
    azar: 10.00,
    roi: -20.5,
    z: -0.48,
    p: 0.638,
    muestras: 64032,
  ),
  EstrategiaMedida(
    nombre: '10 más salidos (100)',
    descripcion: 'Los 10 fijos más repetidos en los últimos 100 sorteos.',
    acierto: 9.85,
    azar: 10.00,
    roi: -21.2,
    z: -1.24,
    p: 0.217,
    muestras: 64032,
  ),
];
