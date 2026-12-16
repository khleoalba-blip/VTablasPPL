import 'package:flutter/material.dart';
import '../logic/vtp_formula_repository.dart';
import '../logic/vtp_blocks.dart';
import '../logic/vtp_language.dart';
import '../logic/vtp_service.dart';

/// Editor visual independiente del Laboratorio de análisis habitual.
class LaboratorioFormulasPage extends StatefulWidget {
  const LaboratorioFormulasPage({super.key, this.ejecutar, this.repositorio});

  /// Ejecuta la fórmula compilada sobre apariciones reales, si se proporciona.
  final VtpRepositorioFormulas? repositorio;

  final VtpEjecucionVisual Function(
    VtpBloqueVisual condicion,
    List<VtpBloqueAccion> acciones,
  )? ejecutar;

  @override
  State<LaboratorioFormulasPage> createState() => _LaboratorioFormulasPageState();
}

class _LaboratorioFormulasPageState extends State<LaboratorioFormulasPage> {
  int _cantidadFilas = 2;
  String? _casillaSeleccionada;
  final List<_BloqueEditor> _bloques = <_BloqueEditor>[];
  int _siguienteId = 1;
  String? _estadoValidacion;
  bool? _formulaCompilada;
  late final VtpRepositorioFormulas _repositorio = widget.repositorio ?? VtpRepositorioFormulas();
  String _nombreFormula = 'Nueva fórmula';

  static const _paleta = <(String, IconData, String)>[
    ('Referencia', Icons.grid_view, 'referencia'),
    ('Número', Icons.pin, 'numero'),
    ('Operación', Icons.calculate_outlined, 'operacion'),
    ('Comparación', Icons.compare_arrows, 'comparacion'),
    ('Función', Icons.functions, 'funcion'),
    ('Dato contexto', Icons.event_note_outlined, 'campo'),
    ('Condición SI', Icons.account_tree_outlined, 'condicion'),
    ('Marcar casilla', Icons.flag_outlined, 'marcar'),
    ('Calcular valor', Icons.output, 'calcular'),
  ];

  void _agregar(String tipo, String nombre) {
    setState(() {
      _bloques.add(_BloqueEditor(
        'b${_siguienteId++}',
        tipo,
        nombre,
        parametro: _parametroInicial(tipo),
      ));
    });
  }

  String _parametroInicial(String tipo) {
    switch (tipo) {
      case 'referencia':
      case 'marcar':
        return _casillaSeleccionada ?? 'A1';
      case 'numero':
        return '1';
      case 'operacion':
        return '+';
      case 'comparacion':
        return '>=';
      case 'funcion':
        return 'decena';
      case 'campo':
        return 'fecha';
      case 'condicion':
        return 'condición lógica';
      case 'calcular':
        return 'resultado';
      default:
        return '';
    }
  }

  Future<void> _editarBloque(_BloqueEditor bloque) async {
    final nuevoValor = await showDialog<String>(
      context: context,
      builder: (_) => _DialogoParametro(
        titulo: 'Editar ${bloque.nombre}',
        etiqueta: _etiquetaParametro(bloque.tipo),
        valorInicial: bloque.parametro,
      ),
    );
    if (nuevoValor == null || nuevoValor.isEmpty || !mounted) return;
    setState(() => bloque.parametro = nuevoValor);
  }

  String _etiquetaParametro(String tipo) {
    switch (tipo) {
      case 'referencia':
      case 'marcar':
        return 'Casilla (ej. A2)';
      case 'numero':
        return 'Valor numérico';
      case 'operacion':
        return 'Operador (+, -, ×, ÷, %)';
      case 'comparacion':
        return 'Comparador (>=, <=, ==, !=)';
      case 'funcion':
        return 'Función VTP (numérica o calendario)';
      case 'campo':
        return 'Dato de contexto (fecha, turno, posicion)';
      case 'calcular':
        return 'Nombre del resultado';
      default:
        return 'Parámetro';
    }
  }

  void _agregarABranch(
    _BloqueEditor padre,
    String rama,
    String tipo,
    String nombre,
  ) {
    final destino = switch (rama) {
      'condicion' => padre.condicion,
      'siVerdadero' => padre.siVerdadero,
      _ => padre.siFalso,
    };
    setState(() {
      destino.add(_BloqueEditor(
        'b${_siguienteId++}',
        tipo,
        nombre,
        parametro: _parametroInicial(tipo),
      ));
    });
  }

  Widget _editorRama(_BloqueEditor padre, String rama, String titulo) {
    final bloques = switch (rama) {
      'condicion' => padre.condicion,
      'siVerdadero' => padre.siVerdadero,
      _ => padre.siFalso,
    };
    const tipos = <(String, String)>[
      ('Referencia', 'referencia'),
      ('Número', 'numero'),
      ('Operación', 'operacion'),
      ('Comparación', 'comparacion'),
      ('Función', 'funcion'),
      ('Dato contexto', 'campo'),
    ];
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
          const SizedBox(height: 5),
          if (bloques.isEmpty)
            const Text('Añade bloques para completar esta rama.', style: TextStyle(fontSize: 11, color: Color(0xFF64748B)))
          else
            Wrap(
              spacing: 5,
              runSpacing: 5,
              children: [
                for (final bloque in bloques)
                  InputChip(
                    key: ValueKey('rama-${padre.id}-${rama}-${bloque.id}'),
                    label: Text('${bloque.nombre}: ${bloque.parametro}'),
                    onPressed: () => _editarBloque(bloque),
                    onDeleted: () => setState(() => bloques.remove(bloque)),
                  ),
              ],
            ),
          const SizedBox(height: 5),
          Wrap(
            spacing: 5,
            runSpacing: 2,
            children: [
              for (final tipo in tipos)
                ActionChip(
                  key: ValueKey('agregar-rama-${padre.id}-${rama}-${tipo.$2}'),
                  visualDensity: VisualDensity.compact,
                  label: Text('+ ${tipo.$1}', style: const TextStyle(fontSize: 10)),
                  onPressed: () => _agregarABranch(padre, rama, tipo.$2, tipo.$1),
                ),
            ],
          ),
        ],
      ),
    );
  }



  Map<String, dynamic> _contenidoFormula() => {
    'cantidadFilas': _cantidadFilas,
    'casillaSeleccionada': _casillaSeleccionada,
    'bloques': _bloques.map((bloque) => bloque.toJson()).toList(growable: false),
  };

  Future<void> _guardarFormula() async {
    final controlador = TextEditingController(text: _nombreFormula == 'Nueva fórmula' ? '' : _nombreFormula);
    final nombre = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Guardar fórmula VTP'),
        content: TextField(
          key: const ValueKey('nombre-formula-input'),
          controller: controlador,
          autofocus: true,
          maxLength: 80,
          decoration: const InputDecoration(labelText: 'Nombre de la fórmula'),
          onSubmitted: (value) => Navigator.of(dialogContext).pop(value.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Cancelar')),
          FilledButton(
            key: const ValueKey('confirmar-guardar-formula'),
            onPressed: () => Navigator.of(dialogContext).pop(controlador.text.trim()),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    controlador.dispose();
    if (nombre == null || nombre.trim().isEmpty || !mounted) return;
    try {
      await _repositorio.guardar(nombre: nombre, contenido: _contenidoFormula());
      if (!mounted) return;
      setState(() => _nombreFormula = nombre.trim());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Fórmula "$nombre" guardada.')),
      );
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo guardar: $error')),
      );
    }
  }

  Future<void> _cargarFormula() async {
    try {
      final formulas = await _repositorio.listar();
      if (!mounted) return;
      if (formulas.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Todavía no hay fórmulas guardadas.')),
        );
        return;
      }
      final elegida = await showDialog<VtpFormulaGuardada>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Abrir fórmula VTP'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final formula in formulas)
                  ListTile(
                    key: ValueKey('formula-guardada-${formula.nombre}'),
                    leading: const Icon(Icons.functions),
                    title: Text(formula.nombre),
                    subtitle: Text('Actualizada: ${formula.actualizada.toLocal()}'),
                    onTap: () => Navigator.of(dialogContext).pop(formula),
                  ),
              ],
            ),
          ),
          actions: [TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Cancelar'))],
        ),
      );
      if (elegida == null || !mounted) return;
      final contenido = elegida.contenido;
      final filas = contenido['cantidadFilas'];
      final seleccion = contenido['casillaSeleccionada'];
      final bloques = contenido['bloques'];
      if (filas is! int || filas < 1 || filas > 1000 ||
          (seleccion != null && seleccion is! String) || bloques is! List) {
        throw const FormatException('La fórmula guardada contiene una estructura no válida.');
      }
      final restaurados = bloques.map((item) {
        if (item is! Map) throw const FormatException('Bloque guardado no válido.');
        return _BloqueEditor.fromJson(Map<String, dynamic>.from(item));
      }).toList(growable: true);
      setState(() {
        _cantidadFilas = filas;
        _casillaSeleccionada = seleccion as String?;
        _bloques
          ..clear()
          ..addAll(restaurados);
        _siguienteId = _maximoId(_bloques) + 1;
        _nombreFormula = elegida.nombre;
        _estadoValidacion = null;
        _formulaCompilada = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Fórmula "${elegida.nombre}" cargada.')),
      );
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo abrir la fórmula: $error')),
      );
    }
  }

  int _maximoId(List<_BloqueEditor> bloques) {
    var maximo = 0;
    for (final bloque in bloques) {
      final numero = int.tryParse(bloque.id.replaceFirst(RegExp(r'^b'), '')) ?? 0;
      if (numero > maximo) maximo = numero;
      maximo = maximo > _maximoId(bloque.condicion) ? maximo : _maximoId(bloque.condicion);
      maximo = maximo > _maximoId(bloque.siVerdadero) ? maximo : _maximoId(bloque.siVerdadero);
      maximo = maximo > _maximoId(bloque.siFalso) ? maximo : _maximoId(bloque.siFalso);
    }
    return maximo;
  }

  void _validarFormula() {
    try {
      final expresion = _ParserBloquesVtp(_bloques).parse();
      final acciones = <VtpBloqueAccion>[];
      for (final bloque in _bloques) {
        if (bloque.tipo == 'marcar') {
          acciones.add(VtpBloqueAccionMarcar(bloque.id, bloque.parametro));
        } else if (bloque.tipo == 'calcular') {
          final calculo = _ParserBloquesVtp(
            _bloques,
            sufijoId: '-calc-${bloque.id}',
          ).parse();
          acciones.add(VtpBloqueAccionCalcular(
            bloque.id,
            bloque.parametro,
            calculo,
          ));
        }
      }
      if (widget.ejecutar == null) {
        const VtpCompiladorVisual().compilarRegla(
          condicion: expresion,
          acciones: acciones,
        );
      }
      final ejecucion = widget.ejecutar?.call(expresion, acciones);
      final estadisticas = ejecucion?.estadisticas;
      final detalleEstadisticas = estadisticas == null
          ? ''
          : estadisticas.calculos.values.map((dato) =>
              '${dato.clave}: suma ${dato.suma}, mín. ${dato.minimo}, '
              'máx. ${dato.maximo}, prom. ${dato.promedio}'
            ).join(' · ');
      setState(() {
        _formulaCompilada = true;
        _estadoValidacion = ejecucion == null
            ? 'Bloques compilados correctamente. La fórmula no se ejecutó.'
            : 'Ejecución completada: '
                '${ejecucion.resultados.aceptadas} aceptadas, '
                '${ejecucion.resultados.rechazadas} rechazadas y '
                '${ejecucion.resultados.errores} con error.'
                '${detalleEstadisticas.isEmpty ? '' : ' Estadísticas: $detalleEstadisticas.'}';
      });
    } on Object catch (error) {
      setState(() {
        _formulaCompilada = false;
        _estadoValidacion = error.toString().replaceFirst('FormatException: ', '');
      });
    }
  }

  void _seleccionarCasilla(String referencia) {
    setState(() => _casillaSeleccionada = referencia);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: <Widget>[
        const Text(
          'Diseña una fórmula con bloques tipados. No se ejecuta código escrito por el usuario.',
          style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: OutlinedButton.icon(
              key: const ValueKey('guardar-formula'),
              onPressed: _bloques.isEmpty ? null : _guardarFormula,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Guardar'),
            )),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton.icon(
              key: const ValueKey('cargar-formula'),
              onPressed: _cargarFormula,
              icon: const Icon(Icons.folder_open_outlined),
              label: const Text('Abrir guardada'),
            )),
          ],
        ),
        const SizedBox(height: 12),
        _seccion('Rejilla del patrón', Icons.grid_on, child: Column(
          children: [
            Row(children: [
              const SizedBox(width: 28),
              for (final columna in 'ABCDEFG'.split(''))
                Expanded(child: Center(child: Text(
                  columna,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ))),
            ]),
            for (var fila = 1; fila <= _cantidadFilas; fila++)
              Row(children: [
                SizedBox(
                  width: 28,
                  child: Text('$fila', style: const TextStyle(color: Color(0xFF64748B))),
                ),
                for (final columna in 'ABCDEFG'.split(''))
                  Expanded(child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: InkWell(
                      key: ValueKey('celda-$columna$fila'),
                      borderRadius: BorderRadius.circular(7),
                      onTap: () => _seleccionarCasilla('$columna$fila'),
                      child: Container(
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _casillaSeleccionada == '$columna$fila'
                              ? const Color(0xFFDBEAFE)
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(
                            color: _casillaSeleccionada == '$columna$fila'
                                ? const Color(0xFF2563EB)
                                : const Color(0xFFE2E8F0),
                            width: _casillaSeleccionada == '$columna$fila' ? 1.5 : 1,
                          ),
                        ),
                        child: Text(
                          _casillaSeleccionada == '$columna$fila' ? '$columna$fila' : '·',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: _casillaSeleccionada == '$columna$fila'
                                ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ),
                    ),
                  )),
              ]),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => setState(() => _cantidadFilas++),
                icon: const Icon(Icons.add, size: 17),
                label: const Text('Añadir fila'),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _casillaSeleccionada == null
                    ? 'Toca una casilla para seleccionarla.'
                    : 'Casilla seleccionada: $_casillaSeleccionada',
                key: const ValueKey('casilla-seleccionada'),
                style: const TextStyle(fontSize: 12, color: Color(0xFF2563EB), fontWeight: FontWeight.w600),
              ),
            ),
          ],
        )),
        const SizedBox(height: 12),
        _seccion('Mesa de bloques', Icons.extension_outlined, child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Toca un bloque para insertarlo. Mantén pulsado para reordenar la fórmula.',
              style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 7, runSpacing: 7, children: [
              for (final item in _paleta)
                ActionChip(
                  avatar: Icon(item.$2, size: 17),
                  label: Text(item.$1),
                  onPressed: () => _agregar(item.$3, item.$1),
                ),
            ]),
            const Divider(height: 22),
            if (_bloques.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Center(child: Text(
                  'La fórmula está vacía',
                  style: TextStyle(color: Color(0xFF94A3B8)),
                )),
              )
            else
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _bloques.length,
                onReorder: (oldIndex, newIndex) => setState(() {
                  if (newIndex > oldIndex) newIndex--;
                  final bloque = _bloques.removeAt(oldIndex);
                  _bloques.insert(newIndex, bloque);
                }),
                itemBuilder: (context, index) {
                  final bloque = _bloques[index];
                  return Column(
                    key: ValueKey(bloque.id),
                    children: [
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.drag_handle),
                        title: Text(
                          bloque.nombre,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${bloque.tipo} · ${bloque.parametro}',
                          key: ValueKey('parametro-${bloque.id}'),
                          style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Editar parámetros',
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              onPressed: () => _editarBloque(bloque),
                            ),
                            IconButton(
                              tooltip: 'Eliminar bloque',
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () => setState(() => _bloques.removeAt(index)),
                            ),
                          ],
                        ),
                      ),
                      if (bloque.tipo == 'condicion') ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Column(
                            children: [
                              _editorRama(bloque, 'condicion', 'CONDICIÓN (debe ser lógica)'),
                              _editorRama(bloque, 'siVerdadero', 'SI ES VERDADERO'),
                              _editorRama(bloque, 'siFalso', 'SI ES FALSO'),
                            ],
                          ),
                        ),
                        const Divider(height: 16),
                      ],
                    ],
                  );
                },
              ),
          ],
        )),
        const SizedBox(height: 12),

        _seccion('Validación VTP', Icons.fact_check_outlined, child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const ValueKey('validar-formula'),
                onPressed: _bloques.isEmpty ? null : _validarFormula,
                icon: const Icon(Icons.check_circle_outline),
                label: Text(widget.ejecutar == null ? 'Validar fórmula' : 'Validar y ejecutar'),
              ),
            ),
            if (_estadoValidacion != null) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    _formulaCompilada == true ? Icons.check_circle : Icons.error_outline,
                    size: 18,
                    color: _formulaCompilada == true
                        ? const Color(0xFF15803D)
                        : const Color(0xFFB91C1C),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      _estadoValidacion!,
                      key: const ValueKey('estado-validacion-formula'),
                      style: TextStyle(
                        fontSize: 12,
                        color: _formulaCompilada == true
                            ? const Color(0xFF166534)
                            : const Color(0xFF991B1B),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        )),
        const SizedBox(height: 12),
        _seccion('Vista previa', Icons.visibility_outlined, child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _bloques.isEmpty
                  ? 'Añade bloques para construir la fórmula.'
                  : _bloques.map((bloque) => '${bloque.nombre}(${bloque.parametro})').join('  →  '),
              style: const TextStyle(fontSize: 12, height: 1.5),
            ),
            const SizedBox(height: 8),
            Text(
              '${_bloques.length} bloques · $_cantidadFilas filas de patrón',
              style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
            ),
          ],
        )),
      ],
    );
  }

  Widget _seccion(String titulo, IconData icono, {required Widget child}) => Card(
    elevation: 0,
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(13),
      side: const BorderSide(color: Color(0xFFE2E8F0)),
    ),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icono, size: 18, color: const Color(0xFF475569)),
            const SizedBox(width: 8),
            Text(titulo, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 10),
          child,
        ],
      ),
    ),
  );
}

class _DialogoParametro extends StatefulWidget {
  const _DialogoParametro({
    required this.titulo,
    required this.etiqueta,
    required this.valorInicial,
  });

  final String titulo;
  final String etiqueta;
  final String valorInicial;

  @override
  State<_DialogoParametro> createState() => _DialogoParametroState();
}

class _DialogoParametroState extends State<_DialogoParametro> {
  late final TextEditingController _controlador;

  @override
  void initState() {
    super.initState();
    _controlador = TextEditingController(text: widget.valorInicial);
  }

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.titulo),
    content: TextField(
      key: const ValueKey('parametro-bloque'),
      controller: _controlador,
      autofocus: true,
      decoration: InputDecoration(
        labelText: widget.etiqueta,
        hintText: 'Escribe el parámetro',
        border: const OutlineInputBorder(),
      ),
      onSubmitted: (value) => Navigator.of(context).pop(value.trim()),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () => Navigator.of(context).pop(_controlador.text.trim()),
        child: const Text('Guardar'),
      ),
    ],
  );
}

class _BloqueEditor {
  _BloqueEditor(this.id, this.tipo, this.nombre, {required this.parametro})
      : condicion = <_BloqueEditor>[],
        siVerdadero = <_BloqueEditor>[],
        siFalso = <_BloqueEditor>[];

  factory _BloqueEditor.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final tipo = json['tipo'];
    final nombre = json['nombre'];
    final parametro = json['parametro'];
    if (id is! String || !RegExp(r'^b[1-9][0-9]*


/// Analizador de la secuencia visual. Convierte operandos y operadores
/// infijos en un árbol VTP respetando precedencia y asociatividad.
class _ParserBloquesVtp {
  _ParserBloquesVtp(
    List<_BloqueEditor> bloques, {
    this.sufijoId = '',
  }) : _tokens = bloques
      .where((bloque) => bloque.tipo != 'marcar' && bloque.tipo != 'calcular')
      .toList();

  final List<_BloqueEditor> _tokens;
  final String sufijoId;
  int _indice = 0;

  VtpBloqueVisual parse() {
    if (_tokens.isEmpty) {
      throw const FormatException('Añade una referencia o un número.');
    }
    final resultado = _expresion(0);
    if (_indice != _tokens.length) {
      throw FormatException(
        'Bloque inesperado: ${_tokens[_indice].nombre}. Revisa el orden.',
      );
    }
    return resultado;
  }

  VtpBloqueVisual _expresion(int precedenciaMinima) {
    var izquierda = _primario();
    while (_indice < _tokens.length) {
      final operador = _tokens[_indice];
      if (operador.tipo != 'operacion' && operador.tipo != 'comparacion') {
        break;
      }
      final info = _leerOperador(operador.parametro);
      if (info.$2 < precedenciaMinima) break;
      _indice++;
      if (_indice >= _tokens.length) {
        throw FormatException('Falta un valor después de "${operador.parametro}".');
      }
      final derecha = _expresion(info.$2 + 1);
      izquierda = VtpBloqueBinario(
        '${operador.id}$sufijoId',
        izquierda: izquierda,
        operador: info.$1,
        derecha: derecha,
      );
    }
    return izquierda;
  }

  VtpBloqueVisual _primario() {
    if (_indice >= _tokens.length) {
      throw const FormatException('Falta un valor en la fórmula.');
    }
    final bloque = _tokens[_indice++];
    final id = '${bloque.id}$sufijoId';
    if (bloque.tipo == 'funcion') {
      final funcion = _leerFuncion(bloque.parametro);
      if (_indice >= _tokens.length) {
        throw FormatException('La función "${bloque.parametro}" necesita un argumento.');
      }
      return VtpBloqueFuncion(id, funcion, _primario());
    }
    if (bloque.tipo == 'condicion') {
      if (bloque.condicion.isEmpty ||
          bloque.siVerdadero.isEmpty ||
          bloque.siFalso.isEmpty) {
        throw const FormatException(
          'El bloque SI necesita una condición, una rama SI y una rama SI NO.',
        );
      }
      return VtpBloqueCondicional(
        id,
        condicion: _ParserBloquesVtp(
          bloque.condicion,
          sufijoId: sufijoId,
        ).parse(),
        siVerdadero: _ParserBloquesVtp(
          bloque.siVerdadero,
          sufijoId: sufijoId,
        ).parse(),
        siFalso: _ParserBloquesVtp(
          bloque.siFalso,
          sufijoId: sufijoId,
        ).parse(),
      );
    }
    if (bloque.tipo == 'referencia') {
      return VtpBloqueReferencia(id, bloque.parametro);
    }
    if (bloque.tipo == 'campo') {
      final campo = switch (bloque.parametro.trim().toLowerCase()) {
        'fecha' => VtpCampoContexto.fecha,
        'turno' => VtpCampoContexto.turno,
        'posicion' || 'posición' => VtpCampoContexto.posicion,
        _ => throw FormatException(
          'Dato de contexto no reconocido: "${bloque.parametro}".',
        ),
      };
      return VtpBloqueCampo(id, campo);
    }
    if (bloque.tipo == 'numero') {
      final numero = num.tryParse(bloque.parametro);
      if (numero == null || !numero.isFinite) {
        throw FormatException('" ${bloque.parametro} " no es un número válido.');
      }
      final valor = numero is int
          ? VtpValor.entero(numero)
          : VtpValor.decimal(numero);
      return VtpBloqueConstante(id, valor);
    }
    throw FormatException(
      'El bloque "${bloque.nombre}" no puede usarse como operando.',
    );
  }

  (VtpOperador, int) _leerOperador(String texto) {
    switch (texto.trim().toLowerCase()) {
      case '+': return (VtpOperador.sumar, 4);
      case '-': return (VtpOperador.restar, 4);
      case '*':
      case 'x':
      case '×': return (VtpOperador.multiplicar, 5);
      case '/':
      case '÷': return (VtpOperador.dividir, 5);
      case '%': return (VtpOperador.modulo, 5);
      case '>': return (VtpOperador.mayor, 3);
      case '<': return (VtpOperador.menor, 3);
      case '>=': return (VtpOperador.mayorIgual, 3);
      case '<=': return (VtpOperador.menorIgual, 3);
      case '=':
      case '==': return (VtpOperador.igual, 3);
      case '!=':
      case '<>': return (VtpOperador.distinto, 3);
      case 'y':
      case '&&': return (VtpOperador.y, 2);
      case 'o':
      case '||': return (VtpOperador.o, 1);
      default:
        throw FormatException('Operador no reconocido: "$texto".');
    }
  }

  VtpFuncion _leerFuncion(String texto) {
    switch (texto.trim().toLowerCase()) {
      case 'decena': return VtpFuncion.decena;
      case 'terminal': return VtpFuncion.terminal;
      case 'esdigito':
      case 'es dígito': return VtpFuncion.esDigito;
      case 'espareja':
      case 'es pareja': return VtpFuncion.esPareja;
      case 'espar':
      case 'es par': return VtpFuncion.esPar;
      case 'esimpar':
      case 'es impar': return VtpFuncion.esImpar;
      case 'sumacifras':
      case 'suma cifras': return VtpFuncion.sumaCifras;
      case 'diasemana':
      case 'día semana':
      case 'dia semana': return VtpFuncion.diaSemana;
      case 'diames':
      case 'día mes':
      case 'dia mes': return VtpFuncion.diaMes;
      case 'mes': return VtpFuncion.mes;
      case 'semanaanio':
      case 'semana año':
      case 'semana ano': return VtpFuncion.semanaAnio;
      default:
        throw FormatException('Función VTP no reconocida: "$texto".');
    }
  }
}
).hasMatch(id) ||
        tipo is! String ||
        !{'referencia','numero','operacion','comparacion','funcion','campo','condicion','marcar','calcular'}.contains(tipo) ||
        nombre is! String || parametro is! String) {
      throw const FormatException('Un bloque guardado contiene campos no válidos.');
    }
    final bloque = _BloqueEditor(id, tipo, nombre, parametro: parametro);
    List<_BloqueEditor> leerRama(String clave) {
      final rama = json[clave] ?? const [];
      if (rama is! List) throw const FormatException('Una rama guardada no es válida.');
      return rama.map((item) {
        if (item is! Map) throw const FormatException('Bloque anidado no válido.');
        return _BloqueEditor.fromJson(Map<String, dynamic>.from(item));
      }).toList();
    }
    bloque.condicion.addAll(leerRama('condicion'));
    bloque.siVerdadero.addAll(leerRama('siVerdadero'));
    bloque.siFalso.addAll(leerRama('siFalso'));
    return bloque;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'tipo': tipo,
    'nombre': nombre,
    'parametro': parametro,
    'condicion': condicion.map((b) => b.toJson()).toList(growable: false),
    'siVerdadero': siVerdadero.map((b) => b.toJson()).toList(growable: false),
    'siFalso': siFalso.map((b) => b.toJson()).toList(growable: false),
  };

  final String id;
  final String tipo;
  final String nombre;
  String parametro;
  final List<_BloqueEditor> condicion;
  final List<_BloqueEditor> siVerdadero;
  final List<_BloqueEditor> siFalso;
}


/// Analizador de la secuencia visual. Convierte operandos y operadores
/// infijos en un árbol VTP respetando precedencia y asociatividad.
class _ParserBloquesVtp {
  _ParserBloquesVtp(
    List<_BloqueEditor> bloques, {
    this.sufijoId = '',
  }) : _tokens = bloques
      .where((bloque) => bloque.tipo != 'marcar' && bloque.tipo != 'calcular')
      .toList();

  final List<_BloqueEditor> _tokens;
  final String sufijoId;
  int _indice = 0;

  VtpBloqueVisual parse() {
    if (_tokens.isEmpty) {
      throw const FormatException('Añade una referencia o un número.');
    }
    final resultado = _expresion(0);
    if (_indice != _tokens.length) {
      throw FormatException(
        'Bloque inesperado: ${_tokens[_indice].nombre}. Revisa el orden.',
      );
    }
    return resultado;
  }

  VtpBloqueVisual _expresion(int precedenciaMinima) {
    var izquierda = _primario();
    while (_indice < _tokens.length) {
      final operador = _tokens[_indice];
      if (operador.tipo != 'operacion' && operador.tipo != 'comparacion') {
        break;
      }
      final info = _leerOperador(operador.parametro);
      if (info.$2 < precedenciaMinima) break;
      _indice++;
      if (_indice >= _tokens.length) {
        throw FormatException('Falta un valor después de "${operador.parametro}".');
      }
      final derecha = _expresion(info.$2 + 1);
      izquierda = VtpBloqueBinario(
        '${operador.id}$sufijoId',
        izquierda: izquierda,
        operador: info.$1,
        derecha: derecha,
      );
    }
    return izquierda;
  }

  VtpBloqueVisual _primario() {
    if (_indice >= _tokens.length) {
      throw const FormatException('Falta un valor en la fórmula.');
    }
    final bloque = _tokens[_indice++];
    final id = '${bloque.id}$sufijoId';
    if (bloque.tipo == 'funcion') {
      final funcion = _leerFuncion(bloque.parametro);
      if (_indice >= _tokens.length) {
        throw FormatException('La función "${bloque.parametro}" necesita un argumento.');
      }
      return VtpBloqueFuncion(id, funcion, _primario());
    }
    if (bloque.tipo == 'condicion') {
      if (bloque.condicion.isEmpty ||
          bloque.siVerdadero.isEmpty ||
          bloque.siFalso.isEmpty) {
        throw const FormatException(
          'El bloque SI necesita una condición, una rama SI y una rama SI NO.',
        );
      }
      return VtpBloqueCondicional(
        id,
        condicion: _ParserBloquesVtp(
          bloque.condicion,
          sufijoId: sufijoId,
        ).parse(),
        siVerdadero: _ParserBloquesVtp(
          bloque.siVerdadero,
          sufijoId: sufijoId,
        ).parse(),
        siFalso: _ParserBloquesVtp(
          bloque.siFalso,
          sufijoId: sufijoId,
        ).parse(),
      );
    }
    if (bloque.tipo == 'referencia') {
      return VtpBloqueReferencia(id, bloque.parametro);
    }
    if (bloque.tipo == 'campo') {
      final campo = switch (bloque.parametro.trim().toLowerCase()) {
        'fecha' => VtpCampoContexto.fecha,
        'turno' => VtpCampoContexto.turno,
        'posicion' || 'posición' => VtpCampoContexto.posicion,
        _ => throw FormatException(
          'Dato de contexto no reconocido: "${bloque.parametro}".',
        ),
      };
      return VtpBloqueCampo(id, campo);
    }
    if (bloque.tipo == 'numero') {
      final numero = num.tryParse(bloque.parametro);
      if (numero == null || !numero.isFinite) {
        throw FormatException('" ${bloque.parametro} " no es un número válido.');
      }
      final valor = numero is int
          ? VtpValor.entero(numero)
          : VtpValor.decimal(numero);
      return VtpBloqueConstante(id, valor);
    }
    throw FormatException(
      'El bloque "${bloque.nombre}" no puede usarse como operando.',
    );
  }

  (VtpOperador, int) _leerOperador(String texto) {
    switch (texto.trim().toLowerCase()) {
      case '+': return (VtpOperador.sumar, 4);
      case '-': return (VtpOperador.restar, 4);
      case '*':
      case 'x':
      case '×': return (VtpOperador.multiplicar, 5);
      case '/':
      case '÷': return (VtpOperador.dividir, 5);
      case '%': return (VtpOperador.modulo, 5);
      case '>': return (VtpOperador.mayor, 3);
      case '<': return (VtpOperador.menor, 3);
      case '>=': return (VtpOperador.mayorIgual, 3);
      case '<=': return (VtpOperador.menorIgual, 3);
      case '=':
      case '==': return (VtpOperador.igual, 3);
      case '!=':
      case '<>': return (VtpOperador.distinto, 3);
      case 'y':
      case '&&': return (VtpOperador.y, 2);
      case 'o':
      case '||': return (VtpOperador.o, 1);
      default:
        throw FormatException('Operador no reconocido: "$texto".');
    }
  }

  VtpFuncion _leerFuncion(String texto) {
    switch (texto.trim().toLowerCase()) {
      case 'decena': return VtpFuncion.decena;
      case 'terminal': return VtpFuncion.terminal;
      case 'esdigito':
      case 'es dígito': return VtpFuncion.esDigito;
      case 'espareja':
      case 'es pareja': return VtpFuncion.esPareja;
      case 'espar':
      case 'es par': return VtpFuncion.esPar;
      case 'esimpar':
      case 'es impar': return VtpFuncion.esImpar;
      case 'sumacifras':
      case 'suma cifras': return VtpFuncion.sumaCifras;
      case 'diasemana':
      case 'día semana':
      case 'dia semana': return VtpFuncion.diaSemana;
      case 'diames':
      case 'día mes':
      case 'dia mes': return VtpFuncion.diaMes;
      case 'mes': return VtpFuncion.mes;
      case 'semanaanio':
      case 'semana año':
      case 'semana ano': return VtpFuncion.semanaAnio;
      default:
        throw FormatException('Función VTP no reconocida: "$texto".');
    }
  }
}
