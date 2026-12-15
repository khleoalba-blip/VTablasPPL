import 'package:flutter/material.dart';

/// Primera interfaz del Laboratorio de fórmulas. El editor conserva los
/// bloques como datos visuales; la compilación/evaluación se conecta en la
/// siguiente iteración de la interfaz.
class LaboratorioFormulasPage extends StatefulWidget {
  const LaboratorioFormulasPage({super.key});

  @override
  State<LaboratorioFormulasPage> createState() => _LaboratorioFormulasPageState();
}

class _LaboratorioFormulasPageState extends State<LaboratorioFormulasPage> {
  final List<String> _filas = <String>['', ''];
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
      _bloques.add(_BloqueEditor('b${_siguienteId++}', tipo, nombre));
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: <Widget>[
        const Text('Diseña una fórmula con bloques tipados. No se ejecuta código escrito por el usuario.',
          style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
        const SizedBox(height: 12),
        _seccion('Rejilla del patrón', Icons.grid_on, child: Column(
          children: [
            Row(children: [const SizedBox(width: 28), for (final c in 'ABCDEFG'.split('')) Expanded(child: Center(child: Text(c, style: const TextStyle(fontWeight: FontWeight.bold))))]),
            for (var i = 0; i < _filas.length; i++)
              Row(children: [
                SizedBox(width: 28, child: Text('${i + 1}', style: const TextStyle(color: Color(0xFF64748B)))),
                for (var c = 0; c < 7; c++)
                  Expanded(child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: InkWell(
                      onTap: () => setState(() => _filas[i] = 'A${i + 1}'),
                      child: Container(height: 38, alignment: Alignment.center,
                        decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(7), border: Border.all(color: const Color(0xFFE2E8F0))),
                        child: Text(_filas[i].isNotEmpty && c == 0 ? _filas[i] : '·', style: const TextStyle(fontSize: 11)),
                      ),
                    ),
                  )),
              ]),
            Align(alignment: Alignment.centerLeft, child: TextButton.icon(
              onPressed: () => setState(() => _filas.add('')),
              icon: const Icon(Icons.add, size: 17), label: const Text('Añadir fila'),
            )),
          ],
        )),
        const SizedBox(height: 12),
        _seccion('Mesa de bloques', Icons.extension_outlined, child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Toca un bloque para insertarlo. Mantén pulsado para reordenar la fórmula.',
              style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
            const SizedBox(height: 8),
            Wrap(spacing: 7, runSpacing: 7, children: [
              for (final item in _paleta)
                ActionChip(avatar: Icon(item.$2, size: 17), label: Text(item.$1),
                  onPressed: () => _agregar(item.$3, item.$1)),
            ]),
            const Divider(height: 22),
            if (_bloques.isEmpty)
              const Padding(padding: EdgeInsets.symmetric(vertical: 18), child: Center(child: Text('La fórmula está vacía', style: TextStyle(color: Color(0xFF94A3B8)))))
            else
              ReorderableListView.builder(
                shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                itemCount: _bloques.length,
                onReorder: (oldIndex, newIndex) => setState(() {
                  if (newIndex > oldIndex) newIndex--;
                  final b = _bloques.removeAt(oldIndex);
                  _bloques.insert(newIndex, b);
                }),
                itemBuilder: (context, index) {
                  final b = _bloques[index];
                  return ListTile(
                    key: ValueKey(b.id), dense: true,
                    leading: const Icon(Icons.drag_handle),
                    title: Text(b.nombre, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    subtitle: Text(b.tipo, style: const TextStyle(fontSize: 10, color: Color(0xFF64748B))),
                    trailing: IconButton(tooltip: 'Eliminar bloque', icon: const Icon(Icons.close, size: 18),
                      onPressed: () => setState(() => _bloques.removeAt(index))),
                  );
                },
              ),
          ],
        )),
        const SizedBox(height: 12),
        _seccion('Vista previa', Icons.visibility_outlined, child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_bloques.isEmpty ? 'Añade bloques para construir la fórmula.' : _bloques.map((b) => b.nombre).join('  →  '),
              style: const TextStyle(fontSize: 12, height: 1.5)),
            const SizedBox(height: 8),
            Text('${_bloques.length} bloques · ${_filas.length} filas de patrón',
              style: const TextStyle(fontSize: 10, color: Color(0xFF64748B))),
          ],
        )),
      ],
    );
  }

  Widget _seccion(String titulo, IconData icono, {required Widget child}) => Card(
    elevation: 0, color: Colors.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13), side: const BorderSide(color: Color(0xFFE2E8F0))),
    child: Padding(padding: const EdgeInsets.all(12), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [Icon(icono, size: 18, color: const Color(0xFF475569)), const SizedBox(width: 8), Text(titulo, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold))]),
        const SizedBox(height: 10), child,
      ],
    )),
  );
}

class _BloqueEditor {
  const _BloqueEditor(this.id, this.tipo, this.nombre);
  final String id;
  final String tipo;
  final String nombre;
}
