import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../logic/colores.dart';
import '../models/sorteo.dart';
import '../state/app_state.dart';

class ColoresPage extends StatefulWidget {
  const ColoresPage({super.key, required this.state});

  final AppState state;

  @override
  State<ColoresPage> createState() => _ColoresPageState();
}

class _ColoresPageState extends State<ColoresPage> {
  String _estado = 'FL';
  String _turno = 'M';
  bool _fijos = true;
  bool _inverso = false;
  int _tamanio = 2;
  final List<ColorLoteria> _secuencia = <ColorLoteria>[];
  List<PrediccionColor>? _resultado;

  List<String> get _turnos =>
      kTurnosPorState[_estado] ?? const <String>['M'];

  List<int> get _tamanios => _fijos ? <int>[2, 4, 6, 8] : <int>[3, 6, 9, 12];

  List<Sorteo> get _registros =>
      widget.state.registrosDe(_estado, _turno);

  void _reiniciarSecuencia() {
    setState(() {
      _secuencia.clear();
      _resultado = null;
    });
  }

  void _agregarColor(ColorLoteria color) {
    if (_secuencia.length >= _tamanio) return;
    setState(() {
      _secuencia.add(color);
      _resultado = null;
    });
  }

  void _predecir() {
    if (_secuencia.length != _tamanio) return;
    final plano = MotorColores.secuenciaPlana(_registros, fijos: _fijos);
    setState(() {
      _resultado = MotorColores.predecir(
        plano: plano,
        secuencia: _secuencia,
        salto: _fijos ? 2 : 3,
        inverso: _inverso,
      ).take(10).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final patrones = MotorColores.patrones(_registros, fijos: _fijos);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Colores y patrones'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
        children: <Widget>[
          _filtros(),
          const SizedBox(height: 10),
          _constructor(),
          const SizedBox(height: 10),
          if (_resultado != null) ...<Widget>[
            _resultados(),
            const SizedBox(height: 10),
          ],
          _leyenda(),
          const SizedBox(height: 10),
          _patrones(patrones),
        ],
      ),
    );
  }

  Widget _filtros() {
    return _tarjeta(
      titulo: 'Filtro',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: <ButtonSegment<String>>[
              for (final estado in kEstados)
                ButtonSegment<String>(
                  value: estado,
                  label: Text(estado, style: const TextStyle(fontSize: 12)),
                ),
            ],
            selected: <String>{_estado},
            onSelectionChanged: (seleccion) {
              setState(() {
                _estado = seleccion.first;
                final turnos = kTurnosPorState[_estado] ?? const <String>['M'];
                if (!turnos.contains(_turno)) _turno = turnos.first;
                _resultado = null;
              });
            },
          ),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: <ButtonSegment<String>>[
              for (final turno in _turnos)
                ButtonSegment<String>(
                  value: turno,
                  label: Text(nombreTurno(turno)),
                ),
            ],
            selected: <String>{_turno},
            onSelectionChanged: (seleccion) => setState(() {
              _turno = seleccion.first;
              _resultado = null;
            }),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const <ButtonSegment<bool>>[
                    ButtonSegment<bool>(value: true, label: Text('Fijos')),
                    ButtonSegment<bool>(value: false, label: Text('Números')),
                  ],
                  selected: <bool>{_fijos},
                  onSelectionChanged: (seleccion) => setState(() {
                    _fijos = seleccion.first;
                    _tamanio = _tamanios.first;
                    _secuencia.clear();
                    _resultado = null;
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const <ButtonSegment<bool>>[
              ButtonSegment<bool>(value: false, label: Text('Normal')),
              ButtonSegment<bool>(value: true, label: Text('Inverso')),
            ],
            selected: <bool>{_inverso},
            onSelectionChanged: (seleccion) => setState(() {
              _inverso = seleccion.first;
              _resultado = null;
            }),
          ),
        ],
      ),
    );
  }

  Widget _constructor() {
    return _tarjeta(
      titulo: 'Secuencia de colores (${_secuencia.length}/$_tamanio)',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final color in ColorLoteria.values)
                InkWell(
                  onTap: () => _agregarColor(color),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 52,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Color(color.color),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF0F172A)),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(Icons.add, size: 18, color: Colors.white),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: _secuencia.isEmpty
                    ? const Text(
                        'Toca los colores en el orden que quieras buscar.',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
                        ),
                      )
                    : Wrap(
                        spacing: 6,
                        children: <Widget>[
                          for (final color in _secuencia)
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: Color(color.color),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFF0F172A),
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
              TextButton(
                onPressed: _reiniciarSecuencia,
                child: const Text('Limpiar'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              SizedBox(
                width: 120,
                height: 42,
                child: DropdownButtonHideUnderline(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: DropdownButton<int>(
                      value: _tamanio,
                      isExpanded: true,
                      items: <DropdownMenuItem<int>>[
                        for (final n in _tamanios)
                          DropdownMenuItem<int>(
                            value: n,
                            child: Text('$n colores'),
                          ),
                      ],
                      onChanged: (valor) => setState(() {
                        _tamanio = valor ?? _tamanios.first;
                        _secuencia.clear();
                        _resultado = null;
                      }),
                    ),
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed:
                    _secuencia.length == _tamanio ? _predecir : null,
                icon: const Icon(Icons.search, size: 18),
                label: const Text('Predecir'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _resultados() {
    final lista = _resultado!;
    if (lista.isEmpty) {
      return _tarjeta(
        titulo: 'Resultado',
        hijo: const Text(
          'No se encontraron coincidencias para esa secuencia.',
          style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
        ),
      );
    }

    return _tarjeta(
      titulo: 'Colores siguientes más frecuentes',
      hijo: Column(
        children: <Widget>[
          for (final prediccion in lista) _filaResultado(prediccion),
        ],
      ),
    );
  }

  Widget _filaResultado(PrediccionColor prediccion) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: <Widget>[
          if (_inverso)
            Row(
              children: <Widget>[
                for (final color in prediccion.anteriores)
                  _punto(color, 12),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6),
                  child: Text('→', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          for (final color in prediccion.siguientes) _punto(color, 16),
          const Spacer(),
          Text(
            '${prediccion.frecuencia}',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _punto(ColorLoteria color, double tamano) {
    return Container(
      margin: const EdgeInsets.only(right: 4),
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(
        color: Color(color.color),
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFF0F172A), width: 0.8),
      ),
    );
  }

  Widget _leyenda() {
    const digitos = <ColorLoteria, String>{
      ColorLoteria.amarillo: '0 · 5',
      ColorLoteria.morado: '1 · 6',
      ColorLoteria.verde: '2 · 7',
      ColorLoteria.rojo: '3 · 8',
      ColorLoteria.azul: '4 · 9',
    };

    return _tarjeta(
      titulo: 'Leyenda de colores',
      hijo: Wrap(
        spacing: 12,
        runSpacing: 10,
        children: <Widget>[
          for (final entrada in digitos.entries)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _punto(entrada.key, 14),
                const SizedBox(width: 6),
                Text(
                  '${entrada.key.nombre}: ${entrada.value}',
                  style: const TextStyle(fontSize: 11),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _patrones(PatronesColor patrones) {
    return _tarjeta(
      titulo: 'Patrones (${patrones.totalSorteos} sorteos)',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Sugerencia por frecuencia (últimos 10)',
            style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              for (final color in patrones.sugerencia)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Color(color.color),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Colores por posición (${_fijos ? 'decena y terminal' : 'centena, decena y terminal'})',
            style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 6),
          for (var posicion = 0;
              posicion < (_fijos ? 2 : 3);
              posicion++)
            _filaPosicion(posicion, patrones.porPosicion[posicion]),
          const SizedBox(height: 10),
          Text(
            'Repeticiones cíclicas a 3 o 7 días: '
            '${patrones.repeticionesCiclicas}',
            style: const TextStyle(fontSize: 11.5),
          ),
          for (final repeticion in patrones.repeticiones.take(8))
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: <Widget>[
                  Text(
                    '${repeticion.fechaDesde} → ${repeticion.fechaHasta} '
                    '(${repeticion.dias} días)',
                    style: const TextStyle(fontSize: 10.5),
                  ),
                  const SizedBox(width: 8),
                  for (final color in repeticion.colores) _punto(color, 11),
                ],
              ),
            ),
          const SizedBox(height: 14),
          const Text(
            'Rotaciones más frecuentes',
            style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 6),
          for (final rotacion in patrones.rotaciones)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: <Widget>[
                  for (final color in rotacion.colores) _punto(color, 14),
                  const Spacer(),
                  Text(
                    '${rotacion.veces}×',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _filaPosicion(int posicion, Map<ColorLoteria, int> conteo) {
    final entradas = conteo.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final nombres = _fijos
        ? const <String>['Decena', 'Terminal']
        : const <String>['Centena', 'Decena', 'Terminal'];
    final etiqueta =
        posicion < nombres.length ? nombres[posicion] : 'Posición $posicion';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 62,
            child: Text(etiqueta, style: const TextStyle(fontSize: 11)),
          ),
          for (final entrada in entradas.take(3))
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Row(
                children: <Widget>[
                  _punto(entrada.key, 12),
                  Text(
                    '${entrada.value}',
                    style: const TextStyle(fontSize: 10.5),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _tarjeta({required String titulo, required Widget hijo}) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              titulo,
              style:
                  const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            hijo,
          ],
        ),
      ),
    );
  }
}
