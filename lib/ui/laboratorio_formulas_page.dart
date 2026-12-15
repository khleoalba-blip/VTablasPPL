import 'package:flutter/material.dart';

/// Editor visual independiente del Laboratorio de análisis habitual.
class LaboratorioFormulasPage extends StatefulWidget {
  const LaboratorioFormulasPage({super.key});

  @override
  State<LaboratorioFormulasPage> createState() => _LaboratorioFormulasPageState();
}

class _LaboratorioFormulasPageState extends State<LaboratorioFormulasPage> {
  int _cantidadFilas = 2;
  String? _casillaSeleccionada;
  final List<_BloqueEditor> _bloques = <_BloqueEditor>[];
  int _siguienteId = 1;

  static const _paleta = <(String, IconData, String)>[
    ('Referencia', Icons.grid_view, 'referencia'),
    ('Número', Icons.pin, 'numero'),
    ('Operación', Icons.calculate_outlined, 'operacion'),
    ('Comparación', Icons.compare_arrows, 'comparacion'),
    ('Función', Icons.functions, 'funcion'),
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
      case 'condicion':
        return 'condición lógica';
      case 'calcular':
        return 'resultado';
      default:
        return '';
    }
  }

  Future<void> _editarBloque(_BloqueEditor bloque) async {
    final controlador = TextEditingController(text: bloque.parametro);
    final nuevoValor = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Editar ${bloque.nombre}'),
        content: TextField(
          key: const ValueKey('parametro-bloque'),
          controller: controlador,
          autofocus: true,
          decoration: InputDecoration(
            labelText: _etiquetaParametro(bloque.tipo),
            hintText: 'Escribe el parámetro',
            border: const OutlineInputBorder(),
          ),
          onSubmitted: (value) => Navigator.of(dialogContext).pop(value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controlador.text.trim()),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    controlador.dispose();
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
        return 'Función VTP';
      case 'calcular':
        return 'Nombre del resultado';
      default:
        return 'Parámetro';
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
                  return ListTile(
                    key: ValueKey(bloque.id),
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
                  );
                },
              ),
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

class _BloqueEditor {
  _BloqueEditor(this.id, this.tipo, this.nombre, {required this.parametro});
  final String id;
  final String tipo;
  final String nombre;
  String parametro;
}
