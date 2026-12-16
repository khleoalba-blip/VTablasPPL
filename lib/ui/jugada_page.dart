import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../logic/auditoria.dart';
import '../logic/economia.dart';
import '../logic/rendimiento.dart';
import '../models/sorteo.dart';
import '../state/app_state.dart';

/// Pantalla de la jugada: todo lo que se puede calcular antes de poner plata.
///
/// Está ordenada de lo que más pesa a lo que menos:
///
/// 1. El pago y el ROI. Es lo único que decide si se gana o se pierde.
/// 2. La forma de la jugada: cuántos fijos para cuánta ganancia.
/// 3. El aguante de la banca.
/// 4. La auditoría del histórico, para no jugar creyendo cosas falsas.
/// 5. Lo que rindieron de verdad los métodos del motor.
class JugadaPage extends StatefulWidget {
  const JugadaPage({super.key, required this.state});

  final AppState state;

  @override
  State<JugadaPage> createState() => _JugadaPageState();
}

class _JugadaPageState extends State<JugadaPage> {
  static const Color _tinta = Color(0xFF0F172A);
  static const Color _suave = Color(0xFF64748B);
  static const Color _verde = Color(0xFF15803D);
  static const Color _rojo = Color(0xFFB91C1C);
  static const Color _ambar = Color(0xFFB45309);

  final TextEditingController _presupuesto = TextEditingController(text: '1000');
  final TextEditingController _pagoFijo = TextEditingController(text: '80');
  final TextEditingController _pagoCentena = TextEditingController(text: '400');
  final TextEditingController _banca = TextEditingController(text: '1000');
  final TextEditingController _porSorteo = TextEditingController(text: '10');

  int _fijos = 10;
  String _estado = 'FL';
  String _turno = 'M';

  ResumenAuditoria? _auditoria;
  String _firmaAuditoria = '';
  bool _auditando = false;

  ResultadoSimulacion? _simulacion;

  static const List<int> _opcionesFijos = <int>[1, 2, 5, 10, 25, 50, 100];

  @override
  void initState() {
    super.initState();
    final pago = widget.state.pago;
    _pagoFijo.text = _textoPago(pago.fijo);
    _pagoCentena.text = _textoPago(pago.centena);
  }

  @override
  void dispose() {
    _presupuesto.dispose();
    _pagoFijo.dispose();
    _pagoCentena.dispose();
    _banca.dispose();
    _porSorteo.dispose();
    super.dispose();
  }

  /// Pago que se esta escribiendo. Se usa para las cuentas sin guardarlo
  /// todavia: asi el campo no se reescribe en cada tecla.
  PagoBanca? _pagoBorrador;

  PagoBanca get _pagoVisible => _pagoBorrador ?? widget.state.pago;

  double get _presupuestoValor => double.tryParse(
        _presupuesto.text.replaceAll(',', '.').trim(),
      ) ??
      0;

  double get _bancaValor =>
      double.tryParse(_banca.text.replaceAll(',', '.').trim()) ?? 0;

  double get _porSorteoValor =>
      double.tryParse(_porSorteo.text.replaceAll(',', '.').trim()) ?? 0;

  List<String> get _turnos => kTurnosPorState[_estado] ?? const <String>['M'];

  /// Mientras se escribe no se guarda nada: solo se actualiza el borrador
  /// para que las cuentas de la pantalla sigan el numero tecleado.
  void _cambiarPago() {
    final fijo = double.tryParse(_pagoFijo.text.replaceAll(',', '.'));
    final centena = double.tryParse(_pagoCentena.text.replaceAll(',', '.'));
    setState(() {
      _pagoBorrador = PagoBanca(
        nombre: widget.state.pago.nombre,
        fijo: fijo ?? widget.state.pago.fijo,
        centena: centena ?? widget.state.pago.centena,
      );
      _simulacion = null;
    });
  }

  /// Se guarda al confirmar o al salir del campo, y solo si el valor cabe en
  /// el rango de la banca. Si no cabe, se avisa y se restaura el anterior.
  Future<void> _aplicarPago() async {
    final fijo = double.tryParse(_pagoFijo.text.replaceAll(',', '.'));
    final centena = double.tryParse(_pagoCentena.text.replaceAll(',', '.'));
    if (fijo == null || centena == null) {
      _restaurarPago();
      return;
    }
    if (fijo < 10 || fijo > 1000 || centena < 10 || centena > 10000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          duration: Duration(seconds: 3),
          content: Text('El fijo va de 10 a 1000 y la centena de 10 a 10000.'),
        ),
      );
      _restaurarPago();
      return;
    }
    final nuevo = PagoBanca(
      nombre: widget.state.pago.nombre,
      fijo: fijo,
      centena: centena,
    );
    await widget.state.setPago(nuevo);
    if (!mounted) return;
    setState(() {
      _pagoBorrador = null;
      _pagoFijo.text = _textoPago(nuevo.fijo);
      _pagoCentena.text = _textoPago(nuevo.centena);
    });
  }

  void _restaurarPago() {
    final actual = widget.state.pago;
    setState(() {
      _pagoBorrador = null;
      _pagoFijo.text = _textoPago(actual.fijo);
      _pagoCentena.text = _textoPago(actual.centena);
    });
  }

  static String _textoPago(double valor) =>
      valor == valor.roundToDouble() ? valor.toStringAsFixed(0) : valor.toStringAsFixed(1);

  // --- auditoría ------------------------------------------------------------

  ResumenAuditoria get _resumen {
    final firma = '$_estado|$_turno|${widget.state.datos.length}|'
        '${widget.state.ultimaFecha}|${_pagoVisible.fijo}';
    final cache = _auditoria;
    if (cache != null && _firmaAuditoria == firma) return cache;

    final registros = widget.state.registrosDe(_estado, _turno);
    final fijos = <int>[];
    final centenas = <int>[];
    for (final sorteo in registros) {
      final fijo = int.tryParse(sorteo.fijos.first);
      if (fijo == null) continue;
      fijos.add(fijo);
      centenas.add(_centenaDe(sorteo));
    }

    final calculado = auditarSerie(
      etiqueta: '$_estado $_turno',
      fijos: fijos,
      centenas: centenas,
      pago: _pagoVisible.fijo,
    );
    _auditoria = calculado;
    _firmaAuditoria = firma;
    return calculado;
  }

  static int _centenaDe(Sorteo sorteo) {
    final partes = sorteo.numbers.split('-');
    if (partes.length >= 3) {
      return int.tryParse(partes.first) ?? 0;
    }
    return 0;
  }

  void _simular() {
    final pago = widget.state.pago;
    setState(() {
      _simulacion = simularBanca(
        bancaInicial: _bancaValor,
        montoPorFijo: _porSorteoValor / _fijos,
        fijos: _fijos,
        sorteos: 300,
        pago: pago.fijo,
        repeticiones: 1500,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final pago = _pagoVisible;
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
      children: <Widget>[
        _cabecera(pago),
        const SizedBox(height: 10),
        _calculadora(pago),
        const SizedBox(height: 10),
        _tiposDeJugada(pago),
        const SizedBox(height: 10),
        _simulador(pago),
        const SizedBox(height: 10),
        _auditoriaCard(pago),
        const SizedBox(height: 10),
        _rendimiento(),
        const SizedBox(height: 10),
        _reglas(),
      ],
    );
  }

  // --- 1. cabecera con el pago ---------------------------------------------

  Widget _cabecera(PagoBanca pago) {
    final roi = pago.roiFijo * 100;
    final bueno = roi >= -1;
    return _tarjeta(
      titulo: 'La cuenta que manda',
      nota: 'El ROI no depende del método ni de cuántos fijos juegues: depende '
          'solo de lo que paga la banca.',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: bueno ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: bueno ? const Color(0xFFA7F3D0) : const Color(0xFFFECACA),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${porcentajeConSigno(roi)} por cada peso jugado al fijo',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: bueno ? _verde : _rojo,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Con pago ${pago.fijo.toStringAsFixed(0)}: de cada '
                  '${dinero(100)} jugados vuelven ${dinero(pago.fijo)}. '
                  'Para estar en paz haría falta un pago de '
                  '${pago.fijo < 100 ? '100' : 'más de 100'}.',
                  style: const TextStyle(fontSize: 11.5, color: _suave, height: 1.35),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: _campo(
                  clave: const Key('pagoFijo'),
                  etiqueta: 'Paga el fijo',
                  controlador: _pagoFijo,
                  sufijo: '× 1',
                  alCambiar: (_) => _cambiarPago(),
                  alConfirmar: _aplicarPago,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _campo(
                  clave: const Key('pagoCentena'),
                  etiqueta: 'Paga la centena',
                  controlador: _pagoCentena,
                  sufijo: '× 1',
                  alCambiar: (_) => _cambiarPago(),
                  alConfirmar: _aplicarPago,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              _dato('Umbral por fijo', '${(pago.umbralFijo * 100).toStringAsFixed(2)} %'),
              _dato('Máx. rentable', '${pago.coberturaMaximaRentable} fijos'),
              _dato('Para doblar', '${pago.coberturaParaDoblar} fijos'),
            ],
          ),
        ],
      ),
    );
  }

  // --- 2. calculadora de cobertura -----------------------------------------

  Widget _calculadora(PagoBanca pago) {
    final plan = armarPlan(
      fijos: _fijos,
      presupuesto: _presupuestoValor,
      pago: pago,
    );
    final filas = tablaCobertura(
      presupuesto: _presupuestoValor,
      pago: pago.fijo,
    );
    final seleccionadas = <int>[1, 2, 5, 10, 20, 25, 40, 50, 80, 100]
        .where((n) => n <= filas.length)
        .map((n) => filas[n - 1])
        .toList();

    return _tarjeta(
      titulo: 'Cuánto cubrir con cuánto',
      nota: 'Mismo presupuesto repartido entre más o menos fijos. La esperanza '
          'no cambia; cambia la forma del resultado.',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _campo(
            etiqueta: 'Presupuesto del sorteo',
            controlador: _presupuesto,
            sufijo: r'$',
            alCambiar: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (final n in _opcionesFijos)
                ChoiceChip(
                  label: Text('$n', style: const TextStyle(fontSize: 12)),
                  selected: _fijos == n,
                  onSelected: (_) => setState(() => _fijos = n),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: <Widget>[
                _linea('Costo por sorteo', dinero(plan.presupuesto)),
                _linea('Sobre cada fijo', dinero(plan.jugada.montoPorFijo)),
                _linea(
                  'Probabilidad de pegar',
                  '${plan.probabilidad.toStringAsFixed(2)} %',
                ),
                _linea(
                  'Si pega, gana',
                  dinero(plan.netoSiPega),
                  color: plan.netoSiPega >= 0 ? _verde : _rojo,
                  fuerte: true,
                ),
                _linea(
                  'Esperanza por sorteo',
                  dinero(plan.esperanza),
                  color: _rojo,
                ),
              ],
            ),
          ),
          for (final aviso in plan.avisos) ...<Widget>[
            const SizedBox(height: 8),
            _aviso(aviso, _ambar),
          ],
          const SizedBox(height: 12),
          const Text(
            'Opciones con el mismo presupuesto',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _tinta),
          ),
          const SizedBox(height: 6),
          _tablaCobertura(seleccionadas),
        ],
      ),
    );
  }

  Widget _tablaCobertura(List<FilaCobertura> filas) {
    return Column(
      children: <Widget>[
        const Row(
          children: <Widget>[
            Expanded(flex: 3, child: Text('Fijos', style: _estiloCabecera)),
            Expanded(flex: 5, child: Text('Pega', style: _estiloCabecera)),
            Expanded(flex: 6, child: Text('Si pega', style: _estiloCabecera)),
            Expanded(flex: 4, child: Text('Multiplica', style: _estiloCabecera)),
          ],
        ),
        const Divider(height: 12),
        for (final fila in filas)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: <Widget>[
                Expanded(
                  flex: 3,
                  child: Text(
                    '${fila.fijos}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: fila.fijos == _fijos ? FontWeight.w800 : FontWeight.w500,
                      color: fila.fijos == _fijos ? const Color(0xFF0E63C4) : _tinta,
                    ),
                  ),
                ),
                Expanded(
                  flex: 5,
                  child: Text(
                    '${fila.probabilidad.toStringAsFixed(2)} %',
                    style: const TextStyle(fontSize: 12, color: _suave),
                  ),
                ),
                Expanded(
                  flex: 6,
                  child: Text(
                    dinero(fila.netoSiPega),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: fila.cubreElCosto ? _verde : _rojo,
                    ),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Text(
                    '${fila.multiplicador.toStringAsFixed(2)}×',
                    style: const TextStyle(fontSize: 12, color: _suave),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // --- 3. tipos de jugada ---------------------------------------------------

  Widget _tiposDeJugada(PagoBanca pago) {
    final filas = compararTipos(pago: pago, monto: 1);
    return _tarjeta(
      titulo: 'Qué conviene jugar',
      nota: 'Todas las jugadas de fijo rinden igual por peso. La centena es la '
          'excepción: pierde el triple.',
      hijo: Column(
        children: <Widget>[
          for (final fila in filas)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          fila.tipo.nombre,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: _tinta,
                          ),
                        ),
                        Text(
                          '${fila.tipo.descripcion} '
                          '${fila.probabilidad.toStringAsFixed(2)} % de pegar.',
                          style: const TextStyle(fontSize: 10, color: _suave, height: 1.3),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: fila.conviene
                          ? const Color(0xFFFEF3C7)
                          : const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${porcentajeConSigno(fila.roi)}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: fila.conviene ? _ambar : _rojo,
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

  // --- 4. simulador ---------------------------------------------------------

  Widget _simulador(PagoBanca pago) {
    final simulacion = _simulacion;
    return _tarjeta(
      titulo: 'Cuánto aguanta la banca',
      nota: '1.500 corridas de 300 sorteos cada una, con la misma jugada. '
          'Reproducible: la misma semilla da el mismo resultado.',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: _campo(
                  etiqueta: 'Banca total',
                  controlador: _banca,
                  sufijo: r'$',
                  alCambiar: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _campo(
                  etiqueta: 'Juega por sorteo',
                  controlador: _porSorteo,
                  sufijo: r'$',
                  alCambiar: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Cubre $_fijos fijos con ${dinero(_porSorteoValor)}',
                  style: const TextStyle(fontSize: 11.5, color: _suave),
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: _simular,
                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                label: const Text('Simular'),
              ),
            ],
          ),
          if (simulacion != null) ...<Widget>[
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                _dato(
                  'Termina sin plata',
                  '${(simulacion.probRuina * 100).toStringAsFixed(0)} %',
                  color: simulacion.probRuina > 0.5 ? _rojo : _verde,
                ),
                _dato(
                  'Termina ganando',
                  '${(simulacion.probGanancia * 100).toStringAsFixed(0)} %',
                  color: simulacion.probGanancia > 0.5 ? _verde : _rojo,
                ),
                _dato(
                  'Aguanta',
                  '${simulacion.sorteosMedianosHastaRuina.toStringAsFixed(0)} sorteos',
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Divider(height: 12),
            _linea(
              'Lo más probable al final',
              dinero(simulacion.medianaFinal),
              color: simulacion.medianaFinal < _bancaValor ? _rojo : _verde,
              fuerte: true,
            ),
            _linea(
              'El 90 % central termina entre',
              '${dinero(simulacion.percentil5)} y ${dinero(simulacion.percentil95)}',
            ),
            _linea('Promedio de las 1.500 corridas', dinero(simulacion.mediaFinal)),
          ],
          const SizedBox(height: 8),
          _aviso(
            'Con ${dinero(_porSorteoValor)} por sorteo y una pérdida esperada '
            'del ${(pago.roiFijo * -100).toStringAsFixed(0)} %, la banca se '
            'consume a razón de '
            '${dinero(_porSorteoValor * -pago.roiFijo)} por sorteo. '
            'Aguantar 300 sorteos con estos números pide '
            '${dinero(_porSorteoValor * -pago.roiFijo * 300)} de colchón.',
            const Color(0xFF0E63C4),
          ),
        ],
      ),
    );
  }

  // --- 5. auditoría ----------------------------------------------------------

  Widget _auditoriaCard(PagoBanca pago) {
    final resumen = _auditoria;
    return _tarjeta(
      titulo: '¿El sorteo tiene memoria?',
      nota: 'Pruebas de hipótesis sobre el histórico completo. Un p-valor bajo '
          'en una sola prueba no basta: se corrige por comparaciones '
          '(Bonferroni).',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _estado,
                  decoration: const InputDecoration(labelText: 'Lotería'),
                  items: <DropdownMenuItem<String>>[
                    for (final estado in kEstados)
                      DropdownMenuItem<String>(
                        value: estado,
                        child: Text(nombreEstado(estado)),
                      ),
                  ],
                  onChanged: (valor) {
                    if (valor == null) return;
                    setState(() {
                      _estado = valor;
                      final turnos = kTurnosPorState[valor] ?? const <String>['M'];
                      if (!turnos.contains(_turno)) _turno = turnos.first;
                      _auditoria = null;
                      _firmaAuditoria = '';
                    });
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _turno,
                  decoration: const InputDecoration(labelText: 'Turno'),
                  items: <DropdownMenuItem<String>>[
                    for (final turno in _turnos)
                      DropdownMenuItem<String>(
                        value: turno,
                        child: Text(nombreTurno(turno)),
                      ),
                  ],
                  onChanged: (valor) {
                    if (valor == null) return;
                    setState(() {
                      _turno = valor;
                      _auditoria = null;
                      _firmaAuditoria = '';
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _auditando
                  ? null
                  : () async {
                      setState(() => _auditando = true);
                      final resultado = _resumen;
                      await Future<void>.delayed(Duration.zero);
                      if (!mounted) return;
                      setState(() {
                        _auditoria = resultado;
                        _auditando = false;
                      });
                    },
              icon: Icon(_auditando ? Icons.hourglass_top : Icons.verified_outlined,
                  size: 18),
              label: Text(_auditoria == null ? 'Auditar este turno' : 'Volver a auditar'),
            ),
          ),
          if (resumen != null && _firmaAuditoria.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: resumen.sinSesgoDemostrable
                    ? const Color(0xFFF1F5F9)
                    : const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    resumen.veredicto,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                      color: _tinta,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${resumen.registros} sorteos · ${resumen.pruebasValidas} '
                    'pruebas concluyentes · p corregido '
                    '${resumen.pMinimoCorregido.toStringAsFixed(3)} · '
                    'ventaja necesaria ${(resumen.ventajaMinima * 100).toStringAsFixed(2)} % '
                    'por fijo para empatar.',
                    style: const TextStyle(fontSize: 10, color: _suave, height: 1.35),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            for (final prueba in resumen.pruebas)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            prueba.nombre.replaceFirst('$_estado $_turno · ', ''),
                            style: const TextStyle(fontSize: 12, color: _tinta),
                          ),
                          Text(
                            prueba.detalle,
                            style: const TextStyle(fontSize: 9.5, color: _suave),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          Text(
                            prueba.concluyente
                                ? 'p = ${prueba.p.toStringAsFixed(3)}'
                                : 'p = —',
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: prueba.haySenal ? _ambar : _suave,
                            ),
                          ),
                          Text(
                            prueba.veredicto,
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontSize: 9.5,
                              color: prueba.haySenal ? _ambar : _suave,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  // --- 6. rendimiento real ---------------------------------------------------

  Widget _rendimiento() {
    final metodos = kRendimientoMetodos;
    final estrategias = kEstrategiasMedidas;
    return _tarjeta(
      titulo: 'Lo que rindió de verdad',
      nota: kAvisoRendimiento,
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Medido sobre $kSorteosAuditados sorteos · pago '
            '${kPagoMedicion.toStringAsFixed(0)} · $kFechaMedicion',
            style: const TextStyle(fontSize: 10, color: _suave),
          ),
          const SizedBox(height: 10),
          const Text(
            'Métodos del motor',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _tinta),
          ),
          const SizedBox(height: 4),
          for (final metodo in metodos)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: 34,
                    child: Text(
                      metodo.sigla,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0E63C4),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      metodo.nombre,
                      style: const TextStyle(fontSize: 11.5, color: _tinta),
                    ),
                  ),
                  Text(
                    '${metodo.primera.toStringAsFixed(2)} % '
                    '(${metodo.muestras})',
                    style: const TextStyle(fontSize: 10.5, color: _suave),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          const Text(
            'Estrategias de cobertura',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _tinta),
          ),
          const SizedBox(height: 4),
          for (final estrategia in estrategias)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          estrategia.nombre,
                          style: const TextStyle(fontSize: 11.5, color: _tinta),
                        ),
                        Text(
                          '${estrategia.acierto.toStringAsFixed(2)} % · azar '
                          '${estrategia.azar.toStringAsFixed(2)} % · z '
                          '${estrategia.z.toStringAsFixed(2)}',
                          style: const TextStyle(fontSize: 9.5, color: _suave),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    porcentajeConSigno(estrategia.roi),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: estrategia.roi >= -1 ? _verde : _rojo,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // --- 7. reglas ------------------------------------------------------------

  Widget _reglas() {
    return _tarjeta(
      titulo: 'Reglas que se sostienen con números',
      hijo: Column(
        children: <Widget>[
          for (var i = 0; i < kReglasDeOro.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 20,
                    height: 20,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      kReglasDeOro[i],
                      style: const TextStyle(fontSize: 11.5, height: 1.4, color: _tinta),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // --- piezas de interfaz ----------------------------------------------------

  static const TextStyle _estiloCabecera = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w700,
    color: _suave,
  );

  RoundedRectangleBorder _forma() => RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      );

  Widget _tarjeta({
    required String titulo,
    required Widget hijo,
    String? nota,
  }) {
    return Card(
      shape: _forma(),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              titulo,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.bold,
                color: _tinta,
              ),
            ),
            if (nota != null) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                nota,
                style: const TextStyle(fontSize: 10.5, color: _suave, height: 1.35),
              ),
            ],
            const SizedBox(height: 10),
            hijo,
          ],
        ),
      ),
    );
  }

  Widget _campo({
    Key? clave,
    required String etiqueta,
    required TextEditingController controlador,
    required ValueChanged<String> alCambiar,
    VoidCallback? alConfirmar,
    String? sufijo,
  }) {
    return TextField(
      key: clave,
      controller: controlador,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.done,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        labelText: etiqueta,
        labelStyle: const TextStyle(fontSize: 11),
        suffixText: sufijo,
        isDense: true,
      ),
      onChanged: alCambiar,
      onSubmitted: (_) => alConfirmar?.call(),
      onTapOutside: (_) {
        FocusManager.instance.primaryFocus?.unfocus();
        alConfirmar?.call();
      },
    );
  }

  Widget _dato(String titulo, String valor, {Color? color}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            titulo,
            style: const TextStyle(fontSize: 9.5, color: _suave),
          ),
          const SizedBox(height: 2),
          Text(
            valor,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: color ?? _tinta,
            ),
          ),
        ],
      ),
    );
  }

  Widget _linea(String titulo, String valor, {Color? color, bool fuerte = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              titulo,
              style: TextStyle(
                fontSize: fuerte ? 12 : 11.5,
                color: fuerte ? _tinta : _suave,
                fontWeight: fuerte ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
          Text(
            valor,
            style: TextStyle(
              fontSize: fuerte ? 13.5 : 12,
              fontWeight: fuerte ? FontWeight.w800 : FontWeight.w600,
              color: color ?? _tinta,
            ),
          ),
        ],
      ),
    );
  }

  Widget _aviso(String texto, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.info_outline, size: 15, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              texto,
              style: TextStyle(fontSize: 10.5, height: 1.35, color: color),
            ),
          ),
        ],
      ),
    );
  }
}
