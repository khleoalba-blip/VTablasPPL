/// Un sorteo: fecha `dd/MM/aa`, estado, turno, número `a-b-c` y los dos
/// "fijos" que se pintan en las tablas (2.º+3.er dígito y su inverso).
class Sorteo {
  const Sorteo({
    required this.date,
    required this.state,
    required this.draw,
    required this.numbers,
    required this.fijos,
  });

  final String date;
  final String state;
  final String draw;
  final String numbers;
  final List<String> fijos;

  String get clave => '$date-$state-$draw';

  String get clavePrioridad => '${state}_$draw';

  DateTime? get fecha {
    final partes = date.split('/');
    if (partes.length != 3) return null;
    final dia = int.tryParse(partes[0]);
    final mes = int.tryParse(partes[1]);
    final anio = int.tryParse(partes[2]);
    if (dia == null || mes == null || anio == null) return null;
    if (mes < 1 || mes > 12 || dia < 1 || dia > 31) return null;
    return DateTime(2000 + anio, mes, dia);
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
    return Sorteo(
      date: date,
      state: state,
      draw: draw,
      numbers: numbers,
      fijos: fijos,
    );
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
}
