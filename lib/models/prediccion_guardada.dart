/// Predicción guardada en el historial.
///
/// Guarda el top de fijos y el último sorteo analizado, para poder comprobar
/// después si el resultado real cayó dentro del top.
class PrediccionGuardada {
  const PrediccionGuardada({
    required this.fecha,
    required this.estado,
    required this.turno,
    required this.ultimaFecha,
    required this.ordenUltimo,
    required this.top,
    required this.decena,
    required this.terminal,
    required this.total,
    this.motivo,
    this.secuencia1 = false,
    this.juego = const <int>[],
    this.juegoPorFijo = 0,
    this.juegoPremio = 0,
    this.juegoProbabilidad = 0,
  });

  /// Momento en que se generó (ISO 8601).
  final String fecha;
  final String estado;
  final String turno;

  /// Fecha del último sorteo usado como entrada (`dd/MM/aa`).
  final String ultimaFecha;
  final int ordenUltimo;

  /// Fijos del top, en orden.
  final List<int> top;
  final int? decena;
  final int? terminal;
  final int total;

  /// Motivo de la alerta que generó la predicción (si vino de una).
  final String? motivo;

  /// `true` si se calculó con el interruptor de secuencia 1 encendido.
  final bool secuencia1;

  /// Jugada principal que propuso el asesor al guardar: los fijos a cubrir con
  /// el capital y la meta de ese momento. Vacía en las predicciones viejas.
  final List<int> juego;
  final double juegoPorFijo;
  final double juegoPremio;
  final double juegoProbabilidad;

  bool get tieneJuego => juego.isNotEmpty && juegoPorFijo > 0;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'fecha': fecha,
        'estado': estado,
        'turno': turno,
        'ultimaFecha': ultimaFecha,
        'ordenUltimo': ordenUltimo,
        'top': top,
        'decena': decena,
        'terminal': terminal,
        'total': total,
        if (motivo != null) 'motivo': motivo,
        'secuencia1': secuencia1,
        if (juego.isNotEmpty) 'juego': juego,
        if (juegoPorFijo > 0) 'juegoPorFijo': juegoPorFijo,
        if (juegoPremio > 0) 'juegoPremio': juegoPremio,
        if (juegoProbabilidad > 0) 'juegoProbabilidad': juegoProbabilidad,
      };

  static PrediccionGuardada? fromJson(Map<String, dynamic> json) {
    final fecha = json['fecha'];
    final estado = json['estado'];
    final turno = json['turno'];
    final ultimaFecha = json['ultimaFecha'];
    final ordenUltimo = json['ordenUltimo'];
    final top = json['top'];

    if (fecha is! String ||
        estado is! String ||
        turno is! String ||
        ultimaFecha is! String ||
        ordenUltimo is! int ||
        top is! List) {
      return null;
    }

    return PrediccionGuardada(
      fecha: fecha,
      estado: estado,
      turno: turno,
      ultimaFecha: ultimaFecha,
      ordenUltimo: ordenUltimo,
      top: <int>[
        for (final item in top)
          if (item is int) item,
      ],
      decena: json['decena'] is int ? json['decena'] as int : null,
      terminal: json['terminal'] is int ? json['terminal'] as int : null,
      total: json['total'] is int ? json['total'] as int : 0,
      motivo: json['motivo'] is String ? json['motivo'] as String : null,
      secuencia1: json['secuencia1'] == true,
      juego: <int>[
        if (json['juego'] is List)
          for (final item in json['juego'] as List)
            if (item is int) item,
      ],
      juegoPorFijo: (json['juegoPorFijo'] as num?)?.toDouble() ?? 0,
      juegoPremio: (json['juegoPremio'] as num?)?.toDouble() ?? 0,
      juegoProbabilidad: (json['juegoProbabilidad'] as num?)?.toDouble() ?? 0,
    );
  }
}
