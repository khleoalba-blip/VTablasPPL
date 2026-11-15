import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../logic/prediccion.dart';
import '../models/prediccion_guardada.dart';
import '../state/app_state.dart';
import 'colores_page.dart';

const Map<int, Color> _colorPorDigito = <int, Color>{
  0: Color(0xFFEAB308),
  5: Color(0xFFEAB308),
  1: Color(0xFF8B5CF6),
  6: Color(0xFF8B5CF6),
  2: Color(0xFF22C55E),
  7: Color(0xFF22C55E),
  3: Color(0xFFEF4444),
  8: Color(0xFFEF4444),
  4: Color(0xFF3B82F6),
  9: Color(0xFF3B82F6),
};

class PrediccionPage extends StatefulWidget {
  const PrediccionPage({super.key, required this.state});

  final AppState state;

  @override
  State<PrediccionPage> createState() => _PrediccionPageState();
}

class _PrediccionPageState extends State<PrediccionPage> {
  String _estado = 'FL';
  String _turno = 'M';

  Convergencia? _cache;
  String _firma = '';

  List<String> get _turnos =>
      kTurnosPorState[_estado] ?? const <String>['M'];

  Convergencia get _resultado {
    final firma = '$_estado|$_turno|'
        '${widget.state.datos.length}|${widget.state.ultimaFecha}';
    final cache = _cache;
    if (cache != null && _firma == firma) return cache;

    final calculado = MotorPrediccion(datos: widget.state.datos)
        .calcular(estado: _estado, turno: _turno);
    _cache = calculado;
    _firma = firma;
    return calculado;
  }

  void _cambiarEstado(String valor) {
    setState(() {
      _estado = valor;
      final turnos = kTurnosPorState[valor] ?? const <String>['M'];
      if (!turnos.contains(_turno)) _turno = turnos.first;
    });
  }

  Future<void> _guardar() async {
    final resultado = _resultado;
    if (resultado.vacio) return;

    final prediccion = PrediccionGuardada(
      fecha: DateTime.now().toIso8601String(),
      estado: _estado,
      turno: _turno,
      ultimaFecha: resultado.ultimaFecha ?? '—',
      ordenUltimo: resultado.ordenUltimo,
      top: <int>[for (final fijo in resultado.top) fijo.fijo],
      decena: resultado.decenas.isEmpty ? null : resultado.decenas.first.digito,
      terminal:
          resultado.terminales.isEmpty ? null : resultado.terminales.first.digito,
      total: resultado.total,
    );

    await widget.state.registrarPrediccion(prediccion);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Predicción guardada en el historial.')),
    );
  }

  final Set<String> _guardadas = <String>{};

  @override
  Widget build(BuildContext context) {
    final resultado = _resultado;
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _autoGuardar(resultado));

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
      children: <Widget>[
        _filtros(),
        const SizedBox(height: 10),
        if (resultado.vacio)
          _aviso('No hay datos suficientes para esta combinación.')
        else ...<Widget>[
          _resumen(resultado),
          const SizedBox(height: 10),
          _topDiez(resultado),
          const SizedBox(height: 10),
          _porModelo(resultado),
          const SizedBox(height: 10),
          _digitos(resultado),
          const SizedBox(height: 10),
          _botonGuardar(),
          const SizedBox(height: 10),
          _detalle(resultado),
          const SizedBox(height: 10),
          _colores(resultado),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ColoresPage(state: widget.state),
                ),
              ),
              icon: const Icon(Icons.palette_outlined, size: 18),
              label: const Text('Predicción por colores y patrones'),
            ),
          ),
        ],
      ],
    );
  }

  // --- secciones -----------------------------------------------------------


  Future<void> _autoGuardar(Convergencia c) async {
    if (c.alertas.isEmpty) return;
    final firma = '$_estado|$_turno|${c.ordenUltimo}|'
        '${c.alertas.map((a) => a.titulo).join(';')}';
    if (!_guardadas.add(firma)) return;

    await widget.state.registrarPrediccion(
      PrediccionGuardada(
        fecha: DateTime.now().toIso8601String(),
        estado: _estado,
        turno: _turno,
        ultimaFecha: c.ultimaFecha ?? '—',
        ordenUltimo: c.ordenUltimo,
        top: <int>[for (final f in c.top) f.fijo],
        decena: c.decenas.isEmpty ? null : c.decenas.first.digito,
        terminal: c.terminales.isEmpty ? null : c.terminales.first.digito,
        total: c.total,
        motivo: c.alertas.map((a) => a.titulo).take(3).join(' · '),
      ),
    );
  }

  Widget _bannerAlertas(Convergencia c) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFCA5A5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.notifications_active,
                  size: 18, color: Color(0xFFDC2626)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Alertas activas (${c.alertas.length})',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF991B1B),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final alerta in c.alertas.take(4))
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    alerta.titulo,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF7F1D1D),
                    ),
                  ),
                  Text(
                    alerta.detalle,
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFF9A3412),
                    ),
                  ),
                ],
              ),
            ),
          const Text(
            'Se guardan automáticamente en el historial para esperar el resultado.',
            style: TextStyle(fontSize: 9.5, color: Color(0xFFB45309)),
          ),
        ],
      ),
    );
  }

  Widget _cuadrantes(Convergencia c) {
    return _tarjeta(
      titulo: 'Cuadrantes · últimos 30 sorteos',
      hijo: Column(
        children: <Widget>[
          for (final q in c.cuadrantes)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: 30,
                    child: Text(
                      'Q${q.numero}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: q.numero == c.cuadranteDominante
                            ? const Color(0xFFDC2626)
                            : const Color(0xFF475569),
                      ),
                    ),
                  ),
                  Text(
                    q.rango,
                    style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                  ),
                  const Spacer(),
                  Text(
                    '${q.cantidad}',
                    style: const TextStyle(fontSize: 11.5),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 46,
                    child: Text(
                      '${q.porcentaje.toStringAsFixed(1)}%',
                      textAlign: TextAlign.end,
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                  if (q.numero == c.cuadranteDominante)
                    const Icon(Icons.star, size: 14, color: Color(0xFFF59E0B))
                  else
                    const SizedBox(width: 14),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _seriesActivas(Convergencia c) {
    return _tarjeta(
      titulo: 'Series activas desde el top 10',
      hijo: c.seriesActivas.isEmpty
          ? const Text(
              'Sin series activas con los filtros actuales.',
              style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
            )
          : Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final serie in c.seriesActivas)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: serie.enCuadrante
                          ? const Color(0xFFFEF3C7)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: serie.enCuadrante
                            ? const Color(0xFFF59E0B)
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Text(
                      '${serie.rango} · ${serie.fijosEnTop} fijos'
                      '${serie.enCuadrante ? ' · Q${c.cuadranteDominante}' : ''}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _filtros() {
    return _tarjeta(
      titulo: 'Predicción por convergencia',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Cinco métodos (horario, estado, arriba, lateral izquierdo y '
            'derecho) con secuencias de 4, 3 y 2. Cada método toma la '
            'secuencia de su propia columna y los pesos se suman por fijo.',
            style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 12),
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
            onSelectionChanged: (seleccion) =>
                setState(() => _turno = seleccion.first),
          ),
        ],
      ),
    );
  }

  Widget _resumen(Convergencia c) {
    return Card(
      shape: _forma(),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(Icons.flag_outlined, size: 18, color: Color(0xFF2563EB)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Objetivo: próximo ${nombreEstado(_estado)} '
                    '${nombreTurno(_turno)}',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Se predice el sorteo que sigue después del ${c.ultimaFecha ?? '—'}. '
              'EH, ARR, LI y LD usan solo el turno; EST, todos los turnos del '
              'mismo estado.',
              style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: _metrica('${c.registrosTurno}', 'sorteos del turno'),
                ),
                Expanded(
                  child: _metrica('${c.registrosEstado}', 'sorteos del estado'),
                ),
                Expanded(child: _metrica('${c.combinaciones}', 'corridas')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _porModelo(Convergencia c) {
    return _tarjeta(
      titulo: 'Resultado por modelo',
      hijo: Column(
        children: <Widget>[
          for (final metodo in MetodoPrediccion.values)
            _filaModelo(metodo, c),
        ],
      ),
    );
  }

  Widget _filaModelo(MetodoPrediccion metodo, Convergencia c) {
    final resultados =
        c.metodos.where((r) => r.metodo == metodo).toList();
    final conDatos = resultados.where((r) => !r.vacio).toList();
    final top = conDatos.isEmpty ? null : conDatos.first;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${metodo.sigla} · ${metodo.nombre}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                top == null
                    ? 'sin coincidencias'
                    : 'sec ${top.tamanio} · '
                        '${top.entrada.map((f) => f.toString().padLeft(2, '0')).join('-')} · '
                        '${top.observaciones} obs',
                style: TextStyle(
                  fontSize: 10.5,
                  color: top == null
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF64748B),
                ),
              ),
            ],
          ),
          if (top != null) ...<Widget>[
            const SizedBox(height: 5),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final prediccion in top.predicciones.take(4))
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Text(
                      '${prediccion.etiqueta} · ${prediccion.frecuencia}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            if (top.coincidencias.isNotEmpty) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                'Coincidencias: '
                '${top.coincidencias.take(3).map((c) => "${c.fechaSecuencia}→${c.fechaPredicha} ${c.etiqueta}").join(' · ')}'
                '${top.coincidencias.length > 3 ? " …" : ""}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 9,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _topDiez(Convergencia c) {
    final maximo = c.top.isEmpty ? 1 : c.top.first.frecuencia;
    return _tarjeta(
      titulo: 'Top 10 por convergencia',
      hijo: Column(
        children: <Widget>[
          for (var i = 0; i < c.top.length; i++)
            _filaTop(i + 1, c.top[i], maximo),
        ],
      ),
    );
  }

  Widget _filaTop(int posicion, FijoConvergido fijo, int maximo) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 22,
            child: Text(
              '$posicion',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Color(0xFF94A3B8),
              ),
            ),
          ),
          Container(
            width: 44,
            padding: const EdgeInsets.symmetric(vertical: 5),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: fijo.esDoble
                  ? const Color(0xFFFEF3C7)
                  : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: fijo.esDoble
                    ? const Color(0xFFF59E0B)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            child: Text(
              fijo.etiqueta,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (fijo.senales.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Text(
                fijo.senales.join(' '),
                style: const TextStyle(
                  fontSize: 8,
                  color: Color(0xFFB45309),
                ),
              ),
            ),
          const SizedBox(width: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (fijo.frecuencia / maximo).clamp(0, 1),
                minHeight: 8,
                backgroundColor: const Color(0xFFE2E8F0),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  Color(0xFF2563EB),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 38,
            child: Text(
              '${fijo.frecuencia}',
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(
            width: 52,
            child: Text(
              '${fijo.porcentaje.toStringAsFixed(1)}%',
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF64748B),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _digitos(Convergencia c) {
    return _tarjeta(
      titulo: 'Decena y terminal con más peso',
      hijo: Row(
        children: <Widget>[
          Expanded(child: _bloqueDigitos('Decenas', c.decenas)),
          const SizedBox(width: 12),
          Expanded(child: _bloqueDigitos('Terminales', c.terminales)),
        ],
      ),
    );
  }

  Widget _bloqueDigitos(String titulo, List<ConteoDigito> lista) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          titulo,
          style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final item in lista)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Text(
                  '${item.digito} · ${item.frecuencia}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E40AF),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _botonGuardar() {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: _guardar,
        icon: const Icon(Icons.bookmark_add_outlined, size: 18),
        label: const Text('Guardar esta predicción en el historial'),
      ),
    );
  }

  Widget _detalle(Convergencia c) {
    return _tarjeta(
      titulo: 'Detalle por método',
      hijo: Column(
        children: <Widget>[
          for (final metodo in MetodoPrediccion.values)
            _expansionMetodo(
              metodo,
              c.metodos.where((r) => r.metodo == metodo).toList(),
            ),
        ],
      ),
    );
  }

  Widget _expansionMetodo(
    MetodoPrediccion metodo,
    List<ResultadoMetodo> resultados,
  ) {
    final conDatos = resultados.where((r) => !r.vacio).toList();
    final mejor = conDatos.isEmpty
        ? null
        : (conDatos.toList()
          ..sort((a, b) => b.observaciones.compareTo(a.observaciones)))
            .first;

    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 8),
      title: Text(
        '${metodo.nombre} · ${metodo.sigla}',
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        mejor == null
            ? 'Sin coincidencias'
            : 'Más peso con secuencia ${mejor.tamanio} '
                '(${mejor.observaciones} observaciones)',
        style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
      ),
      children: <Widget>[
        for (final resultado in resultados) _filaMetodo(resultado),
      ],
    );
  }

  Widget _filaMetodo(ResultadoMetodo resultado) {
    final top = resultado.predicciones.take(3).toList();
    final secuencia = resultado.entrada
        .map((fijo) => fijo.toString().padLeft(2, '0'))
        .join('-');

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 96,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Sec. ${resultado.tamanio}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                ),
                if (secuencia.isNotEmpty)
                  Text(
                    secuencia,
                    style: const TextStyle(
                      fontSize: 9.5,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: resultado.vacio
                ? Text(
                    resultado.error ?? 'Sin coincidencias',
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: Color(0xFF94A3B8),
                    ),
                  )
                : Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: <Widget>[
                      for (final p in top)
                        Text(
                          '${p.etiqueta} (${p.frecuencia})',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
          ),
          if (!resultado.vacio)
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Text(
                '${resultado.observaciones} obs',
                style: const TextStyle(
                  fontSize: 9.5,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _colores(Convergencia c) {
    if (c.reciente.isEmpty) return const SizedBox.shrink();

    return _tarjeta(
      titulo: 'Patrón de colores reciente',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Cada ficha muestra el color de la decena y del terminal del '
            'fijo, del más antiguo al más reciente.',
            style: TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (final fijo in c.reciente) _fichaColor(fijo),
            ],
          ),
        ],
      ),
    );
  }

  Widget _fichaColor(int fijo) {
    final decena = fijo ~/ 10;
    final terminal = fijo % 10;
    return Container(
      width: 42,
      padding: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: <Widget>[
          Text(
            fijo.toString().padLeft(2, '0'),
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 3),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              _punto(_colorPorDigito[decena] ?? Colors.grey),
              const SizedBox(width: 3),
              _punto(_colorPorDigito[terminal] ?? Colors.grey),
            ],
          ),
        ],
      ),
    );
  }

  Widget _punto(Color color) => Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );

  // --- piezas --------------------------------------------------------------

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
}
