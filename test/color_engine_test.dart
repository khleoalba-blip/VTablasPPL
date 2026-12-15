import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/color_engine.dart';
import 'package:vtablasppl/models/regla_color.dart';

void main() {
  group('ColorEngine', () {
    test('la regla completa gana sobre las demás', () {
      final motor = ColorEngine(const <ReglaColor>[
        ReglaColor(tipo: 'decena', digito: '4', color: '#FF0000'),
        ReglaColor(tipo: 'completo', digito: '45', color: '#00FF00'),
      ]);
      expect(motor.colorFijo('45'), const Color(0xFF00FF00));
    });

    test('pareja aplica a todas las parejas sin pedir dígito', () {
      final motor = ColorEngine(const <ReglaColor>[
        ReglaColor(tipo: 'pareja', digito: '', color: '#0000FF'),
      ]);
      for (var d = 0; d <= 9; d++) {
        expect(
          motor.colorFijo('$d$d'),
          const Color(0xFF0000FF),
          reason: 'la pareja $d$d debería pintarse',
        );
      }
      expect(motor.colorFijo('34'), isNull);
      expect(motor.colorFijo('70'), isNull);
    });

    test('pareja ignora un dígito heredado de reglas antiguas', () {
      final motor = ColorEngine(const <ReglaColor>[
        ReglaColor(tipo: 'pareja', digito: '3', color: '#00FFFF'),
      ]);
      expect(motor.colorFijo('33'), const Color(0xFF00FFFF));
      expect(motor.colorFijo('77'), const Color(0xFF00FFFF));
    });

    test('dígito aplica en decena o terminal', () {
      final motor = ColorEngine(const <ReglaColor>[
        ReglaColor(tipo: 'digito', digito: '7', color: '#FFFF00'),
      ]);
      expect(motor.colorFijo('70'), const Color(0xFFFFFF00));
      expect(motor.colorFijo('07'), const Color(0xFFFFFF00));
      expect(motor.colorFijo('12'), isNull);
    });

    test('decena + terminal se combinan al 50%', () {
      final motor = ColorEngine(const <ReglaColor>[
        ReglaColor(tipo: 'decena', digito: '2', color: '#000000'),
        ReglaColor(tipo: 'terminal', digito: '8', color: '#FFFFFF'),
      ]);
      final color = motor.colorFijo('28');
      expect(color, isNotNull);
      expect(color!.toARGB32(), const Color(0xFF7F7F7F).toARGB32());
    });

    test('esClaro distingue blancos de negros', () {
      expect(ColorEngine.esClaro(const Color(0xFFFFFFFF)), isTrue);
      expect(ColorEngine.esClaro(const Color(0xFF000000)), isFalse);
    });
  });

  group('ReglaColor', () {
    test('convierte hex a Color y de vuelta', () {
      final color = ReglaColor.colorDe('#4CAF50');
      expect(color.toARGB32(), const Color(0xFF4CAF50).toARGB32());
      expect(ReglaColor.hexDe(color), '#4CAF50');
    });

    test('normaliza colores sin numeral', () {
      final regla = ReglaColor.fromJson(<String, dynamic>{
        'tipo': 'digito',
        'digito': '5',
        'color': 'FF0000',
      });
      expect(regla!.color, '#FF0000');
    });
  });
}
