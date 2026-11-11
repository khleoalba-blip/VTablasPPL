import 'dart:ui' show Color;

/// Regla de color del tablero.
///
/// `tipo` puede ser: `completo`, `pareja`, `digito`, `decena` o `terminal`.
/// El color se guarda como `#RRGGBB` para mantener compatibilidad con el
/// `reglas_color.json` de la versión de escritorio.
class ReglaColor {
  const ReglaColor({
    required this.tipo,
    required this.digito,
    required this.color,
  });

  final String tipo;
  final String digito;
  final String color;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'tipo': tipo,
        'digito': digito,
        'color': color,
      };

  static ReglaColor? fromJson(Map<String, dynamic> json) {
    final tipo = json['tipo'];
    final digito = json['digito'];
    final color = json['color'];
    if (tipo is! String || digito is! String || color is! String) return null;
    return ReglaColor(
      tipo: tipo,
      digito: digito,
      color: color.startsWith('#') ? color : '#$color',
    );
  }

  static Color colorDe(String hex) {
    var valor = hex.replaceAll('#', '').trim();
    if (valor.length == 6) valor = 'FF$valor';
    final numero = int.tryParse(valor, radix: 16) ?? 0xFF000000;
    return Color(numero);
  }

  static String hexDe(Color color) {
    final argb = color.toARGB32();
    final rgb = argb & 0xFFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  String get etiqueta {
    switch (tipo) {
      case 'completo':
        return 'Completo';
      case 'pareja':
        return 'Pareja';
      case 'digito':
        return 'Dígito';
      case 'decena':
        return 'Decena';
      case 'terminal':
        return 'Terminal';
      default:
        return tipo;
    }
  }
}
