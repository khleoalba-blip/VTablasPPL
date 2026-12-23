// Declaraciones, variables, inverso y condiciones múltiples del laboratorio
// de fórmulas: el lenguaje, el modelo y la regla que corre todo junto.
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/vtp_actions.dart';
import 'package:vtablasppl/logic/vtp_blocks.dart';
import 'package:vtablasppl/logic/vtp_formula_model.dart';
import 'package:vtablasppl/logic/vtp_language.dart';

VtpValor _fijo(String valor) => VtpValor.fijo(valor);

VtpContexto _contextoConA1({Map<String, VtpValor> variables = const {}}) =>
    VtpContexto(
      casillas: <String, VtpValor>{'A1': _fijo('34')},
      variables: variables,
    );

void main() {
  group('inverso', () {
    const interprete = VtpInterprete();

    test('voltea las cifras del fijo: 34 → 43 y 05 → 50', () {
      expect(
        interprete
            .evaluar(const VtpLlamada(VtpFuncion.inverso, VtpReferencia('A1')),
                _contextoConA1())
            .valor,
        '43',
      );
      final contexto05 = VtpContexto(
        casillas: <String, VtpValor>{'A1': _fijo('05')},
      );
      expect(
        interprete
            .evaluar(const VtpLlamada(VtpFuncion.inverso, VtpReferencia('A1')),
                contexto05)
            .valor,
        '50',
      );
    });

    test('el inverso del inverso es el fijo original', () {
      final directo = const VtpInterprete().evaluar(
        const VtpLlamada(
          VtpFuncion.inverso,
          VtpReferencia('A1'),
        ),
        _contextoConA1(),
      );
      final devuelta = const VtpInterprete().evaluar(
        VtpLlamada(VtpFuncion.inverso, VtpConstante(directo)),
        _contextoConA1(),
      );
      expect(devuelta.valor, '34');
    });
  });

  group('variables en el lenguaje', () {
    const interprete = VtpInterprete();

    test('lee la variable declarada en el contexto', () {
      final contexto = _contextoConA1(variables: <String, VtpValor>{
        'x': VtpValor.entero(7),
      });
      expect(
        interprete.evaluar(const VtpReferenciaVariable('x'), contexto).valor,
        7,
      );
    });

    test('leer una variable sin declarar es un error aislado', () {
      expect(
        () => interprete.evaluar(
          const VtpReferenciaVariable('y'),
          _contextoConA1(),
        ),
        throwsA(isA<VtpError>()),
      );
    });

    test('las variables se usan en operaciones y comparaciones', () {
      final contexto = _contextoConA1(variables: <String, VtpValor>{
        'x': VtpValor.entero(3),
      });
      final suma = interprete.evaluar(
        VtpBinaria(
          const VtpReferenciaVariable('x'),
          VtpOperador.sumar,
          const VtpReferencia('A1.1'),
        ),
        contexto,
      );
      expect(suma.numero, 6);
    });

    test('el Si de las declaraciones recorta la suma a un dígito', () {
      // El escenario clásico pedido en el laboratorio:
      // x = C1.1 + C3.1; y = si(x ≤ 9, x, x − 10); condición y = C5.1.
      final contexto = _contextoConA1();
      final x = VtpBinaria(
        const VtpReferencia('A1.1'),
        VtpOperador.sumar,
        const VtpReferencia('A1.2'),
      ); // 3 + 4 = 7
      final y = VtpCondicional(
        condicion: VtpBinaria(x, VtpOperador.menorIgual, VtpConstante(VtpValor.entero(9))),
        siVerdadero: x,
        siFalso: VtpBinaria(x, VtpOperador.restar, VtpConstante(VtpValor.entero(10))),
      );
      // x = 7 ≤ 9 → y = 7.
      final evaluado = interprete.evaluar(y, contexto);
      expect(evaluado.numero, 7);

      // Con A1 = 68: x = 6 + 8 = 14 > 9 → y = 14 − 10 = 4.
      final contexto68 = VtpContexto(
        casillas: <String, VtpValor>{'A1': _fijo('68')},
      );
      final x68 = VtpBinaria(
        const VtpReferencia('A1.1'),
        VtpOperador.sumar,
        const VtpReferencia('A1.2'),
      );
      final y68 = VtpCondicional(
        condicion: VtpBinaria(x68, VtpOperador.menorIgual, VtpConstante(VtpValor.entero(9))),
        siVerdadero: x68,
        siFalso: VtpBinaria(x68, VtpOperador.restar, VtpConstante(VtpValor.entero(10))),
      );
      expect(interprete.evaluar(y68, contexto68).numero, 4);
    });
  });

  group('regla con declaraciones', () {
    VtpContexto aparicion(String fijo) => VtpContexto(
          casillas: <String, VtpValor>{'A1': _fijo(fijo)},
        );

    test('corre las declaraciones antes de la condición', () {
      // x = A1.1; condición: x = 3 → solo el fijo 34 (decena 3) pasa.
      final regla = VtpReglaResultado(
        condicion: VtpBinaria(
          const VtpReferenciaVariable('x'),
          VtpOperador.igual,
          VtpConstante(VtpValor.entero(3)),
        ),
        declaraciones: <VtpDeclaracion>[
          VtpDeclaracion(
            'x',
            const VtpReferencia('A1.1'),
          ),
        ],
      );
      final lote = regla.evaluar(<VtpContexto>[
        aparicion('34'),
        aparicion('52'),
      ]);
      expect(lote.aceptadas, 1);
      expect(lote.rechazadas, 1);
      final aceptada = lote.resultados.firstWhere(
        (r) => r.estado == VtpEstadoAparicion.aceptada,
      );
      // La variable quedó publicada con su valor.
      expect(aceptada.variables.single.clave, 'x');
      expect(aceptada.variables.single.valor.numero, 3);
    });

    test('una declaración que falla aísla la aparición entera', () {
      final regla = VtpReglaResultado(
        condicion: VtpBinaria(
          const VtpReferenciaVariable('x'),
          VtpOperador.igual,
          VtpConstante(VtpValor.entero(1)),
        ),
        declaraciones: <VtpDeclaracion>[
          VtpDeclaracion(
            'x',
            const VtpReferencia('B9'), // no existe: error aislado
          ),
        ],
      );
      final lote = regla.evaluar(<VtpContexto>[aparicion('34')]);
      expect(lote.errores, 1);
      expect(lote.resultados.single.variables, isEmpty);
    });

    test('compilar dos variables con el mismo nombre lanza error', () {
      expect(
        () => const VtpCompiladorVisual().compilarRegla(
          condicion: VtpBloqueConstante('c', VtpValor.logico(true)),
          declaraciones: <VtpBloqueDeclaracion>[
            VtpBloqueDeclaracion('d1', 'x', VtpBloqueConstante('n1', VtpValor.entero(1))),
            VtpBloqueDeclaracion('d2', 'x', VtpBloqueConstante('n2', VtpValor.entero(2))),
          ],
        ),
        throwsA(isA<VtpError>()),
      );
    });
  });

  group('condiciones múltiples del documento', () {
    VtpNodoFormula comparacion(
      VtpDocumentoFormula documento,
      String ref,
      int valor,
    ) =>
        VtpNodoOperador(
          documento.crearId(),
          operador: VtpOperador.igual,
          izquierda: VtpNodoReferencia(documento.crearId(), ref),
          derecha: VtpNodoNumero(documento.crearId(), valor),
        );

    test('el análisis avisa sin condiciones y acepta varias', () {
      final documento = VtpDocumentoFormula();
      expect(
        documento.analizar().single.mensaje,
        contains('Falta la condición del filtro'),
      );
      documento.condiciones
        ..add(comparacion(documento, 'A1', 3))
        ..add(comparacion(documento, 'C1', 5));
      documento.conectores.add(VtpOperador.y);
      expect(documento.analizar(), isEmpty);
    });

    test('la condición única se sigue leyendo como compatibilidad', () {
      final documento = VtpDocumentoFormula();
      final nodo = comparacion(documento, 'A1', 3);
      documento.condicion = nodo;
      expect(documento.condicion, same(nodo));
      expect(documento.condiciones, hasLength(1));
      documento.condicion = null;
      expect(documento.condiciones, isEmpty);
    });

    test('varias filas se combinan con los conectores al compilar', () {
      final documento = VtpDocumentoFormula();
      final fila1 = comparacion(documento, 'A1', 3);
      final fila2 = comparacion(documento, 'C1', 5);
      documento.condiciones..add(fila1)..add(fila2);
      documento.conectores.add(VtpOperador.o);
      final compilada = documento.compilar();
      final condicion = compilada.condicion as VtpBloqueBinario;
      expect(condicion.operador, VtpOperador.o);
      expect(condicion.izquierda, isA<VtpBloqueBinario>());
      // La resumen las une con el conector.
      expect(documento.resumen, contains('o'));
      expect(documento.resumen, contains('A1'));
    });

    test('serializa declaraciones, filas y conectores de ida y vuelta', () {
      final documento = VtpDocumentoFormula();
      documento.declaraciones.add(
        VtpDeclaracionFormula(
          documento.crearId(),
          'x',
          VtpNodoReferencia(documento.crearId(), 'A1.1'),
        ),
      );
      documento.condiciones
        ..add(comparacion(documento, 'A1', 3))
        ..add(comparacion(documento, 'C1', 5));
      documento.conectores.add(VtpOperador.y);
      final json = documento.aJson();
      final leido = VtpDocumentoFormula.desdeJson(
        Map<String, dynamic>.from(json),
      );
      expect(leido.declaraciones.single.nombre, 'x');
      expect(leido.condiciones, hasLength(2));
      expect(leido.conectores, <VtpOperador>[VtpOperador.y]);
      expect(leido.resumenDeclaraciones, startsWith('x ='));
    });

    test('el formato anterior con condición única se sigue abriendo', () {
      final documento = VtpDocumentoFormula();
      final nodo = comparacion(documento, 'A1', 3);
      documento.condicion = nodo;
      final jsonAntiguo = <String, dynamic>{
        'version': 2,
        'filas': 2,
        'seleccion': <String>['A1'],
        'condicion': nodo.aJson(),
        'acciones': <dynamic>[],
        'borradores': <dynamic>[],
      };
      final leido = VtpDocumentoFormula.desdeJson(jsonAntiguo);
      expect(leido.condiciones, hasLength(1));
      expect(leido.seleccionRejilla, contains('A1'));
    });

    test('las variables sin declarar son error de análisis', () {
      final documento = VtpDocumentoFormula();
      documento.condiciones.add(
        VtpNodoOperador(
          'id-v',
          operador: VtpOperador.igual,
          izquierda: VtpNodoVariable('id-var', 'x'),
          derecha: VtpNodoNumero('id-n', 1),
        ),
      );
      final errores = documento
          .analizar()
          .where((h) => h.esError)
          .toList(growable: false);
      expect(errores, isNotEmpty);
      expect(errores.first.mensaje, contains('no está declarada'));
    });

    test('declarar y no usar la variable es un aviso', () {
      final documento = VtpDocumentoFormula();
      documento.declaraciones.add(
        VtpDeclaracionFormula(
          documento.crearId(),
          'x',
          VtpNodoNumero(documento.crearId(), 1),
        ),
      );
      documento.condiciones.add(comparacion(documento, 'A1', 3));
      final avisos = documento
          .analizar()
          .where((h) => !h.esError)
          .toList(growable: false);
      expect(avisos, isNotEmpty);
      expect(avisos.any((a) => a.mensaje.contains('nadie la usa')), isTrue);
    });
  });

  group('casillas usadas por la fórmula', () {
    test('recoge declaraciones, condiciones y acciones sin repetir', () {
      final documento = VtpDocumentoFormula();
      documento.declaraciones.add(
        VtpDeclaracionFormula(
          documento.crearId(),
          'x',
          VtpNodoReferencia(documento.crearId(), 'A1.1'),
        ),
      );
      documento.condiciones.add(
        VtpNodoOperador(
          documento.crearId(),
          operador: VtpOperador.igual,
          izquierda: VtpNodoReferencia(documento.crearId(), 'C1'),
          derecha: VtpNodoReferencia(documento.crearId(), 'C1.2'),
        ),
      );
      documento.acciones.add(
        VtpAccionMarcarFormula(documento.crearId(), 'E1'),
      );
      expect(documento.celdasUsadas(), <String>['A1', 'C1', 'E1']);
    });

    test('sin referencias la lista queda vacía', () {
      final documento = VtpDocumentoFormula();
      documento.condiciones.add(
        VtpNodoOperador(
          documento.crearId(),
          operador: VtpOperador.igual,
          izquierda: VtpNodoNumero(documento.crearId(), 1),
          derecha: VtpNodoNumero(documento.crearId(), 1),
        ),
      );
      expect(documento.celdasUsadas(), isEmpty);
    });
  });
}
