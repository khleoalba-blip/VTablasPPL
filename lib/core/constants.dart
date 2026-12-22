/// Constantes compartidas de la app.
///
/// Las rutas de scraping son las mismas páginas públicas que usa la versión
/// de escritorio: no requieren cuenta ni cookies de sesión.
library;

const String kBaseUrl = 'https://www.lotterycorner.com';

/// Versión visible en la app (debe coincidir con pubspec.yaml).
const String kVersionApp = '1.20.0-beta.1';

const String kDesarrollador = 'Ing.YaeCk';

/// Clave `ESTADO_TURNO` -> ruta pública. `{anio}` se sustituye por el año.
const Map<String, String> kRutasScraping = <String, String>{
  'GA_M': '/ga/cash-3-midday/{anio}',
  'GA_E': '/ga/cash-3-evening/{anio}',
  'GA_N': '/ga/cash-3-night/{anio}',
  'FL_M': '/fl/pick-3-midday/{anio}',
  'FL_E': '/fl/pick-3-evening/{anio}',
  'NY_M': '/ny/numbers-midday/{anio}',
  'NY_E': '/ny/numbers-evening/{anio}',
};

const Map<String, List<String>> kTurnosPorState = <String, List<String>>{
  'FL': <String>['M', 'E'],
  'GA': <String>['M', 'E', 'N'],
  'NY': <String>['M', 'E'],
};

/// Orden de aparición de los turnos dentro de un mismo día.
const Map<String, int> kPrioridad = <String, int>{
  'GA_M': 0,
  'FL_M': 1,
  'NY_M': 2,
  'GA_E': 3,
  'FL_E': 4,
  'NY_E': 5,
  'GA_N': 6,
};

const List<String> kEstados = <String>['FL', 'GA', 'NY'];

const List<String> kMeses = <String>[
  'Enero',
  'Febrero',
  'Marzo',
  'Abril',
  'Mayo',
  'Junio',
  'Julio',
  'Agosto',
  'Septiembre',
  'Octubre',
  'Noviembre',
  'Diciembre',
];

const List<String> kDiasSemanaCorto = <String>['D', 'L', 'M', 'M', 'J', 'V', 'S'];

const List<String> kDiasSemanaLargo = <String>[
  'Lunes',
  'Martes',
  'Miércoles',
  'Jueves',
  'Viernes',
  'Sábado',
  'Domingo',
];

const List<String> kPaleta = <String>[
  '#FF0000',
  '#00FF00',
  '#0000FF',
  '#FFFF00',
  '#00FFFF',
  '#FF00FF',
  '#FFA500',
  '#800080',
  '#A52A2A',
  '#000000',
  '#808080',
  '#FFFFFF',
  '#4CAF50',
  '#2196F3',
  '#FF9800',
  '#9C27B0',
  '#F44336',
  '#E91E63',
  '#795548',
  '#607D8B',
  '#8BC34A',
  '#03A9F4',
  '#FFC107',
  '#9E9E9E',
];

/// Mapa de color por dígito que usa el predictor.
const Map<String, String> kColorPorDigito = <String, String>{
  '0': 'Amarillo',
  '5': 'Amarillo',
  '1': 'Morado',
  '6': 'Morado',
  '2': 'Verde',
  '7': 'Verde',
  '3': 'Rojo',
  '8': 'Rojo',
  '4': 'Azul',
  '9': 'Azul',
};

String nombreEstado(String estado) {
  switch (estado) {
    case 'FL':
      return 'Florida';
    case 'GA':
      return 'Georgia';
    case 'NY':
      return 'New York';
    default:
      return estado;
  }
}

/// Nombre visible del turno. La data interna sigue usando M, E y N: esto es
/// solo lo que se lee en pantalla.
String nombreTurno(String turno) {
  switch (turno) {
    case 'M':
      return 'Día';
    case 'E':
      return 'Tarde';
    case 'N':
      return 'Noche';
    default:
      return turno;
  }
}

String nombreMes(int mes) => kMeses[(mes - 1).clamp(0, 11)];
