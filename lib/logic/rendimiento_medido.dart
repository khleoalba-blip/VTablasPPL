// GENERADO AUTOMÁTICAMENTE — no editar a mano.
//
// Fuente: backtest walk-forward sobre assets/data/sorteos_seed.json
// (63907 sorteos, calentamiento de 300 por serie).
// Cada corte usa solo los sorteos anteriores a él.
//
// Para regenerarlo: flutter test tool/generar_rendimiento_test.dart
library;

import 'rendimiento.dart';

/// Fecha de la medición.
const String kFechaMedicion = '2026-12-11';

/// Sorteos evaluados (todos los del histórico con datos suficientes).
const int kSorteosAuditados = 63907;

/// Pago usado en la medición: fijo 80 por 1.
const double kPagoMedicion = 80;

/// Rendimiento de cada método del motor, medido sobre el histórico.
const List<RendimientoMetodo> kRendimientoMetodos =
    <RendimientoMetodo>[
  RendimientoMetodo(
    sigla: 'EH',
    nombre: 'Por horario',
    primera: 0.98,
    top3: 1.68,
    top10: 1.78,
    candidatos: 1.78,
    muestras: 35979,
    z: -0.47,
    coincidencias: 1.79,
    roiTop1: -22.0,
  ),
  RendimientoMetodo(
    sigla: 'EST',
    nombre: 'Por estado',
    primera: 0.96,
    top3: 2.06,
    top10: 2.61,
    candidatos: 2.68,
    muestras: 49961,
    z: -0.84,
    coincidencias: 2.71,
    roiTop1: -23.0,
  ),
  RendimientoMetodo(
    sigla: 'ARR',
    nombre: 'Hacia arriba',
    primera: 1.04,
    top3: 1.74,
    top10: 1.87,
    candidatos: 1.77,
    muestras: 35975,
    z: 0.70,
    coincidencias: 1.78,
    roiTop1: -17.1,
  ),
  RendimientoMetodo(
    sigla: 'LI',
    nombre: 'Lateral izquierdo',
    primera: 1.01,
    top3: 1.66,
    top10: 1.77,
    candidatos: 1.77,
    muestras: 35957,
    z: 0.23,
    coincidencias: 1.79,
    roiTop1: -19.0,
  ),
  RendimientoMetodo(
    sigla: 'LD',
    nombre: 'Lateral derecho',
    primera: 0.90,
    top3: 1.61,
    top10: 1.72,
    candidatos: 1.77,
    muestras: 35930,
    z: -1.98,
    coincidencias: 1.79,
    roiTop1: -28.3,
  ),
];

/// Estrategias de cobertura medidas fuera de muestra.
const List<EstrategiaMedida> kEstrategiasMedidas =
    <EstrategiaMedida>[
  EstrategiaMedida(
    nombre: '5 más atrasados',
    descripcion: 'Los 5 fijos con más sorteos sin salir.',
    acierto: 5.09,
    azar: 5.00,
    roi: -18.5,
    z: 1.06,
    p: 0.292,
    muestras: 61807,
  ),
  EstrategiaMedida(
    nombre: 'Un fijo al azar',
    descripcion: 'Cobertura mínima determinista: el fijo del sorteo anterior.',
    acierto: 1.01,
    azar: 1.00,
    roi: -18.8,
    z: 0.36,
    p: 0.733,
    muestras: 61807,
  ),
  EstrategiaMedida(
    nombre: 'Solo dobles',
    descripcion: '00, 11, 22, 33, 44, 55, 66, 77, 88 y 99.',
    acierto: 10.10,
    azar: 10.00,
    roi: -19.2,
    z: 0.81,
    p: 0.423,
    muestras: 61807,
  ),
  EstrategiaMedida(
    nombre: 'Decena caliente (30)',
    descripcion: 'Los 10 fijos de la decena más salida en 30 sorteos.',
    acierto: 10.09,
    azar: 10.00,
    roi: -19.3,
    z: 0.75,
    p: 0.454,
    muestras: 61807,
  ),
  EstrategiaMedida(
    nombre: 'Cuadrante dominante (50)',
    descripcion: 'Los 25 fijos del cuadrante que más salió en los últimos 50 sorteos.',
    acierto: 25.15,
    azar: 25.00,
    roi: -19.5,
    z: 0.88,
    p: 0.379,
    muestras: 61807,
  ),
  EstrategiaMedida(
    nombre: 'Cuadrante dominante (30)',
    descripcion: 'Igual que el anterior con ventana de 30.',
    acierto: 25.14,
    azar: 25.00,
    roi: -19.5,
    z: 0.83,
    p: 0.410,
    muestras: 61807,
  ),
  EstrategiaMedida(
    nombre: '10 más salidos (30)',
    descripcion: 'Los 10 fijos más repetidos en los últimos 30 sorteos.',
    acierto: 10.00,
    azar: 10.00,
    roi: -20.0,
    z: 0.03,
    p: 0.981,
    muestras: 61807,
  ),
  EstrategiaMedida(
    nombre: '10 más atrasados',
    descripcion: 'Los 10 fijos con más sorteos sin salir.',
    acierto: 9.97,
    azar: 10.00,
    roi: -20.3,
    z: -0.28,
    p: 0.787,
    muestras: 61807,
  ),
  EstrategiaMedida(
    nombre: 'Decena fría (30)',
    descripcion: 'Los 10 fijos de la decena menos salida en 30 sorteos.',
    acierto: 9.96,
    azar: 10.00,
    roi: -20.3,
    z: -0.33,
    p: 0.746,
    muestras: 61807,
  ),
  EstrategiaMedida(
    nombre: '10 más salidos (100)',
    descripcion: 'Los 10 fijos más repetidos en los últimos 100 sorteos.',
    acierto: 9.84,
    azar: 10.00,
    roi: -21.3,
    z: -1.30,
    p: 0.197,
    muestras: 61807,
  ),
];
