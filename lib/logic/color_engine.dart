import 'dart:ui' show Color;

import '../models/regla_color.dart';

/// Resuelve el color de un "fijo" según las reglas activas.
///
/// Orden de prioridad (el mismo de la versión de escritorio):
/// 1. `completo`  – coincide con el fijo exacto.
/// 2. `pareja`    – fijo doble (22, 33...).
/// 3. `digito`    – el dígito aparece en cualquier posición.
/// 4. `decena` + `terminal` – se mezclan ambos colores.
/// 5. `decena` o `terminal` por separado.
class ColorEngine {
  ColorEngine(this.reglas);

  final List<ReglaColor> reglas;

  Color? colorFijo(String? fijo) {
    if (fijo == null || fijo.length < 2) return null;

    for (final regla in reglas) {
      if (regla.tipo == 'completo' && regla.digito == fijo) {
        return ReglaColor.colorDe(regla.color);
      }
    }

    for (final regla in reglas) {
      if (regla.tipo == 'pareja' &&
          fijo[0] == fijo[1] &&
          regla.digito == fijo[0]) {
        return ReglaColor.colorDe(regla.color);
      }
    }

    for (final regla in reglas) {
      if (regla.tipo == 'digito' &&
          (fijo[0] == regla.digito || fijo[1] == regla.digito)) {
        return ReglaColor.colorDe(regla.color);
      }
    }

    Color? decena;
    Color? terminal;
    for (final regla in reglas) {
      if (regla.tipo == 'decena' && regla.digito == fijo[0] && decena == null) {
        decena = ReglaColor.colorDe(regla.color);
      }
      if (regla.tipo == 'terminal' &&
          regla.digito == fijo[1] &&
          terminal == null) {
        terminal = ReglaColor.colorDe(regla.color);
      }
    }
    if (decena != null && terminal != null) return combinar(decena, terminal);
    return decena ?? terminal;
  }

  static Color combinar(Color a, Color b) {
    final va = a.toARGB32();
    final vb = b.toARGB32();
    int promedio(int desplazamiento) =>
        (((va >> desplazamiento) & 0xFF) + ((vb >> desplazamiento) & 0xFF)) ~/
        2;
    return Color.fromARGB(255, promedio(16), promedio(8), promedio(0));
  }

  /// Equivalente a la fórmula de luminosidad que usaba la app de escritorio.
  static bool esClaro(Color color) {
    final valor = color.toARGB32();
    final r = (valor >> 16) & 0xFF;
    final g = (valor >> 8) & 0xFF;
    final b = valor & 0xFF;
    return (0.299 * r + 0.587 * g + 0.114 * b) / 255 > 0.5;
  }
}
