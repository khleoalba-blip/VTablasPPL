/// Un sorteo: fecha `dd/MM/aa`, estado, turno, número `a-b-c` y los dos
/// "fijos" que se pintan en las tablas (2.º+3.er dígito y su inverso).
///
/// La fecha se descompone una sola vez en `anio`, `mes`, `dia` y `orden`
/// para que ordenar y filtrar no tenga que construir `DateTime` en cada
/// comparación (con 60.000 registros eso se nota).
class Sorteo {
  Sorteo._({
    required this.date,
    required this.state,
    required this.draw,
    required this.numbers,
    required this.fijos,
    required this.anio,
    required this.mes,
    required this.dia,
  });

  factory Sorteo({
    required String date,
    required String state,
    required String draw,
    required String numbers,
    required List<String> fijos,
  }) {
    return Sorteo._(
      date: date,
      state: state,
      draw: draw,
      numbers: numbers,
      fijos: fijos,
      anio: _anioDe(date),
      mes: _parte(date, 3),
      dia: _parte(date, 0),
    );
  }

  final String date;
  final String state;
  final String draw;
  final String numbers;
  final List<String> fijos;
  final int anio;
  final int mes;
  final int dia;

  /// Clave numérica ordenable: `aaaammdd`.
  int get orden => anio * 10000 + mes * 100 + dia;

  String get clave => '$date-$state-$draw';

  String get clavePrioridad => '${state}_$draw';

  bool get fechaValida =>
      anio >= 1900 && mes >= 1 && mes <= 12 && dia >= 1 && dia <= 31;

  DateTime? get fecha {
    if (!fechaValida) return null;
    return DateTime(anio, mes, dia);
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'date': date,
        'state': state,
        'draw': draw,
        'numbers': numbers,
        'fijos': fijos,
      };

  static Sorteo? fromJson(Map<String, dynamic> json) {
    final date = json['date'];
    final state = json['state'];
    final draw = json['draw'];
    final numbers = json['numbers'];
    if (date is! String || state is! String || draw is! String || numbers is! String) {
      return null;
    }
    if (date.length != 8 || date[2] != '/' || date[5] != '/') return null;

    final fijosRaw = json['fijos'];
    final fijos = <String>[];
    if (fijosRaw is List) {
      for (final item in fijosRaw) {
        if (item is String) fijos.add(item);
      }
    }
    if (fijos.length < 2) {
      final partes = numbers.split('-');
      if (partes.length >= 3) {
        fijos
          ..clear()
          ..add('${partes[1]}${partes[2]}')
          ..add('${partes[2]}${partes[1]}');
      }
    }

    final sorteo = Sorteo(
      date: date,
      state: state,
      draw: draw,
      numbers: numbers,
      fijos: fijos,
    );
    return sorteo.fechaValida ? sorteo : null;
  }

  static List<Sorteo> listaDesdeJson(dynamic raw) {
    if (raw is! List) return <Sorteo>[];
    final salida = <Sorteo>[];
    for (final item in raw) {
      if (item is Map<String, dynamic>) {
        final sorteo = Sorteo.fromJson(item);
        if (sorteo != null) salida.add(sorteo);
      } else if (item is Map) {
        final sorteo = Sorteo.fromJson(Map<String, dynamic>.from(item));
        if (sorteo != null) salida.add(sorteo);
      }
    }
    return salida;
  }

  static int _parte(String fecha, int desde) {
    if (fecha.length < desde + 2) return 0;
    return int.tryParse(fecha.substring(desde, desde + 2)) ?? 0;
  }

  /// La fecha llega como `dd/MM/aa`. Los años con dos dígitos se resuelven con
  /// pivote en 70: `88` → 1988 y `25` → 2025.
  static int _anioDe(String fecha) {
    final dos = _parte(fecha, 6);
    return dos >= 70 ? 1900 + dos : 2000 + dos;
  }
}
