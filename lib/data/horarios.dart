/// Horarios oficiales de cada sorteo y conversión a la hora del Este.
///
/// Los horarios salen del calendario publicado por el proveedor alternativo
/// (consultado el 15/11/2026) y están en hora del Este de EE. UU., que cambia
/// entre EST (UTC-5) y EDT (UTC-4).
library;

class HorarioSorteo {
  const HorarioSorteo(this.hora, this.minuto);

  final int hora;
  final int minuto;

  String get etiqueta =>
      '${hora.toString().padLeft(2, '0')}:${minuto.toString().padLeft(2, '0')}';
}

/// Clave `ESTADO_TURNO` -> hora del sorteo en el Este.
const Map<String, HorarioSorteo> kHorariosSorteo = <String, HorarioSorteo>{
  'FL_M': HorarioSorteo(13, 30),
  'FL_E': HorarioSorteo(21, 45),
  'NY_M': HorarioSorteo(14, 30),
  'NY_E': HorarioSorteo(22, 30),
  'GA_M': HorarioSorteo(12, 29),
  'GA_E': HorarioSorteo(18, 59),
  'GA_N': HorarioSorteo(23, 34),
};

/// Minutos de margen tras el sorteo antes de considerarlo pendiente.
const int kMargenSorteo = 4;

DateTime _enesimoDomingo(int anio, int mes, int n) {
  final primero = DateTime.utc(anio, mes, 1);
  // weekday: lunes = 1 … domingo = 7.
  final adelanto = (7 - primero.weekday) % 7;
  return DateTime.utc(anio, mes, 1 + adelanto + (n - 1) * 7);
}

/// Horario de verano de EE. UU.: del segundo domingo de marzo al primer
/// domingo de noviembre.
bool enHorarioDeVerano(DateTime utc) {
  final inicio = _enesimoDomingo(utc.year, 3, 2).add(const Duration(hours: 7));
  final fin = _enesimoDomingo(utc.year, 11, 1).add(const Duration(hours: 6));
  return !utc.isBefore(inicio) && utc.isBefore(fin);
}

/// Hora del Este correspondiente a un instante UTC, devuelta como UTC para
/// poder restar fechas sin líos de zona horaria.
DateTime horaDelEste(DateTime utc) {
  final desfase = enHorarioDeVerano(utc) ? 4 : 5;
  return utc.subtract(Duration(hours: desfase));
}

/// Fecha (año, mes, día) del último sorteo que ya debería tener resultado.
///
/// Devuelve `null` si el turno no tiene horario conocido.
DateTime? ultimoSorteoProgramado(
  DateTime utcAhora,
  String estado,
  String turno,
) {
  final horario = kHorariosSorteo['${estado}_$turno'];
  if (horario == null) return null;

  final este = horaDelEste(utcAhora);
  final hoy = DateTime.utc(
    este.year,
    este.month,
    este.day,
    horario.hora,
    horario.minuto,
  ).add(const Duration(minutes: kMargenSorteo));

  if (este.isBefore(hoy)) {
    return DateTime.utc(este.year, este.month, este.day - 1);
  }
  return DateTime.utc(este.year, este.month, este.day);
}

/// `true` si el sorteo ya se jugó (hora del Este) y el resultado todavía no
/// está en la base local.
bool faltaResultado({
  required DateTime utcAhora,
  required String estado,
  required String turno,
  required bool Function(DateTime fecha) existe,
}) {
  final fecha = ultimoSorteoProgramado(utcAhora, estado, turno);
  if (fecha == null) return false;
  return !existe(fecha);
}
