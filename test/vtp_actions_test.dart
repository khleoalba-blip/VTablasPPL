import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/vtp_actions.dart';
import 'package:vtablasppl/logic/vtp_language.dart';

void main() {
  group('Acciones y resultados VTP', () {
    test('acepta, marca la casilla y calcula un valor', () {
      final regla = VtpReglaResultado(
        condicion: VtpBinaria(
          const VtpReferencia('A2.1'),
          VtpOperador.mayorIgual,
          VtpConstante(VtpValor.entero(5)),
        ),
        acciones: [
          const VtpAccionMarcar('A2'),
          VtpAccionCalcular(
            'doble',
            VtpBinaria(
              const VtpReferencia('A2.1'),
              VtpOperador.multiplicar,
              VtpConstante(VtpValor.entero(2)),
            ),
          ),
        ],
      );

      final lote = regla.evaluar([
        VtpContexto(casillas: {'A2': VtpValor.fijo('82')}),
        VtpContexto(casillas: {'A2': VtpValor.fijo('31')}),
      ]);

      expect(lote.aceptadas, 1);
      expect(lote.rechazadas, 1);
      expect(lote.errores, 0);
      expect(lote.resultados.first.marcas.single.referencia, 'A2');
      expect(lote.resultados.first.marcas.single.valor.valor, '82');
      expect(lote.resultados.first.calculos.single.clave, 'doble');
      expect(lote.resultados.first.calculos.single.valor.valor, 16);
      expect(lote.resultados.last.marcas, isEmpty);
    });

    test('las referencias relativas se resuelven en la rejilla coincidente', () {
      final regla = VtpReglaResultado(
        condicion: VtpConstante(VtpValor.logico(true)),
        acciones: [const VtpAccionMarcar('A2')],
      );

      final lote = regla.evaluar([
        VtpContexto(
          casillas: {'D4': VtpValor.fijo('27')},
          referenciasRelativas: {'A2': 'D4'},
        ),
      ]);

      expect(lote.resultados.single.marcas.single.valor.valor, '27');
      expect(lote.resultados.single.marcas.single.referencia, 'A2');
    });

    test('un error de acción no publica resultados parciales', () {
      final regla = VtpReglaResultado(
        condicion: VtpConstante(VtpValor.logico(true)),
        acciones: [
          const VtpAccionCalcular('primero', VtpConstante(VtpValor.entero(9))),
          const VtpAccionMarcar('Z99'),
        ],
      );

      final lote = regla.evaluar([VtpContexto(casillas: const {})]);

      expect(lote.errores, 1);
      expect(lote.resultados.single.error, contains('no válida'));
      expect(lote.resultados.single.calculos, isEmpty);
      expect(lote.resultados.single.marcas, isEmpty);
    });

    test('una condición falsa no ejecuta las acciones', () {
      final regla = VtpReglaResultado(
        condicion: VtpConstante(VtpValor.logico(false)),
        acciones: [const VtpAccionMarcar('A2')],
      );

      final lote = regla.evaluar([VtpContexto(casillas: const {})]);

      expect(lote.rechazadas, 1);
      expect(lote.resultados.single.marcas, isEmpty);
      expect(lote.resultados.single.error, isNull);
    });

    test('condiciones no lógicas generan error aislado', () {
      final regla = VtpReglaResultado(
        condicion: VtpConstante(VtpValor.entero(1)),
      );

      final lote = regla.evaluar([VtpContexto(casillas: const {})]);

      expect(lote.errores, 1);
      expect(lote.resultados.single.error,
          contains('debe producir verdadero o falso'));
    });

    test('rechaza claves de cálculo duplicadas', () {
      expect(
        () => VtpReglaResultado(
          condicion: VtpConstante(VtpValor.logico(true)),
          acciones: [
            const VtpAccionCalcular('resultado', VtpConstante(VtpValor.entero(1))),
            const VtpAccionCalcular('resultado', VtpConstante(VtpValor.entero(2))),
          ],
        ),
        throwsA(isA<VtpError>()),
      );
    });
  });
}
