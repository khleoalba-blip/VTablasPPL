import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../logic/estadisticas.dart';
import '../models/sorteo.dart';
import '../state/app_state.dart';

class EstadisticasPage extends StatefulWidget {
  const EstadisticasPage({super.key, required this.state});

  final AppState state;

  @override
  State<EstadisticasPage> createState() => _EstadisticasPageState();
}

class _EstadisticasPageState extends State<EstadisticasPage> {
  String _estado = 'FL';
  String _sorteo = 'M';
  int? _anio;
  int? _ventana;
  int _posicion = 0;

  AnalisisEstadistico? _cache;
  String _firma = '';

  static const List<int> _ventanas = <int>[50, 100, 200, 500, 1000];

  List<String> get _turnos =>
      kTurnosPorState[_estado] ?? const <String>['M'];

  List<Sorteo> _registros() {
    final base = widget.state.registrosDe(_estado, _sorteo, anio: _anio);
    final ventana = _ventana;
    if (ventana == null || base.length <= ventana) return base;
    return base.sublist(base.length - ventana);
  }

  AnalisisEstadistico get _analisis {
    final firma = '$_estado|$_sorteo|$_anio|$_ventana|'
        '${widget.state.datos.length}|${widget.state.ultimaFecha}';
    final cache = _cache;
    if (cache != null && _firma == firma) return cache;

    final resultado = AnalisisEstadistico.calcular(_registros());
    _cache = resultado;
    _firma = firma;
    return resultado;
  }

  void _cambiarEstado(String valor) {
    setState(() {
      _estado = valor;
      final turnos = kTurnosPorState[valor] ?? const <String>['M'];
      if (!turnos.contains(_sorteo)) _sorteo = turnos.first;
      _anio = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final analisis = _analisis;

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
      children: <Widget>[
        _filtros(),
        const SizedBox(height: 10),
        if (analisis.vacio)
          _aviso('No hay sorteos para estos filtros.')
        else ...<Widget>[
          _resumen(analisis),
          const SizedBox(height: 10),
          _doblesGeneral(analisis),
          const SizedBox(height: 10),
          _topPuntaje(analisis),
          const SizedBox(height: 10),
          _topFrecuentes(analisis),
          const SizedBox(height: 10),
          _digitos(analisis),
          const SizedBox(height: 10),
          _doblesIndividuales(analisis),
          const SizedBox(height: 10),
          _posiciones(analisis),
          const SizedBox(height: 10),
          _fijosCriticos(analisis),
        ],
      ],
    );
  }

  // --- filtros -------------------------------------------------------------

  Widget _filtros() {
    return _tarjeta(
      titulo: 'Filtros',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: <ButtonSegment<String>>[
              for (final estado in kEstados)
                ButtonSegment<String>(
                  value: estado,
                  label: Text(estado, style: const TextStyle(fontSize: 13)),
                ),
            ],
            selected: <String>{_estado},
            onSelectionChanged: (seleccion) => _cambiarEstado(seleccion.first),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              _desplegable<String>(
                ancho: 132,
                valor: _sorteo,
                items: <DropdownMenuItem<String>>[
                  for (final turno in _turnos)
                    DropdownMenuItem<String>(
                      value: turno,
                      child: Text(nombreTurno(turno)),
                    ),
                ],
                onChanged: (valor) {
                  if (valor == null) return;
                  setState(() => _sorteo = valor);
                },
              ),
              _desplegable<int>(
                ancho: 128,
                valor: _anio ?? 0,
                items: <DropdownMenuItem<int>>[
                  const DropdownMenuItem<int>(
                    value: 0,
                    child: Text('Todos los años'),
                  ),
                  for (final anio in widget.state.anios.reversed)
                    DropdownMenuItem<int>(
                      value: int.parse(anio),
                      child: Text(anio),
                    ),
                ],
                onChanged: (valor) => setState(
                  () => _anio = valor == null || valor == 0 ? null : valor,
                ),
              ),
              _desplegable<int>(
                ancho: 156,
                valor: _ventana ?? 0,
                items: <DropdownMenuItem<int>>[
                  const DropdownMenuItem<int>(
                    value: 0,
                    child: Text('Todo el historial'),
                  ),
                  for (final n in _ventanas)
                    DropdownMenuItem<int>(
                      value: n,
                      child: Text('Últimos $n sorteos'),
                    ),
                ],
                onChanged: (valor) => setState(
                  () => _ventana = valor == null || valor == 0 ? null : valor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- secciones -----------------------------------------------------------

  Widget _resumen(AnalisisEstadistico a) {
    return Card(
      shape: _forma(),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: <Widget>[
            Expanded(child: _metrica('${a.total}', 'sorteos')),
            Expanded(child: _metrica(a.primeraFecha ?? '—', 'desde')),
            Expanded(child: _metrica(a.ultimaFecha ?? '—', 'hasta')),
          ],
        ),
      ),
    );
  }

  Widget _doblesGeneral(AnalisisEstadistico a) {
    final d = a.doblesGeneral;
    return _tarjeta(
      titulo: 'Dobles en general (conjunto)',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(
                child: Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: <Widget>[
                    Text(
                      '${d.porcentajeReal.toStringAsFixed(1)}%',
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                        height: 1,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '${d.totalDobles} de ${a.total} · esperado 10%',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _chipEstadoFfg(d.estado),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 18,
            runSpacing: 10,
            children: <Widget>[
              _dato('Atraso', '${d.atraso}'),
              _dato('Skip máx.', '${d.skipMaximo}'),
              _dato('Skip prom.', d.skipPromedio.toStringAsFixed(2)),
              _dato('DC', '${d.dc.toStringAsFixed(1)}%'),
              _dato(
                'Último doble',
                d.ultimoDoble < 0
                    ? '—'
                    : d.ultimoDoble.toString().padLeft(2, '0'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _topPuntaje(AnalisisEstadistico a) {
    return _tarjeta(
      titulo: 'Puntaje FFG · Top 10 fijos',
      hijo: Column(
        children: <Widget>[
          for (var i = 0; i < a.topPuntaje.length; i++)
            _filaPuntaje(i + 1, a.topPuntaje[i]),
        ],
      ),
    );
  }

  Widget _filaPuntaje(int posicion, AnalisisFijo fijo) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 24,
            child: Text(
              '$posicion',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Color(0xFF94A3B8),
              ),
            ),
          ),
          _fijoEtiqueta(fijo.fijo, destacado: fijo.esDoble),
          const SizedBox(width: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (fijo.puntaje / 100).clamp(0, 1),
                minHeight: 7,
                backgroundColor: const Color(0xFFE2E8F0),
                valueColor: AlwaysStoppedAnimation<Color>(
                  Color(fijo.estado.color),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 44,
            child: Text(
              fijo.puntaje.toStringAsFixed(1),
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _topFrecuentes(AnalisisEstadistico a) {
    return _tarjeta(
      titulo: 'Top 20 frecuentes',
      hijo: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          for (var i = 0; i < a.topFrecuentes.length; i++)
            _fichaFrecuencia(i + 1, a.topFrecuentes[i]),
        ],
      ),
    );
  }

  Widget _fichaFrecuencia(int posicion, AnalisisFijo fijo) {
    final color = Color(fijo.estado.color);
    return Container(
      width: 78,
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                fijo.etiqueta,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Text(
                '#$posicion',
                style: const TextStyle(
                  fontSize: 9,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '${fijo.veces}× · ${fijo.porcentajeReal.toStringAsFixed(1)}%',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10, color: color),
          ),
        ],
      ),
    );
  }

  Widget _digitos(AnalisisEstadistico a) {
    return _tarjeta(
      titulo: 'Análisis de dígitos (decena o terminal)',
      hijo: Column(
        children: <Widget>[
          for (final digito in a.digitos) _filaDigito(digito),
        ],
      ),
    );
  }

  Widget _filaDigito(AnalisisDigito d) {
    final color = Color(d.estado.color);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 22,
            child: Text(
              '${d.digito}',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (d.porcentajeReal / 30).clamp(0, 1),
                minHeight: 8,
                backgroundColor: const Color(0xFFE2E8F0),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 42,
            child: Text(
              '${d.porcentajeReal.toStringAsFixed(1)}%',
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 11),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 92,
            child: Text(
              d.estado.etiqueta,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _doblesIndividuales(AnalisisEstadistico a) {
    return _tarjeta(
      titulo: 'Dobles individuales',
      hijo: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          for (final doble in a.dobles) _fichaDoble(doble),
        ],
      ),
    );
  }

  Widget _fichaDoble(AnalisisDoble d) {
    final color = Color(d.estado.color);
    return Container(
      width: 78,
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            d.etiqueta,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 2),
          Text(
            '${d.veces}× · ${d.porcentajeReal.toStringAsFixed(1)}%',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10, color: color),
          ),
          Text(
            'atr ${d.atraso}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 9.5, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  Widget _posiciones(AnalisisEstadistico a) {
    final lista = switch (_posicion) {
      0 => a.centenas,
      1 => a.decenas,
      _ => a.terminales,
    };

    return _tarjeta(
      titulo: 'Análisis por posición',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: const <ButtonSegment<int>>[
              ButtonSegment<int>(value: 0, label: Text('Centena')),
              ButtonSegment<int>(value: 1, label: Text('Decena')),
              ButtonSegment<int>(value: 2, label: Text('Terminal')),
            ],
            selected: <int>{_posicion},
            onSelectionChanged: (seleccion) =>
                setState(() => _posicion = seleccion.first),
          ),
          const SizedBox(height: 10),
          const Row(
            children: <Widget>[
              SizedBox(width: 28, child: Text('Dig', style: _estiloCabecera)),
              SizedBox(width: 46, child: Text('Veces', style: _estiloCabecera)),
              SizedBox(width: 46, child: Text('%', style: _estiloCabecera)),
              SizedBox(width: 50, child: Text('Atraso', style: _estiloCabecera)),
              SizedBox(width: 46, child: Text('DC', style: _estiloCabecera)),
              Expanded(
                child: Text(
                  'Estado',
                  textAlign: TextAlign.end,
                  style: _estiloCabecera,
                ),
              ),
            ],
          ),
          const Divider(height: 12),
          for (final posicion in lista) _filaPosicion(posicion),
        ],
      ),
    );
  }

  Widget _filaPosicion(AnalisisPosicion p) {
    final color = Color(p.estado.color);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 28,
            child: Text(
              '${p.digito}',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ),
          SizedBox(
            width: 46,
            child: Text('${p.veces}', style: const TextStyle(fontSize: 12)),
          ),
          SizedBox(
            width: 46,
            child: Text(
              '${p.porcentajeReal.toStringAsFixed(1)}%',
              style: const TextStyle(fontSize: 12),
            ),
          ),
          SizedBox(
            width: 50,
            child: Text('${p.atraso}', style: const TextStyle(fontSize: 12)),
          ),
          SizedBox(
            width: 46,
            child: Text(
              '${p.dc.toStringAsFixed(0)}%',
              style: const TextStyle(fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              p.estado.etiqueta,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fijosCriticos(AnalisisEstadistico a) {
    return _tarjeta(
      titulo: 'Fijos críticos (DC ≥ 50%)',
      hijo: a.fijosCriticos.isEmpty
          ? const Text(
              'Ningún fijo alcanza el umbral crítico con estos filtros.',
              style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            )
          : Column(
              children: <Widget>[
                for (final fijo in a.fijosCriticos.take(20))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: <Widget>[
                        _fijoEtiqueta(fijo.fijo, destacado: fijo.esDoble),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'atraso ${fijo.atraso} · '
                            '${fijo.veces} veces · '
                            'puntaje ${fijo.puntaje.toStringAsFixed(1)}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ),
                        Text(
                          '${fijo.dc.toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(fijo.estado.color),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  // --- piezas de UI --------------------------------------------------------

  static const TextStyle _estiloCabecera = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w700,
    color: Color(0xFF94A3B8),
  );

  RoundedRectangleBorder _forma() => RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      );

  Widget _tarjeta({required String titulo, required Widget hijo}) {
    return Card(
      shape: _forma(),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              titulo,
              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            hijo,
          ],
        ),
      ),
    );
  }

  Widget _metrica(String valor, String etiqueta) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          valor,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        Text(
          etiqueta,
          style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
        ),
      ],
    );
  }

  Widget _dato(String etiqueta, String valor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          valor,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        Text(
          etiqueta,
          style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
        ),
      ],
    );
  }

  Widget _chipEstadoFfg(EstadoFfg estado) {
    final color = Color(estado.color);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        estado.etiqueta,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }

  Widget _fijoEtiqueta(int fijo, {bool destacado = false}) {
    final texto = fijo.toString().padLeft(2, '0');
    return Container(
      width: 42,
      padding: const EdgeInsets.symmetric(vertical: 5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: destacado ? const Color(0xFFFEF3C7) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: destacado ? const Color(0xFFF59E0B) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Text(
        texto,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _aviso(String texto) {
    return Card(
      shape: _forma(),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          texto,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFF64748B)),
        ),
      ),
    );
  }

  Widget _desplegable<T>({
    required double ancho,
    required T valor,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return SizedBox(
      width: ancho,
      height: 44,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFCBD5E1)),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: valor,
            isExpanded: true,
            icon: const Icon(Icons.expand_more, size: 20),
            style: const TextStyle(fontSize: 13, color: Color(0xFF1E293B)),
            items: items,
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }
}
