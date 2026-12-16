import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/sorteo.dart';

/// Fuente alternativa para los sorteos del día.
///
/// El proveedor principal tarda a veces un par de horas en publicar; este
/// endpoint responde con los resultados en cuanto salen. Se consulta solo
/// cuando el horario del sorteo ya pasó y el resultado no está en la base.
class ClienteBoliteros {
  ClienteBoliteros({http.Client? cliente, this.timeout = const Duration(seconds: 20)})
      : _cliente = cliente ?? http.Client();

  final http.Client _cliente;
  final Duration timeout;

  static const String base = 'https://boliteros.com';

  static const Map<String, String> _nombreEstado = <String, String>{
    'FL': 'Florida',
    'NY': 'New York',
    'GA': 'Georgia',
  };

  /// `gameId` del proveedor -> estado y turno de la app.
  static const Map<String, ({String estado, String turno})> juegos =
      <String, ({String estado, String turno})>{
    'FLC': (estado: 'FL', turno: 'M'),
    'FLA': (estado: 'FL', turno: 'E'),
    'NYA': (estado: 'NY', turno: 'M'),
    'NYB': (estado: 'NY', turno: 'E'),
    'GAA': (estado: 'GA', turno: 'M'),
    'GAB': (estado: 'GA', turno: 'E'),
    'GAG': (estado: 'GA', turno: 'N'),
  };

  /// Sorteos del día del estado indicado, ya en el formato de la app.
  Future<List<Sorteo>> hoy(String estado) async {
    final nombre = _nombreEstado[estado];
    if (nombre == null) return <Sorteo>[];

    final uri = Uri.parse(
      '$base/resultados/estado/${Uri.encodeComponent(nombre)}/hoy',
    );
    final respuesta = await _cliente.get(
      uri,
      headers: const <String, String>{'Accept': 'application/json'},
    ).timeout(timeout);

    if (respuesta.statusCode != 200) return <Sorteo>[];
    final datos = jsonDecode(respuesta.body);
    if (datos is! Map<String, dynamic> || datos['ok'] != true) {
      return <Sorteo>[];
    }

    final grupos = datos['resultados'];
    if (grupos is! List) return <Sorteo>[];

    final salida = <Sorteo>[];
    for (final grupo in grupos) {
      if (grupo is! Map) continue;
      final juego = juegos['${grupo['gameId']}'];
      if (juego == null || juego.estado != estado) continue;

      final lista = grupo['resultados'];
      if (lista is! List) continue;

      for (final sorteo in lista) {
        if (sorteo is! Map) continue;
        final convertido = _convertir(sorteo, juego.estado, juego.turno);
        if (convertido != null) salida.add(convertido);
      }
    }
    return salida;
  }

  Sorteo? _convertir(Map sorteo, String estado, String turno) {
    final numeros = sorteo['lastdraw_numbers'];
    if (numeros is! List || numeros.isEmpty) return null;

    final principales = <Map>[
      for (final item in numeros)
        if (item is Map && item['specialBall'] == null) item,
    ]..sort(
        (a, b) => (a['order'] as num? ?? 0).compareTo(b['order'] as num? ?? 0),
      );
    if (principales.length < 3) return null;

    final valores = <String>[
      for (final item in principales.take(3)) '${item['value']}'.trim(),
    ];
    if (valores.any((v) => v.length != 1 || int.tryParse(v) == null)) return null;

    final fecha = _fecha(estado, sorteo['lastdraw_date']);
    if (fecha == null) return null;

    return Sorteo(
      date: fecha,
      state: estado,
      draw: turno,
      numbers: valores.join('-'),
      fijos: <String>['${valores[1]}${valores[2]}', '${valores[2]}${valores[1]}'],
    );
  }

  String? _fecha(String estado, Object? iso) {
    if (iso is! String) return null;
    final fecha = DateTime.tryParse(iso);
    if (fecha == null) return null;
    final utc = fecha.toUtc();
    final dia = utc.day.toString().padLeft(2, '0');
    final mes = utc.month.toString().padLeft(2, '0');
    final anio = (utc.year % 100).toString().padLeft(2, '0');
    return '$dia/$mes/$anio';
  }
}

/// Hora del servidor (no la del dispositivo) leyendo la cabecera `Date`.
///
/// Se usa para decidir si un sorteo ya debería estar publicado.
Future<DateTime?> horaDelServidor({
  http.Client? cliente,
  Duration timeout = const Duration(seconds: 15),
}) async {
  final http.Client propio = cliente ?? http.Client();
  try {
    final respuesta = await propio
        .get(Uri.parse('${ClienteBoliteros.base}/'))
        .timeout(timeout);
    final cabecera = respuesta.headers['date'];
    if (cabecera == null) return null;
    return interpretarFechaHttp(cabecera);
  } catch (_) {
    return null;
  } finally {
    if (cliente == null) propio.close();
  }
}

/// Convierte `Mon, 16 Nov 2026 18:43:26 GMT` en un `DateTime` UTC.
DateTime? interpretarFechaHttp(String valor) {
  const meses = <String, int>{
    'jan': 1,
    'feb': 2,
    'mar': 3,
    'apr': 4,
    'may': 5,
    'jun': 6,
    'jul': 7,
    'aug': 8,
    'sep': 9,
    'oct': 10,
    'nov': 11,
    'dec': 12,
  };

  final partes = valor.replaceAll(',', '').split(RegExp(r'\s+'));
  if (partes.length < 6) return null;
  final dia = int.tryParse(partes[1]);
  final mes = meses[partes[2].toLowerCase()];
  final anio = int.tryParse(partes[3]);
  final hora = partes[4].split(':');
  if (dia == null || mes == null || anio == null || hora.length != 3) {
    return null;
  }
  final h = int.tryParse(hora[0]);
  final m = int.tryParse(hora[1]);
  final s = int.tryParse(hora[2]);
  if (h == null || m == null || s == null) return null;

  return DateTime.utc(anio, mes, dia, h, m, s);
}
