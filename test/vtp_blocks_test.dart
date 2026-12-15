import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/vtp_actions.dart';
import 'package:vtablasppl/logic/vtp_blocks.dart';
import 'package:vtablasppl/logic/vtp_language.dart';

void main() {
  group('Compilador de bloques visuales VTP', () {
    test('compila una condición anidada y sus acciones', () {
      final condicion = VtpBloqueBinario(
        'and',
        operador: VtpOperador.y,
        izquierda: VtpBloqueBinario(
          'gt',
          operador: VtpOperador.mayor,
          izquierda: const VtpBloqueReferencia('ref-a2', 'A2'),
          derecha: const VtpBloqueConstante('five', VtpValor.entero(5)),
        ),
        derecha: VtpBloqueBinario(
          'eq',
          operador: VtpOperador.igual,
          izquierda: const VtpBloqueReferencia('ref-b2', 'B2'),
          derecha: const VtpBloqueConstante('ten', VtpValor.entero(10)),
        ),
      );

      final regla = const VtpCompiladorVisual().compilarRegla(
        condicion: condicion,
        acciones: [
          VtpBloqueAccionMarcar('mark', 'A2'),
          VtpBloqueAccionCalcular(
            'calc',
            'doble',
            VtpBloqueBinario(
              'mul',
              operador: VtpOperador.multiplicar,
              izquierda: const VtpBloqueReferencia('calc-ref', 'A2'),
              derecha: const VtpBloqueConstante('two', VtpValor.entero(2)),
            ),
          ),
        ],
      );

      final lote = regla.evaluar([
        VtpContexto(casillas: {
          'A2': VtpValor.entero(8),
          'B2': VtpValor.entero(10),
        }),
        VtpContexto(casillas: {
          'A2': VtpValor.entero(3),
          'B2': VtpValor.entero(10),
        }),
      ]);

      expect(lote.aceptadas, 1);
      expect(lote.rechazadas, 1);
      expect(lote.resultados.first.marcas.single.referencia, 'A2');
      expect(lote.resultados.first.calculos.single.valor.numero, 16);
    });

    test('rechaza identidades duplicadas entre expresión y acciones', () {
      expect(
        () => const VtpCompiladorVisual().compilarRegla(
          condicion: const VtpBloqueConstante('same', VtpValor.logico(true)),
          acciones: [const VtpBloqueAccionMarcar('same', 'A1')],
        ),
        throwsA(isA<VtpError>()),
      );
    });

    test('rechaza identidades vacías y referencias vacías', () {
      expect(
        () => const VtpCompiladorVisual().compilarRegla(
          condicion: const VtpBloqueConstante(' ', VtpValor.logico(true)),
        ),
        throwsA(isA<VtpError>()),
      );
      expect(
        () => const VtpCompiladorVisual().compilarRegla(
          condicion: const VtpBloqueReferencia('ref', ' '),
        ),
        throwsA(isA<VtpError>()),
      );
    });

    test('limita profundidad y cantidad de repeticiones', () {
      final profundo = VtpBloqueNegacion(
        'n1',
        VtpBloqueNegacion(
          'n2',
          const VtpBloqueConstante('v', VtpValor.logico(true)),
        ),
      );
      expect(
        () => const VtpCompiladorVisual(profundidadMaxima: 1)
            .compilarRegla(condicion: profundo),
        throwsA(isA<VtpError>()),
      );
      expect(
        () => const VtpCompiladorVisual().compilarRegla(
          condicion: const VtpBloqueRepetir(
            'repeat',
            veces: 1001,
            expresion: VtpBloqueIndice('index'),
          ),
        ),
        throwsA(isA<VtpError>()),
      );
    });
  });
}
