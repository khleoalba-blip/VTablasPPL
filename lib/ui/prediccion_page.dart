import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../data/charadas.dart';
import '../logic/asesor.dart';
import '../logic/economia.dart';
import '../logic/medidas_vivas.dart';
import '../logic/pensador.dart';
import '../logic/plan.dart';
import '../logic/prediccion.dart';
import '../logic/rendimiento.dart';
import 'widgets/panel_alertas.dart';
import '../models/prediccion_guardada.dart';
import '../state/app_state.dart';
import 'colores_page.dart';
import 'widgets/asesor_ia_card.dart';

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

  /// Claves de los bloques de casos que están desplegados.
  final Set<String> _casosAbiertos = <String>{};

  /// Estudio del asesor, con la firma que lo produjo.
  JugadaAsesorada _asesor = JugadaAsesorada.vacia;
  String _firmaAsesor = '';

  /// Charada por número: la primera palabra representa al número.
  Map<String, List<String>>? get _charada => Charadas.porNumero;

  EficienciaViva _viva = EficienciaViva.vacia;
  bool _midiendo = false;
  String _firmaViva = '';
  List<CuadranteMedido> _cuadrantesMedidos = const <CuadranteMedido>[];

  final TextEditingController _capital = TextEditingController(text: '100');
  final TextEditingController _meta = TextEditingController(text: '1000');

  double get _capitalValor =>
      double.tryParse(_capital.text.replaceAll(',', '.').trim()) ?? 0;

  double get _metaValor =>
      double.tryParse(_meta.text.replaceAll(',', '.').trim()) ?? 0;

  @override
  void dispose() {
    _capital.dispose();
    _meta.dispose();
    super.dispose();
  }

  Convergencia? _cache;
  String _firma = '';

  List<String> get _turnos =>
      kTurnosPorState[_estado] ?? const <String>['M'];

  Convergencia get _resultado {
    final firma = '$_estado|$_turno|${widget.state.secuencia1}|'
        '${widget.state.datos.length}|${widget.state.ultimaFecha}';
    final cache = _cache;
    if (cache != null && _firma == firma) return cache;

    final calculado = MotorPrediccion(datos: widget.state.datos).calcular(
      estado: _estado,
      turno: _turno,
      tamanios: widget.state.tamaniosPrediccion,
    );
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

  /// Arma la predicción que va al historial, con la jugada principal del
  /// asesor para ese capital y esa meta. Así la tarjeta de Prdcn muestra la
  /// jugada aunque después cambien los campos.
  PrediccionGuardada _armarPrediccion(
    Convergencia c, {
    String? motivo,
    bool? secuencia1,
  }) {
    final plan = planDeJugada(
      asesor: _asesor,
      capital: _capitalValor,
      meta: _metaValor,
      pago: widget.state.pago.fijo,
    );
    return PrediccionGuardada(
      fecha: DateTime.now().toIso8601String(),
      estado: _estado,
      turno: _turno,
      ultimaFecha: c.ultimaFecha ?? '—',
      ordenUltimo: c.ordenUltimo,
      top: <int>[for (final fijo in c.top) fijo.fijo],
      decena: c.decenas.isEmpty ? null : c.decenas.first.digito,
      terminal: c.terminales.isEmpty ? null : c.terminales.first.digito,
      total: c.total,
      motivo: motivo,
      secuencia1: secuencia1 ?? widget.state.secuencia1,
      juego: plan.fijos,
      juegoPorFijo: plan.porFijo,
      juegoPremio: plan.premio,
      juegoProbabilidad: plan.probabilidad,
    );
  }

  final Set<String> _guardadas = <String>{};

  @override
  Widget build(BuildContext context) {
    final resultado = _resultado;
    _actualizarAsesor(resultado);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // En ese orden: si se autoguarda mientras la sincronización está a
      // medio camino, se cuela una segunda tarjeta del mismo sorteo.
      await _sincronizarHistorial(resultado);
      await _autoGuardar(resultado);
      _medirSiHaceFalta();
    });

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
          _jugadaRecomendada(resultado),
          const SizedBox(height: 10),
          AsesorIaCard(asesor: _asesor, estado: _estado, turno: _turno),
          if (resultado.alertas.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            _bannerAlertas(resultado),
          ],
          const SizedBox(height: 10),
          _topDiez(resultado),
          const SizedBox(height: 10),
          _cuadrantes(resultado),
          const SizedBox(height: 10),
          _seriesActivas(resultado),
          const SizedBox(height: 10),
          _eficiencia(),
          const SizedBox(height: 10),
          _digitos(resultado),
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


  /// Recalcula el estudio solo si cambió lo que lo determina.
  ///
  /// La convergencia que ya calculó la pestaña se le pasa al asesor: es la
  /// misma que muestra el top de arriba —así no hay dos motores diciendo cosas
  /// distintas— y ahorra recalcular los 66 000 sorteos.
  void _actualizarAsesor(Convergencia resultado) {
    final firma = '$_estado|$_turno|${widget.state.secuencia1}|'
        '${widget.state.datos.length}|${widget.state.reglas.length}';
    if (firma == _firmaAsesor) return;
    _firmaAsesor = firma;
    _asesor = asesorar(
      datos: widget.state.datos,
      estado: _estado,
      turno: _turno,
      secuencia1: widget.state.secuencia1,
      convergencia: resultado.vacio ? null : resultado,
      colorDe: widget.state.colorDe,
      charada: _charada,
    );
  }

  /// Si ya hay una predicción guardada de este sorteo y el interruptor de
  /// secuencia 1 cambió, se reemplaza por la nueva. Si no, no toca nada: el
  /// historial no se llena de versiones repetidas.
  Future<void> _sincronizarHistorial(Convergencia c) async {
    if (c.vacio || c.top.isEmpty) return;
    final actual = widget.state.secuencia1;

    PrediccionGuardada? desfasada;
    for (final p in widget.state.historial) {
      if (p.estado == _estado &&
          p.turno == _turno &&
          p.ordenUltimo == c.ordenUltimo &&
          p.secuencia1 != actual) {
        desfasada = p;
        break;
      }
    }
    if (desfasada == null) return;

    await widget.state.reemplazarPrediccionDelSorteo(
      _armarPrediccion(c, motivo: desfasada.motivo, secuencia1: actual),
    );
  }

  /// Guarda la predicción del sorteo en Prdcn, haya alerta o no.
  ///
  /// Antes solo se guardaba cuando saltaba una señal y, para lo demás, había
  /// un botón. Ahora el registro es el mismo que ve la pestaña: al abrirla,
  /// esa lotería y ese turno quedan anotados con su jugada y su resultado.
  Future<void> _autoGuardar(Convergencia c) async {
    if (c.vacio || c.top.isEmpty) return;
    final firma = '$_estado|$_turno|${c.ordenUltimo}|'
        '${c.alertas.map((a) => a.titulo).join(';')}';
    if (!_guardadas.add(firma)) return;

    // Si ya hay una predicción de este mismo sorteo en el historial, no se
    // vuelve a agregar al entrar de nuevo a la pestaña.
    final yaGuardada = widget.state.historial.any(
      (p) =>
          p.estado == _estado &&
          p.turno == _turno &&
          p.ordenUltimo == c.ordenUltimo &&
          p.secuencia1 == widget.state.secuencia1,
    );
    if (yaGuardada) return;

    final motivo = c.alertas.isEmpty
        ? null
        : c.alertas.map((a) => a.titulo).take(3).join(' · ');
    await widget.state.registrarPrediccion(
      _armarPrediccion(c, motivo: motivo),
    );

    if (mounted && c.alertas.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          content: Text('Nueva alerta: ${c.alertas.first.titulo}'),
          action: SnackBarAction(
            label: 'Ver',
            onPressed: () => mostrarPanelAlertas(context, widget.state),
          ),
        ),
      );
    }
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
    final medidas = _cuadrantesMedidos;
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
          if (medidas.isNotEmpty) ...<Widget>[
            const Divider(height: 18),
            const Text(
              '¿Sirve jugar el cuadrante dominante? Probado con varias ventanas '
              'sobre esta misma serie:',
              style: TextStyle(fontSize: 10.5, height: 1.35),
            ),
            const SizedBox(height: 6),
            for (final m in medidas)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: <Widget>[
                    SizedBox(
                      width: 58,
                      child: Text(
                        '${m.ventana} sorteos',
                        style: const TextStyle(fontSize: 10.5),
                      ),
                    ),
                    Text(
                      '${m.acierto.toStringAsFixed(2)} %',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'z ${m.z.toStringAsFixed(2)} · ${m.veredicto}',
                        style: const TextStyle(
                          fontSize: 9.5,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ),
                    Text(
                      '${m.cortes}',
                      style: const TextStyle(
                        fontSize: 9,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 4),
            const Text(
              'El azar es 25 %. Ninguna ventana se aparta de él de forma '
              'sostenida: elegir la ventana después de ver el resultado es la '
              'forma más fácil de inventar una ventaja.',
              style: TextStyle(
                fontSize: 9.5,
                height: 1.35,
                color: Color(0xFF94A3B8),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _seriesActivas(Convergencia c) {
    final serie = c.seriePrincipal;

    return _tarjeta(
      titulo: 'Serie sugerida',
      hijo: serie == null
          ? const Text(
              'Sin serie con los filtros actuales.',
              style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        serie.rango,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${serie.fijosEnTop} fijos en el top 10 · peso ${serie.peso}'
                        '${serie.enCuadrante ? ' · cuadrante Q${c.cuadranteDominante}' : ''}',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Es la única decena que se sugiere con los filtros actuales.',
                  style: TextStyle(fontSize: 9.5, color: Color(0xFF94A3B8)),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    for (var f = serie.decena * 10; f < serie.decena * 10 + 10; f++)
                      Container(
                        width: 34,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Text(
                          f.toString().padLeft(2, '0'),
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
    );
  }


  Widget _eficiencia() {
    final azarPrimera = 1.0;
    final azarTop3 = 3.0;

    return _tarjeta(
      titulo: 'Eficiencia medida ahora',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (_midiendo)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Midiendo sobre los últimos sorteos…',
                    style: TextStyle(fontSize: 11),
                  ),
                ],
              ),
            )
          else if (!_viva.hayDatos)
            const Text(
              'Todavía no hay datos suficientes para medir.',
              style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
            )
          else ...<Widget>[
            _lineaMedida(
              'Primer fijo',
              _viva.primera,
              azarPrimera,
            ),
            const SizedBox(height: 4),
            _lineaMedida('Entre los tres primeros', _viva.top3, azarTop3),
            const SizedBox(height: 6),
            Text(
              'Medido sobre ${_viva.cortes} cortes de $_estado $_turno '
              '(${_viva.desde} a ${_viva.hasta}), con el motor de esta '
              'pantalla. Azar: 1 % y 3 %.',
              style: const TextStyle(
                fontSize: 10,
                height: 1.35,
                color: Color(0xFF64748B),
              ),
            ),
          ],
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: <Widget>[
              TextButton.icon(
                onPressed: () => _panelEficiencia(),
                icon: const Icon(Icons.bar_chart, size: 17),
                label: const Text('Por método'),
              ),
              TextButton.icon(
                onPressed: _midiendo
                    ? null
                    : () {
                        _firmaViva = '';
                        setState(() {});
                        _medirSiHaceFalta();
                      },
                icon: const Icon(Icons.refresh, size: 17),
                label: const Text('Medir de nuevo'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _lineaMedida(String titulo, double valor, double azar) {
    final diferencia = valor - azar;
    final color = diferencia.abs() < azar * 0.35
        ? const Color(0xFF475569)
        : (diferencia > 0 ? const Color(0xFF16A34A) : const Color(0xFFDC2626));
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            titulo,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
        Text(
          '${valor.toStringAsFixed(2)} %',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          'azar ${azar.toStringAsFixed(0)} %',
          style: const TextStyle(fontSize: 9.5, color: Color(0xFF94A3B8)),
        ),
      ],
    );
  }

  void _panelEficiencia() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.92,
        minChildSize: 0.4,
        builder: (context, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: <Widget>[
            const Text(
              'Eficiencia real por método',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text(
              'Porcentaje de acierto medido al repetir la jugada en cada sorteo '
              'del histórico. "Primera" es su fijo más fuerte; "top 3", sus tres '
              'primeros.',
              style: TextStyle(fontSize: 11, height: 1.4, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 14),
            for (final metodo in kRendimientoMetodos) ...<Widget>[
              Row(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      metodo.sigla,
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      metodo.nombre,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '${metodo.primera.toStringAsFixed(1)} % · '
                    'top3 ${metodo.top3.toStringAsFixed(1)} %',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (metodo.primera / 5).clamp(0.0, 1.0),
                  minHeight: 6,
                  backgroundColor: const Color(0xFFE2E8F0),
                ),
              ),
              const SizedBox(height: 12),
            ],
            const Divider(),
            const SizedBox(height: 6),
            Text(
              'Referencia: un fijo al azar acierta el 1 %. Medidos sobre '
              '64.032 sorteos, estos métodos aciertan entre 0,91 % y 1,03 %: '
              'no superan al azar. La pestaña Jugada muestra esa medición '
              'completa.',
              style: const TextStyle(
                fontSize: 11,
                height: 1.4,
                color: Color(0xFFB45309),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filtros() {
    return _tarjeta(
      titulo: 'Predicción por convergencia',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            widget.state.secuencia1
                ? 'Cinco métodos (horario, estado, arriba, lateral izquierdo y '
                  'derecho) con secuencias de 4, 3, 2 y 1. La de un solo fijo '
                  'aporta las diez coincidencias de mayor peso.'
                : 'Cinco métodos (horario, estado, arriba, lateral izquierdo y '
                  'derecho) con secuencias de 4, 3 y 2. Cada método toma la '
                  'secuencia de su propia columna y los pesos se suman por fijo.',
            style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 6),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            value: widget.state.secuencia1,
            title: const Text(
              'Incluir secuencia 1',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
            subtitle: const Text(
              'Suma la coincidencia de un solo fijo. Arranca apagada.',
              style: TextStyle(fontSize: 10.5),
            ),
            onChanged: (valor) => widget.state.setSecuencia1(valor),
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

  /// Mide de verdad el acierto del motor sobre los últimos sorteos. Se hace
  /// una sola vez por combinación y se guarda en memoria: recalcularlo en cada
  /// reconstrucción sería carísimo.
  void _medirSiHaceFalta() {
    if (!mounted || _midiendo) return;
    final firma = '$_estado|$_turno|${widget.state.datos.length}|'
        '${widget.state.ultimaFecha}|${widget.state.secuencia1}';
    if (firma == _firmaViva) return;
    _firmaViva = firma;
    _midiendo = true;
    setState(() {});

    // Se deja respirar a la interfaz antes de recorrer el histórico.
    Future<void>.delayed(const Duration(milliseconds: 30), () {
      if (!mounted) return;
      final datos = widget.state.datos;
      final estado = _estado;
      final turno = _turno;
      final viva = medirEficienciaViva(
        datos: datos,
        estado: estado,
        turno: turno,
      );
      final fijos = fijosDe(datos, estado, turno);
      final cuadrantes = medirCuadrantes(fijos);
      if (!mounted) return;
      setState(() {
        _viva = viva;
        _cuadrantesMedidos = cuadrantes;
        _midiendo = false;
      });
    });
  }

  /// El asesor: estudia con todas las herramientas y propone jugadas.
  ///
  /// Capital y meta se pueden escribir siempre. Antes, al vaciar el capital (o
  /// poner una meta igual), la tarjeta reemplazaba todo por un texto y los
  /// campos desaparecían: había que cerrar la app para volver a escribir.
  Widget _jugadaRecomendada(Convergencia c) {
    final asesor = _asesor;
    final capital = _capitalValor;
    final meta = _metaValor;
    final pago = widget.state.pago.fijo;

    final campos = Row(
      children: <Widget>[
        Expanded(
          child: TextField(
            controller: _capital,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Capital',
              isDense: true,
              labelStyle: TextStyle(fontSize: 11),
            ),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            onChanged: (_) => setState(() {}),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: _meta,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Meta',
              isDense: true,
              labelStyle: TextStyle(fontSize: 11),
            ),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            onChanged: (_) => setState(() {}),
          ),
        ),
      ],
    );

    Widget aviso(String texto) => Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(
            texto,
            style: const TextStyle(
              fontSize: 11.5,
              height: 1.35,
              color: Color(0xFF64748B),
            ),
          ),
        );

    return _tarjeta(
      titulo: 'Jugada recomendada',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'El asesor mira todo lo que ya calcula la app —convergencia de los '
            'cinco métodos, puntaje FFG, fijos críticos, frecuencia, atraso, '
            'racha corta, decena y terminal dominantes, cuadrantes y color— y '
            'le suma el estudio del bolitero: posiciones atrasadas, dobles, '
            'los dígitos en cuatro ventanas (3 meses, año, 3 a 5 años y todo '
            'el historial), el mismo mes y la misma semana de años anteriores, '
            'y la charada del último fijo con sus sucesores medidos. Después '
            'agrupa los aportes por familias de señales. No son fuentes estadísticamente independientes ni probabilidades de acierto.',
            style: TextStyle(fontSize: 10.5, height: 1.35),
          ),
          const SizedBox(height: 10),
          campos,
          if (asesor.vacio)
            aviso('No hay datos suficientes para estudiar esta serie.')
          else ...<Widget>[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                _sello('${asesor.fuentes} familias'),
                _sello('consenso ${asesor.consenso}/${asesor.fuentes} familias'),
                _sello('consenso ${asesor.fuerza}'),
                _sello('corte ${asesor.corte} fijos'),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Estudio sobre ${asesor.totalSorteos} sorteos '
              '(${asesor.periodo}). Cuadrante medido a '
              '${asesor.cuadranteVentana} sorteos'
              '${asesor.cuadranteZ > 0 ? ' · z ${asesor.cuadranteZ.toStringAsFixed(1)}' : ''}.',
              style: const TextStyle(
                fontSize: 10,
                height: 1.35,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Aportes: ${asesor.detalleFuentes.join(' · ')}.',
              style: const TextStyle(
                fontSize: 9.5,
                height: 1.4,
                color: Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Fijos incluidos en el corte (${asesor.recomendados.length})',
              style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final f in asesor.recomendados)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: f.fuentes >= 3
                          ? const Color(0xFF0E63C4)
                          : const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: f.fuentes >= 3
                            ? const Color(0xFF0E63C4)
                            : const Color(0xFFBFDBFE),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          f.etiqueta,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: f.fuentes >= 3
                                ? Colors.white
                                : const Color(0xFF1D4ED8),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${f.fuentes}/${asesor.fuentes}',
                          style: TextStyle(
                            fontSize: 8.5,
                            color: f.fuentes >= 3
                                ? Colors.white70
                                : const Color(0xFF3B82F6),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Por qué: ${asesor.top.first.razones.join(' · ')}',
              style: const TextStyle(
                fontSize: 9.5,
                height: 1.4,
                color: Color(0xFF94A3B8),
              ),
            ),
            if (asesor.ultimoFijo != null) ...<Widget>[
              const SizedBox(height: 10),
              _charadaDelUltimo(asesor),
            ],
            const SizedBox(height: 12),
            _tablaJugadas(asesor, capital: capital, meta: meta, pago: pago),
            const SizedBox(height: 12),
            _planDelAsesor(
              asesor,
              capital: capital,
              meta: meta,
              pago: pago,
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'Cada peso jugado devuelve ${(pago / 100).toStringAsFixed(2)}: la '
            'esperanza de cualquier cobertura es '
            '${porcentajeConSigno((pago / 100 - 1) * 100)}. Que varias fuentes '
            'coincidan hace la jugada reproducible, no más probable.',
            style: const TextStyle(
              fontSize: 10,
              height: 1.35,
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  /// Muestra la charada por número y las transiciones medidas en el historial.
  Widget _charadaDelUltimo(JugadaAsesorada asesor) =>
      _TarjetaCharada(asesor: asesor, palabras: Charadas.porNumero);

  /// La jugada concreta que deja el asesor: los fijos que entran, cuánto va
  /// en cada uno y cuántos de ellos tienen tres familias o más.
  Widget _planDelAsesor(
    JugadaAsesorada asesor, {
    required double capital,
    required double meta,
    required double pago,
  }) {
    final plan = planDeJugada(
      asesor: asesor,
      capital: capital,
      meta: meta,
      pago: pago,
    );
    if (plan.sinJugada) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.assignment_turned_in,
                  size: 14, color: Color(0xFF0E63C4)),
              const SizedBox(width: 5),
              const Expanded(
                child: Text(
                  'Jugada del asesor',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              Text(
                '${dinero(plan.porFijo)} × ${plan.cantidad}',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0E63C4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 5,
            runSpacing: 5,
            children: <Widget>[
              for (var i = 0; i < plan.fijos.length; i++)
                _chipPlan(
                  plan.fijos[i],
                  fuertes: asesor.ranking[i].fuentes >= 3,
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${plan.fuertes} de ${plan.cantidad} fijos con tres familias o '
            'más. Si pega uno: ${dinero(plan.premio)}. '
            '${plan.probabilidad.toStringAsFixed(1)} % de llegar a la meta '
            '(cota ${plan.cota.toStringAsFixed(1)} %).',
            style: const TextStyle(
              fontSize: 9.5,
              height: 1.4,
              color: Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }

  /// Un fijo del plan: azul lleno si lo sostienen tres fuentes o más.
  Widget _chipPlan(int fijo, {required bool fuertes}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: fuertes ? const Color(0xFF0E63C4) : Colors.white,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: fuertes ? const Color(0xFF0E63C4) : const Color(0xFFCBD5E1),
        ),
      ),
      child: Text(
        fijo.toString().padLeft(2, '0'),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: fuertes ? Colors.white : const Color(0xFF334155),
        ),
      ),
    );
  }

  /// Las tres coberturas de siempre y la que pide la cuenta.
  Widget _tablaJugadas(
    JugadaAsesorada asesor, {
    required double capital,
    required double meta,
    required double pago,
  }) {
    if (capital <= 0 || meta <= 0) {
      return const Text(
        'Poné un capital y una meta mayores que cero para ver los montos.',
        style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
      );
    }
    if (capital >= meta) {
      return const Text(
        'Con ese capital ya llegaste a la meta: no hace falta jugar. '
        'Subí la meta para ver una jugada.',
        style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
      );
    }

    final techo = techoParaMeta(capital: capital, meta: meta, pago: pago);
    final elegidos = asesor.top;
    final maximo = elegidos.length;
    final recomendada = techo.fijos.clamp(1, maximo);

    final coberturas = <int>{
      3.clamp(1, maximo),
      5.clamp(1, maximo),
      10.clamp(1, maximo),
      recomendada,
    }.toList()
      ..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: const <Widget>[
            Expanded(
              flex: 4,
              child: Text(
                'Fijos',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
            Expanded(
              flex: 5,
              child: Text(
                'En cada uno',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
            Expanded(
              flex: 5,
              child: Text(
                'Si pega',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                'Prob.',
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
          ],
        ),
        for (final n in coberturas)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: <Widget>[
                Expanded(
                  flex: 4,
                  child: Text(
                    n == recomendada ? '$n ★' : '$n',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: n == recomendada
                          ? FontWeight.w800
                          : FontWeight.w500,
                      color: n == recomendada
                          ? const Color(0xFF0E63C4)
                          : null,
                    ),
                  ),
                ),
                Expanded(
                  flex: 5,
                  child: Text(
                    dinero(capital / n),
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
                Expanded(
                  flex: 5,
                  child: Text(
                    dinero(capital / n * pago),
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    '$n %',
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        Text(
          'La cuenta pide $recomendada fijos: ${dinero(capital / recomendada)} '
          'en cada uno de los ${asesor.top.take(recomendada).map((f) => f.etiqueta).join(', ')}. '
          'Probabilidad de llegar a ${dinero(meta)}: '
          '${techo.probabilidad.toStringAsFixed(1)} % '
          '(techo teórico ${techo.cota.toStringAsFixed(1)} %).',
          style: const TextStyle(
            fontSize: 11.5,
            height: 1.4,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (recomendada < techo.fijos) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            'La cuenta pedía ${techo.fijos} fijos; el estudio solo sostiene '
            '$maximo con votos. Cubrir más no mejora la probabilidad de llegar.',
            style: const TextStyle(
              fontSize: 10,
              height: 1.35,
              color: Color(0xFFB45309),
            ),
          ),
        ],
      ],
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
            Row(
              children: <Widget>[
                const Icon(
                  Icons.event_outlined,
                  size: 13,
                  color: Color(0xFF0E63C4),
                ),
                const SizedBox(width: 5),
                Text(
                  _paraTexto(c),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0E63C4),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'después del ${c.ultimaFecha ?? '—'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'EH, ARR, LI y LD usan solo el turno; EST, todos los turnos del '
              'mismo estado.',
              style: TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 12),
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

  /// El día que se predice: el siguiente al último sorteo usado.
  String _paraTexto(Convergencia c) {
    final partes = (c.ultimaFecha ?? '').split('/');
    if (partes.length != 3) return 'Próximo sorteo';
    final dia = int.tryParse(partes[0]);
    final mes = int.tryParse(partes[1]);
    final anio = int.tryParse(partes[2]);
    if (dia == null || mes == null || anio == null) return 'Próximo sorteo';
    final fecha = DateTime(anio < 100 ? 2000 + anio : anio, mes, dia)
        .add(const Duration(days: 1));
    return 'Para ${fecha.day.toString().padLeft(2, '0')}/'
        '${fecha.month.toString().padLeft(2, '0')}';
  }

  /// Pastilla chica para el resumen del estudio.
  Widget _sello(String texto) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFEFF6FF),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFBFDBFE)),
        ),
        child: Text(
          texto,
          style: const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1D4ED8),
          ),
        ),
      );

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

  Widget _detalle(Convergencia c) {
    return _tarjeta(
      titulo: 'Detalle por método',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Cada método busca su propia secuencia en su columna y reparte '
            'peso entre los fijos que aparecieron después del mismo patrón.',
            style: TextStyle(
              fontSize: 10.5,
              height: 1.4,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 10),
          for (final metodo in MetodoPrediccion.values)
            _bloqueMetodo(
              metodo,
              c.metodos.where((r) => r.metodo == metodo).toList(),
            ),
        ],
      ),
    );
  }

  Widget _bloqueMetodo(
    MetodoPrediccion metodo,
    List<ResultadoMetodo> resultados,
  ) {
    RendimientoMetodo? rendimiento;
    for (final item in kRendimientoMetodos) {
      if (item.sigla == metodo.sigla) {
        rendimiento = item;
        break;
      }
    }

    final conDatos = resultados.where((r) => !r.vacio).toList();
    final mejor = conDatos.isEmpty
        ? null
        : (conDatos.toList()
              ..sort((a, b) => b.observaciones.compareTo(a.observaciones)))
            .first;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              borderRadius: BorderRadius.vertical(top: Radius.circular(9)),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    metodo.sigla,
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        metodo.nombre,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        metodo.descripcion,
                        style: const TextStyle(
                          fontSize: 9.5,
                          height: 1.35,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      Text(
                        'paso ${metodo.paso} · '
                        '${mejor == null ? 'sin coincidencias' : '${mejor.observaciones} observaciones'}',
                        style: const TextStyle(
                          fontSize: 9.5,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
                if (rendimiento != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text(
                        '${rendimiento.primera.toStringAsFixed(1)} %',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const Text(
                        'acierto medido',
                        style: TextStyle(
                          fontSize: 8.5,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (final resultado in resultados)
                  _secuenciaDetalle(resultado),
                if (rendimiento != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Azar: 1 % con un fijo · '
                      '${rendimiento.top3.toStringAsFixed(1)} % entre los tres '
                      'primeros (${rendimiento.muestras} casos).',
                      style: const TextStyle(
                        fontSize: 9,
                        height: 1.35,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _secuenciaDetalle(ResultadoMetodo resultado) {
    final entrada = resultado.entrada
        .map((fijo) => fijo.toString().padLeft(2, '0'))
        .join(' · ');
    final clave = '${resultado.metodo.sigla}|${resultado.tamanio}';
    final abierto = _casosAbiertos.contains(clave);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                'Secuencia ${resultado.tamanio}',
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF475569),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  entrada.isEmpty ? '—' : entrada,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (resultado.vacio)
            Text(
              resultado.error ?? 'Sin coincidencias para esta secuencia.',
              style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
            )
          else ...<Widget>[
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final prediccion in resultado.predicciones)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFBFDBFE)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          prediccion.etiqueta,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1D4ED8),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${prediccion.frecuencia}',
                          style: const TextStyle(
                            fontSize: 9.5,
                            color: Color(0xFF3B82F6),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            if (resultado.coincidencias.isNotEmpty) ...<Widget>[
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    minimumSize: const Size(0, 26),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () {
                    setState(() {
                      if (!_casosAbiertos.remove(clave)) {
                        _casosAbiertos.add(clave);
                      }
                    });
                  },
                  icon: Icon(
                    abierto ? Icons.expand_less : Icons.expand_more,
                    size: 15,
                  ),
                  label: Text(
                    abierto
                        ? 'Ocultar los ${resultado.coincidencias.length} casos'
                        : 'Ver los ${resultado.coincidencias.length} casos',
                    style: const TextStyle(fontSize: 10),
                  ),
                ),
              ),
              if (abierto)
                Text(
                  resultado.coincidencias
                      .map((c) =>
                          '${c.fechaSecuencia}→${c.fechaPredicha} ${c.etiqueta}')
                      .join('  ·  '),
                  style: const TextStyle(
                    fontSize: 9,
                    height: 1.4,
                    color: Color(0xFF94A3B8),
                  ),
                ),
            ],
          ],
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

/// La charada del último fijo, con datos reales: cada sucesor con su número,
/// su palabra de la charada por número y un botón para ver las otras palabras
/// de ese número. Se usa la charada por número, no la cadena de los extras.
class _TarjetaCharada extends StatefulWidget {
  const _TarjetaCharada({required this.asesor, this.palabras});

  final JugadaAsesorada asesor;

  /// Charada por número: de cada número, todas sus palabras.
  final Map<String, List<String>>? palabras;

  @override
  State<_TarjetaCharada> createState() => _TarjetaCharadaState();
}

class _TarjetaCharadaState extends State<_TarjetaCharada> {
  /// Números con las otras palabras desplegadas.
  final Set<String> _abiertos = <String>{};

  @override
  Widget build(BuildContext context) {
    final asesor = widget.asesor;
    final transicion = asesor.transicion;
    final palabra = asesor.ultimoPalabra;
    final sucesores = transicion?.sucesores ?? const <Sucesor>[];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Después del ${asesor.ultimoFijo}'
            '${palabra == null || palabra.isEmpty ? '' : ' $palabra'}',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          if (sucesores.isEmpty)
            const Text(
              'Todavía no hay repeticiones suficientes de ese fijo para medir '
              'qué sale detrás.',
              style: TextStyle(fontSize: 10, height: 1.35, color: Color(0xFF64748B)),
            )
          else ...<Widget>[
            const SizedBox(height: 3),
            Text(
              'De ${transicion!.total} veces que salió, lo que se repitió '
              'detrás:',
              style: const TextStyle(
                fontSize: 10,
                height: 1.4,
                color: Color(0xFF334155),
              ),
            ),
            const SizedBox(height: 4),
            for (final sucesor in sucesores) _fila(sucesor),
            const SizedBox(height: 3),
            const Text(
              'Es una transición contada, no una regla: sirve para leer la '
              'jugada como se lee en la calle, no para creer que se repite.',
              style: TextStyle(fontSize: 9.5, height: 1.35, color: Color(0xFF94A3B8)),
            ),
          ],
        ],
      ),
    );
  }

  /// Una fila: el número, su palabra, las veces y el botón de las otras
  /// palabras.
  Widget _fila(Sucesor sucesor) {
    final numero = sucesor.etiqueta;
    final todas = widget.palabras?[numero] ?? const <String>[];
    final palabra = todas.isEmpty ? '' : todas.first;
    final otras = todas.length > 1 ? todas.sublist(1) : const <String>[];
    final abierto = _abiertos.contains(numero);

    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 28,
                padding: const EdgeInsets.symmetric(vertical: 2),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Text(
                  numero,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1D4ED8),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  palabra.isEmpty ? '—' : palabra,
                  style: const TextStyle(
                    fontSize: 10.5,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '${sucesor.veces}×',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF64748B),
                ),
              ),
              if (otras.isNotEmpty)
                InkWell(
                  key: ValueKey<String>('otras-palabras-$numero'),
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() {
                    if (!_abiertos.remove(numero)) _abiertos.add(numero);
                  }),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      abierto ? Icons.expand_less : Icons.expand_more,
                      size: 16,
                      color: const Color(0xFF0E63C4),
                    ),
                  ),
                ),
            ],
          ),
          if (abierto)
            Padding(
              padding: const EdgeInsets.only(left: 34, top: 2, bottom: 2),
              child: Wrap(
                spacing: 4,
                runSpacing: 4,
                children: <Widget>[
                  for (final otra in otras)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Text(
                        otra,
                        style: const TextStyle(
                          fontSize: 9.5,
                          color: Color(0xFF334155),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
