import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../models/regla_color.dart';
import '../state/app_state.dart';

class ReglasPage extends StatefulWidget {
  const ReglasPage({super.key, required this.state, this.scroll});

  final AppState state;

  /// Controlador de la hoja que la contiene: se arrastra con la lista, igual
  /// que el panel de notificaciones.
  final ScrollController? scroll;

  @override
  State<ReglasPage> createState() => _ReglasPageState();
}

class _ReglasPageState extends State<ReglasPage> {
  String _tipo = 'completo';
  String _digito = '0';
  Color _color = const Color(0xFFFF0000);
  final TextEditingController _controlCompleto = TextEditingController();

  @override
  void dispose() {
    _controlCompleto.dispose();
    super.dispose();
  }

  bool get _esPareja => _tipo == 'pareja';

  Future<void> _agregar() async {
    final digito = _esPareja ? '' : _valorDigito();

    if (!_esPareja) {
      if (digito.isEmpty) {
        _avisar('Completa el dígito de la regla.');
        return;
      }
      if (_tipo == 'completo' && digito.length != 2) {
        _avisar('El fijo completo debe tener 2 dígitos.');
        return;
      }
    }

    await widget.state.agregarRegla(
      ReglaColor(tipo: _tipo, digito: digito, color: ReglaColor.hexDe(_color)),
    );
    if (!mounted) return;
    _controlCompleto.clear();
    _avisar(_esPareja
        ? 'Regla agregada: todas las parejas.'
        : 'Regla agregada.');
  }

  String _valorDigito() {
    switch (_tipo) {
      case 'completo':
        return _controlCompleto.text.trim();
      default:
        return _digito;
    }
  }

  void _avisar(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(
      duration: const Duration(seconds: 3),content: Text(texto)));
  }

  @override
  Widget build(BuildContext context) {
    final reglas = widget.state.reglas;

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Nueva regla de color',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      SizedBox(width: 210, height: 44, child: _desplegableTipo()),
                      if (!_esPareja) _campoDigito(),
                      _botonColor(context),
                    ],
                  ),
                  if (_esPareja) ...<Widget>[
                    const SizedBox(height: 8),
                    const Text(
                      'Se aplicará a 00, 11, 22, 33, 44, 55, 66, 77, 88 y 99.',
                      style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                    ),
                  ],
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _agregar,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Agregar regla'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: reglas.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Todavía no hay reglas.\nSin reglas, la tabla se muestra en blanco.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF64748B)),
                    ),
                  ),
                )
              : ListView.separated(
                  controller: widget.scroll,
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                  itemCount: reglas.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, indice) {
                    final regla = reglas[indice];
                    final color = ReglaColor.colorDe(regla.color);
                    final esPareja = regla.tipo == 'pareja';
                    return Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      child: ListTile(
                        leading: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFF94A3B8)),
                          ),
                        ),
                        title: Text(
                          esPareja
                              ? 'Pareja · todas'
                              : '${regla.etiqueta} · ${regla.digito}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          esPareja ? '00, 11, 22 … 99' : regla.color,
                        ),
                        trailing: IconButton(
                          tooltip: 'Eliminar',
                          icon: const Icon(Icons.delete_outline),
                          color: const Color(0xFFDC2626),
                          onPressed: () => widget.state.eliminarRegla(indice),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _desplegableTipo() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _tipo,
          isExpanded: true,
          style: const TextStyle(fontSize: 14, color: Color(0xFF1E293B)),
          items: const <DropdownMenuItem<String>>[
            DropdownMenuItem<String>(
              value: 'completo',
              child: Text('Completo (fijo exacto)'),
            ),
            DropdownMenuItem<String>(
              value: 'pareja',
              child: Text('Pareja (todas: 00…99)'),
            ),
            DropdownMenuItem<String>(
              value: 'digito',
              child: Text('Dígito (decena o terminal)'),
            ),
            DropdownMenuItem<String>(
              value: 'decena',
              child: Text('Decena (1.er dígito)'),
            ),
            DropdownMenuItem<String>(
              value: 'terminal',
              child: Text('Terminal (2.º dígito)'),
            ),
          ],
          onChanged: (valor) => setState(() => _tipo = valor ?? 'completo'),
        ),
      ),
    );
  }

  Widget _campoDigito() {
    if (_tipo == 'completo') {
      return SizedBox(
        width: 130,
        child: TextField(
          controller: _controlCompleto,
          maxLength: 2,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Fijo (00-99)',
            counterText: '',
          ),
        ),
      );
    }
    return SizedBox(
      width: 104,
      height: 44,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFCBD5E1)),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: _digito,
            isExpanded: true,
            style: const TextStyle(fontSize: 14, color: Color(0xFF1E293B)),
            items: <DropdownMenuItem<String>>[
              for (var i = 0; i <= 9; i++)
                DropdownMenuItem<String>(value: '$i', child: Text('$i')),
            ],
            onChanged: (valor) => setState(() => _digito = valor ?? '0'),
          ),
        ),
      ),
    );
  }

  Widget _botonColor(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () async {
        final elegido = await _elegirColor(context);
        if (elegido != null) setState(() => _color = elegido);
      },
      icon: Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          color: _color,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: const Color(0xFF64748B)),
        ),
      ),
      label: const Text('Color'),
    );
  }

  Future<Color?> _elegirColor(BuildContext context) {
    return showDialog<Color>(
      context: context,
      builder: (dialogo) {
        return AlertDialog(
          title: const Text('Selecciona un color'),
          content: SizedBox(
            width: 320,
            child: GridView.count(
              crossAxisCount: 6,
              shrinkWrap: true,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              children: <Widget>[
                for (final hex in kPaleta)
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () =>
                        Navigator.of(dialogo).pop(ReglaColor.colorDe(hex)),
                    child: Container(
                      decoration: BoxDecoration(
                        color: ReglaColor.colorDe(hex),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFF94A3B8)),
                      ),
                      child: ReglaColor.colorDe(hex).toARGB32() ==
                              _color.toARGB32()
                          ? const Icon(Icons.check, size: 16, color: Colors.white)
                          : null,
                    ),
                  ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogo).pop(),
              child: const Text('Cancelar'),
            ),
          ],
        );
      },
    );
  }
}
