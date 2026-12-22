import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/vtp_blocks.dart';
import 'package:vtablasppl/logic/vtp_formula_model.dart';
import 'package:vtablasppl/logic/vtp_language.dart';

void main() {
  VtpDocumentoFormula documentoConComparacion() {
    final documento = VtpDocumentoFormula();
    final referencia = VtpNodoReferencia(documento.crearId(), 'A2');
    final numero = VtpNodoNumero(documento.crearId(), 10);
    documento.condicion = VtpNodoOperador(
      documento.crearId(),
      operador: VtpOperador.mayorIgual,
      izquierda: referencia,
      derecha: numero,
    );
    return documento;
  }

  group('serialización', () {
    test('ida y vuelta JSON conserva estructura y rejilla', () {
      final documento = documentoConComparacion();
      documento.acciones.add(VtpAccionMarcarFormula(documento.crearId(), 'A1'));
      documento.acciones.add(
        VtpAccionCalcularFormula(
          documento.crearId(),
          'total',
          VtpNodoNumero(documento.crearId(), 7),
        ),
      );
      documento.borradores.add(VtpNodoIndice(documento.crearId()));
      documento.filasRejilla = 5;
      documento.seleccionRejilla.addAll(<String>{'A1', 'B2'});

      final copia = VtpDocumentoFormula.desdeJson(
        Map<String, dynamic>.from(documento.aJson()),
      );

      final operador = copia.condicion as VtpNodoOperador;
      expect(operador.operador, VtpOperador.mayorIgual);
      expect((operador.izquierda as VtpNodoReferencia).referencia, 'A2');
      expect((operador.derecha as VtpNodoNumero).valor, 10);
      expect(copia.acciones, hasLength(2));
      expect((copia.acciones.first as VtpAccionMarcarFormula).referencia, 'A1');
      final calcular = copia.acciones.last as VtpAccionCalcularFormula;
      expect(calcular.clave, 'total');
      expect(calcular.expresion, isA<VtpNodoNumero>());
      expect(copia.borradores.single, isA<VtpNodoIndice>());
      expect(copia.filasRejilla, 5);
      expect(copia.seleccionRejilla, <String>{'A1', 'B2'});

      // Las identidades nuevas no choca con las cargadas.
      copia.condicion!.extraerNodo(
        (operador.izquierda as VtpNodoReferencia).id,
      );
      final nueva = VtpNodoReferencia(copia.crearId(), 'B1');
      copia.condicion = VtpNodoOperador(
        copia.crearId(),
        operador: VtpOperador.mayor,
        izquierda: nueva,
        derecha: operador.derecha,
      );
      expect(
        () => VtpDocumentoFormula.desdeJson(
          Map<String, dynamic>.from(copia.aJson()),
        ),
        returnsNormally,
      );
    });

    test('desdeJson rechaza versiones y estructuras no válidas', () {
      expect(
        () => VtpDocumentoFormula.desdeJson(<String, dynamic>{'version': 3}),
        throwsFormatException,
      );
      expect(
        () => VtpDocumentoFormula.desdeJson(<String, dynamic>{
          'version': 2,
          'filas': 0,
          'seleccion': <String>[],
          'acciones': <dynamic>[],
          'borradores': <dynamic>[],
        }),
        throwsFormatException,
      );
      expect(
        () => VtpDocumentoFormula.desdeJson(<String, dynamic>{
          'version': 2,
          'filas': 2,
          'seleccion': <String>['Z9'],
          'acciones': <dynamic>[],
          'borradores': <dynamic>[],
        }),
        throwsFormatException,
      );
    });

    test('desdeJson rechaza identidades duplicadas', () {
      expect(
        () => VtpDocumentoFormula.desdeJson(<String, dynamic>{
          'version': 2,
          'filas': 2,
          'seleccion': <String>[],
          'condicion': <String, dynamic>{
            'tipo': 'numero',
            'id': 'n1',
            'valor': 3,
          },
          'acciones': <dynamic>[
            <String, dynamic>{
              'tipo': 'calcular',
              'id': 'n1',
              'clave': 'total',
              'expresion': null,
            },
          ],
          'borradores': <dynamic>[],
        }),
        throwsFormatException,
      );
    });

    test('desdeJson respeta los límites de profundidad y tamaño', () {
      VtpNodoFormula anidado = VtpNodoNumero('n0', 1);
      for (var i = 1; i <= 70; i++) {
        anidado = VtpNodoOperador(
          'n$i',
          operador: VtpOperador.sumar,
          izquierda: anidado,
          derecha: VtpNodoNumero('n${i + 100}', 1),
        );
      }
      expect(
        () => VtpDocumentoFormula.desdeJson(<String, dynamic>{
          'version': 2,
          'filas': 2,
          'seleccion': <String>[],
          'condicion': anidado.aJson(),
          'acciones': <dynamic>[],
          'borradores': <dynamic>[],
        }),
        throwsFormatException,
      );

      final numeros = <dynamic>[
        for (var i = 0; i <= kVtpNodosMaximo; i++)
          <String, dynamic>{'tipo': 'numero', 'id': 'n$i', 'valor': 1},
      ];
      expect(
        () => VtpDocumentoFormula.desdeJson(<String, dynamic>{
          'version': 2,
          'filas': 2,
          'seleccion': <String>[],
          'condicion': null,
          'acciones': <dynamic>[],
          'borradores': numeros,
        }),
        throwsFormatException,
      );
    });
  });

  group('migración del formato anterior', () {
    test('convierte la secuencia infija con precedencia', () {
      final documento = VtpDocumentoFormula.desdeLegado(<String, dynamic>{
        'cantidadFilas': 3,
        'casillaSeleccionada': 'B2',
        'bloques': <dynamic>[
          <String, dynamic>{
            'id': 'b1',
            'tipo': 'referencia',
            'nombre': 'Referencia',
            'parametro': 'A2',
          },
          <String, dynamic>{
            'id': 'b2',
            'tipo': 'comparacion',
            'nombre': 'Comparación',
            'parametro': '>=',
          },
          <String, dynamic>{
            'id': 'b3',
            'tipo': 'numero',
            'nombre': 'Número',
            'parametro': '10',
          },
          <String, dynamic>{
            'id': 'b4',
            'tipo': 'operacion',
            'nombre': 'Operación',
            'parametro': '+',
          },
          <String, dynamic>{
            'id': 'b5',
            'tipo': 'numero',
            'nombre': 'Número',
            'parametro': '2',
          },
          <String, dynamic>{
            'id': 'b6',
            'tipo': 'marcar',
            'nombre': 'Marcar casilla',
            'parametro': 'A1',
          },
        ],
      });

      expect(documento.filasRejilla, 3);
      expect(documento.seleccionRejilla, <String>{'B2'});
      final raiz = documento.condicion as VtpNodoOperador;
      expect(raiz.operador, VtpOperador.mayorIgual);
      expect((raiz.izquierda as VtpNodoReferencia).referencia, 'A2');
      final suma = raiz.derecha as VtpNodoOperador;
      expect(suma.operador, VtpOperador.sumar);
      expect((suma.izquierda as VtpNodoNumero).valor, 10);
      expect(documento.acciones, hasLength(1));
      expect(
        (documento.acciones.single as VtpAccionMarcarFormula).referencia,
        'A1',
      );
    });

    test('convierte funciones, SI y Repetir anidados', () {
      final documento = VtpDocumentoFormula.desdeLegado(<String, dynamic>{
        'cantidadFilas': 2,
        'casillaSeleccionada': null,
        'bloques': <dynamic>[
          <String, dynamic>{
            'id': 'b1',
            'tipo': 'funcion',
            'nombre': 'Función',
            'parametro': 'decena',
          },
          <String, dynamic>{
            'id': 'b2',
            'tipo': 'referencia',
            'nombre': 'Referencia',
            'parametro': 'A2',
          },
          <String, dynamic>{
            'id': 'b3',
            'tipo': 'comparacion',
            'nombre': 'Comparación',
            'parametro': '=',
          },
          <String, dynamic>{
            'id': 'b4',
            'tipo': 'condicion',
            'nombre': 'Condición SI',
            'parametro': 'condición lógica',
            'condicion': <dynamic>[
              <String, dynamic>{
                'id': 'b5',
                'tipo': 'referencia',
                'nombre': 'Referencia',
                'parametro': 'B3',
              },
              <String, dynamic>{
                'id': 'b6',
                'tipo': 'comparacion',
                'nombre': 'Comparación',
                'parametro': '>',
              },
              <String, dynamic>{
                'id': 'b7',
                'tipo': 'numero',
                'nombre': 'Número',
                'parametro': '5',
              },
            ],
            'siVerdadero': <dynamic>[
              <String, dynamic>{
                'id': 'b8',
                'tipo': 'numero',
                'nombre': 'Número',
                'parametro': '1',
              },
            ],
            'siFalso': <dynamic>[
              <String, dynamic>{
                'id': 'b9',
                'tipo': 'numero',
                'nombre': 'Número',
                'parametro': '0',
              },
            ],
          },
          <String, dynamic>{
            'id': 'b10',
            'tipo': 'calcular',
            'nombre': 'Calcular valor',
            'parametro': 'total',
            'expresion': <dynamic>[
              <String, dynamic>{
                'id': 'b11',
                'tipo': 'repetir',
                'nombre': 'Repetir',
                'parametro': '3',
                'expresion': <dynamic>[
                  <String, dynamic>{
                    'id': 'b12',
                    'tipo': 'indice',
                    'nombre': 'Índice de repetición',
                    'parametro': '',
                  },
                ],
              },
            ],
          },
        ],
      });

      final raiz = documento.condicion as VtpNodoOperador;
      expect(raiz.operador, VtpOperador.igual);
      final decena = raiz.izquierda as VtpNodoFuncion;
      expect(decena.funcion, VtpFuncion.decena);
      final si = raiz.derecha as VtpNodoSi;
      expect(si.condicion, isA<VtpNodoOperador>());
      expect((si.entonces as VtpNodoNumero).valor, 1);

      final calcular = documento.acciones.single as VtpAccionCalcularFormula;
      expect(calcular.clave, 'total');
      final repetir = calcular.expresion as VtpNodoRepetir;
      expect(repetir.veces, 3);
      expect(repetir.cuerpo, isA<VtpNodoIndice>());
    });

    test('lanza cuando la secuencia anterior no se puede convertir', () {
      expect(
        () => VtpDocumentoFormula.desdeLegado(<String, dynamic>{
          'cantidadFilas': 2,
          'casillaSeleccionada': null,
          'bloques': <dynamic>[
            <String, dynamic>{
              'id': 'b1',
              'tipo': 'referencia',
              'nombre': 'Referencia',
              'parametro': 'A2',
            },
            <String, dynamic>{
              'id': 'b2',
              'tipo': 'numero',
              'nombre': 'Número',
              'parametro': '5',
            },
          ],
        }),
        throwsFormatException,
      );
    });
  });

  group('análisis estático', () {
    test('documento vacío reclama la condición', () {
      final hallazgos = VtpDocumentoFormula().analizar();
      expect(hallazgos.single.esError, isTrue);
      expect(hallazgos.single.mensaje, contains('Falta la condición'));
    });

    test('operador con huecos vacíos es un error', () {
      final documento = VtpDocumentoFormula();
      documento.condicion = VtpNodoOperador(
        documento.crearId(),
        operador: VtpOperador.mayor,
        izquierda: null,
        derecha: VtpNodoNumero(documento.crearId(), 1),
      );
      final hallazgos = documento.analizar();
      expect(hallazgos.single.esError, isTrue);
      expect(hallazgos.single.mensaje, contains('hueco sin llenar'));
    });

    test('índice fuera de un Repetir es un aviso, no un error', () {
      final documento = VtpDocumentoFormula();
      documento.condicion = VtpNodoOperador(
        documento.crearId(),
        operador: VtpOperador.igual,
        izquierda: VtpNodoIndice(documento.crearId()),
        derecha: VtpNodoNumero(documento.crearId(), 1),
      );
      final hallazgos = documento.analizar();
      expect(hallazgos, hasLength(1));
      expect(hallazgos.single.esError, isFalse);
    });

    test('claves de Calcular repetidas y bandeja con bloques', () {
      final documento = VtpDocumentoFormula();
      documento.condicion = VtpNodoIndice(documento.crearId());
      documento.acciones.add(
        VtpAccionCalcularFormula(
          documento.crearId(),
          'total',
          VtpNodoNumero(documento.crearId(), 1),
        ),
      );
      documento.acciones.add(
        VtpAccionCalcularFormula(
          documento.crearId(),
          'total',
          VtpNodoNumero(documento.crearId(), 2),
        ),
      );
      documento.borradores.add(VtpNodoNumero(documento.crearId(), 9));

      final errores = documento.analizar().where((h) => h.esError).toList();
      final avisos = documento.analizar().where((h) => !h.esError).toList();
      expect(
        errores.map((h) => h.mensaje).join(' '),
        contains('dos acciones Calcular'),
      );
      expect(avisos.map((h) => h.mensaje).join(' '), contains('bandeja'));
    });
  });

  group('compilación', () {
    test('produce los bloques visuales equivalentes', () {
      final documento = documentoConComparacion();
      documento.acciones.add(
        VtpAccionCalcularFormula(
          documento.crearId(),
          'total',
          VtpNodoNumero(documento.crearId(), 4),
        ),
      );

      final compilada = documento.compilar();
      final binaria = compilada.condicion as VtpBloqueBinario;
      expect(binaria.operador, VtpOperador.mayorIgual);
      expect(binaria.izquierda, isA<VtpBloqueReferencia>());
      expect(compilada.acciones.single, isA<VtpBloqueAccionCalcular>());
      final calculo = compilada.acciones.single as VtpBloqueAccionCalcular;
      expect(calculo.clave, 'total');
      expect(calculo.expresion, isA<VtpBloqueConstante>());
    });

    test('lanza sin condición o con huecos vacíos', () {
      expect(VtpDocumentoFormula().compilar, throwsFormatException);

      final documento = documentoConComparacion();
      (documento.condicion as VtpNodoOperador).izquierda = null;
      expect(documento.compilar, throwsFormatException);
    });
  });

  group('edición del árbol', () {
    test('extraerPorId desengancha nodos anidados', () {
      final documento = documentoConComparacion();
      final referencia = (documento.condicion as VtpNodoOperador).izquierda!;

      final extraido = documento.extraerPorId(referencia.id);

      expect(extraido, same(referencia));
      expect((documento.condicion as VtpNodoOperador).izquierda, isNull);
      expect(documento.buscarNodo(referencia.id), isNull);
    });

    test('extraerPorId saca la condición raíz y los borradores', () {
      final documento = documentoConComparacion();
      final condicion = documento.condicion!;
      expect(documento.extraerPorId(condicion.id), same(condicion));
      expect(documento.condicion, isNull);

      final borrador = VtpNodoNumero(documento.crearId(), 2);
      documento.borradores.add(borrador);
      expect(documento.extraerPorId(borrador.id), same(borrador));
      expect(documento.borradores, isEmpty);
    });

    test('extraerAccion saca solo la acción pedida', () {
      final documento = VtpDocumentoFormula();
      final primera = VtpAccionMarcarFormula(documento.crearId(), 'A1');
      final segunda = VtpAccionMarcarFormula(documento.crearId(), 'B2');
      documento.acciones.addAll(<VtpAccionFormula>[primera, segunda]);

      expect(documento.extraerAccion(primera.id), same(primera));
      expect(documento.acciones, <VtpAccionFormula>[segunda]);
    });

    test('contar y buscar recorren el árbol', () {
      final documento = documentoConComparacion();
      expect(vtpContarNodos(documento.condicion), 3);
      expect(documento.cantidadNodos, 3);
      final numero = (documento.condicion as VtpNodoOperador).derecha!;
      expect(vtpBuscarNodo(documento.condicion, numero.id), same(numero));
    });
  });
}

extension on VtpNodoFormula {
  /// Helper de prueba: extrae un descendiente (cubre el método interno).
  VtpNodoFormula? extraerNodo(String id) {
    for (final hijo in hijos) {
      if (hijo.id == id) {
        anularHijo(hijo);
        return hijo;
      }
      final extraido = hijo.extraerNodo(id);
      if (extraido != null) return extraido;
    }
    return null;
  }
}
