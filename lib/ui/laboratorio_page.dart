import 'package:flutter/material.dart';

import '../logic/economia.dart';
import '../logic/laboratorio_medido.dart';
import '../logic/plan.dart';
import 'widgets/backtest_asesor_card.dart';
import '../state/app_state.dart';

/// Laboratorio: las dos herramientas que sí pueden mejorar una jugada.
///
/// 1. **El buscador de métodos.** Cuarenta familias de métodos medidas con la
///    misma vara, en la ventana de años que se elija, con corrección por
///    falsos descubrimientos. Si algo funciona, aparece; si no, se ve lo que se
///    probó y hasta dónde puede ver la ventana.
/// 2. **El optimizador de estrategia.** Con un capital y una meta, cuál es la
///    cobertura que maximiza la probabilidad de llegar y cuál es el techo
///    matemático que nadie puede cruzar.
///
/// Las dos cosas están separadas a propósito: la primera busca acertar más, la
/// segunda saca lo máximo de lo que ya se puede calcular. La app no mezcla una
/// con la otra para que ninguna herede el prestigio de la otra.
class LaboratorioPage extends StatefulWidget {
  const LaboratorioPage({super.key, required this.state});

  final AppState state;

  @override
  State<LaboratorioPage> createState() => _LaboratorioPageState();
}

class _LaboratorioPageState extends State<LaboratorioPage> {
  static const Color _tinta = Color(0xFF0F172A);
  static const Color _suave = Color(0xFF64748B);
  static const Color _verde = Color(0xFF15803D);
  static const Color _rojo = Color(0xFFB91C1C);
  static const Color _ambar = Color(0xFFB45309);

  final TextEditingController _capital = TextEditingController(text: '100');
  final TextEditingController _meta = TextEditingController(text: '1000');

  int _ventana = 0;
  List<EstrategiaComparada>? _comparacion;

  @override
  void initState() {
    super.initState();
    _capital.addListener(_refrescar);
    _meta.addListener(_refrescar);
  }

  @override
  void dispose() {
    _capital.dispose();
    _meta.dispose();
    super.dispose();
  }

  void _refrescar() {
    if (!mounted) return;
    setState(() {
      _comparacion = null;
    });
  }

  double get _capitalValor =>
      double.tryParse(_capital.text.replaceAll(',', '.').trim()) ?? 0;

  double get _metaValor =>
      double.tryParse(_meta.text.replaceAll(',', '.').trim()) ?? 0;

  double get _pago => widget.state.pago.fijo;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.state,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
          children: <Widget>[
            _intro(),
            const SizedBox(height: 10),
            _estrategia(),
            const SizedBox(height: 10),
            _comparacionCard(),
            const SizedBox(height: 10),
            BacktestAsesorCard(state: widget.state),
            const SizedBox(height: 10),
            _buscador(),
            const SizedBox(height: 10),
            _notaVentana(),
          ],
        );
      },
    );
  }

  // --- introducción ---------------------------------------------------------

  Widget _intro() {
    return _tarjeta(
      titulo: 'Qué hay aquí',
      nota: 'Dos herramientas distintas. Ninguna promete adivinar el sorteo; '
          'las dos miden antes de opinar.',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _punto(
            'Buscador de métodos',
            'Cuarenta formas de ordenar los fijos, medidas todas igual, en la '
            'ventana de años que elijas. Con corrección por la cantidad de '
            'intentos.',
          ),
          const SizedBox(height: 8),
          _punto(
            'Estrategia óptima',
            'Con tu capital y tu meta: cuántos fijos cubrir para tener la '
            'mayor probabilidad de llegar, y el techo que no se puede cruzar.',
          ),
        ],
      ),
    );
  }

  // --- estrategia -----------------------------------------------------------

  Widget _estrategia() {
    final techo = techoParaMeta(
      capital: _capitalValor,
      meta: _metaValor,
      pago: _pago,
    );

    return _tarjeta(
      titulo: 'Estrategia: capital, meta y cobertura',
      nota: 'Con pago por debajo de 100 ninguna estrategia puede superar '
          'capital/meta. Dentro de ese techo, la cobertura óptima sí se puede '
          'calcular.',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: _campo('Capital', _capital, sufijo: '\$'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _campo('Meta', _meta, sufijo: '\$'),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 74,
                child: _campo(
                  'Pago',
                  TextEditingController(text: _pago.toStringAsFixed(0)),
                  habilitado: false,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (techo.yaLlegaste)
            _aviso(
              'Tu capital ya alcanza la meta. No hay nada que jugar: jugar '
              'solo puede bajarlo.',
              _verde,
            )
          else ...<Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'La cobertura que más te acerca',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: _suave,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${techo.fijos} fijos · '
                    '${techo.probabilidad.toStringAsFixed(2)} % de llegar',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: _tinta,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Todo el capital a un solo tiro, '
                    '${dinero(techo.montoPorFijo)} por fijo. Si pega, '
                    'devuelve ${dinero(techo.premio)}.',
                    style: const TextStyle(fontSize: 11, color: _suave, height: 1.35),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _linea('Techo matemático (capital/meta)',
                '${techo.cota.toStringAsFixed(2)} %'),
            _linea('Lo que se lleva la banca', porcentajeConSigno(
                -techo.perdidoPorComision)),
            _linea(
              'Probabilidad por cada 1.000 intentos',
              '${(techo.probabilidad * 10).round()} de 1.000',
              color: _ambar,
            ),
            const SizedBox(height: 8),
            Text(
              'Jugar más sorteos con menos fijos no mejora esto: '
              '${porcentajeConSigno(-(100 - _pago))} de comisión se paga en '
              'cada tiro, y haría falta acertar varias veces seguidas.',
              style: const TextStyle(fontSize: 11, color: _suave, height: 1.35),
            ),
          ],
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 8),
          const Text(
            'Otras metas con el mismo capital',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: _suave,
            ),
          ),
          const SizedBox(height: 6),
          if (_capitalValor > 0)
            for (final factor in <int>[2, 5, 10])
              _filaMeta(techoParaMeta(
                capital: _capitalValor,
                meta: _capitalValor * factor,
                pago: _pago,
              ), factor),
        ],
      ),
    );
  }

  Widget _filaMeta(TechoMeta techo, int factor) {
    final etiqueta = factor == 2
        ? 'Doblar'
        : factor == 5
            ? '×5'
            : '×10';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 54,
            child: Text(
              etiqueta,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(
            child: Text(
              '${techo.fijos} fijos',
              style: const TextStyle(fontSize: 11.5),
            ),
          ),
          Text(
            '${techo.probabilidad.toStringAsFixed(2)} %',
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: _tinta,
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 62,
            child: Text(
              'techo ${techo.cota.toStringAsFixed(1)} %',
              style: const TextStyle(fontSize: 9.5, color: _suave),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Widget _comparacionCard() {
    return _tarjeta(
      titulo: 'Un tiro o muchos',
      nota: 'La intuición dice repartir. La simulación dice otra cosa.',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (_comparacion == null)
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.tonalIcon(
                onPressed: _capitalValor > 0 && _metaValor > _capitalValor
                    ? _comparar
                    : null,
                icon: const Icon(Icons.play_arrow, size: 18),
                label: const Text('Simular las dos formas'),
              ),
            )
          else
            Column(
              children: <Widget>[
                for (final fila in _comparacion!)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                fila.nombre,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                fila.descripcion,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: _suave,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${fila.probabilidad.toStringAsFixed(2)} %',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: fila == _comparacion!.first ? _verde : _tinta,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 6),
                const Text(
                  'Mismo capital, misma meta, mismo pago. La diferencia está '
                  'en cuántas veces se paga la comisión.',
                  style: TextStyle(fontSize: 10.5, color: _suave, height: 1.35),
                ),
              ],
            ),
        ],
      ),
    );
  }

  void _comparar() {
    final filas = compararEstrategias(
      capital: _capitalValor,
      meta: _metaValor,
      pago: _pago,
      repeticiones: 3000,
    );
    setState(() => _comparacion = filas);
  }

  // --- buscador -------------------------------------------------------------

  Widget _buscador() {
    final resultado = kVentanasMedidas[_ventana];
    final completo = kVentanasMedidas.first;
    final masCorta = kVentanasMedidas.last;

    return _tarjeta(
      titulo: 'Buscador de métodos',
      nota: '${resultado.hipotesis} métodos · ${resultado.pruebas} pruebas · '
          'medido el $kFechaBusqueda',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (var i = 0; i < kVentanasMedidas.length; i++)
                ChoiceChip(
                  label: Text(
                    kVentanasMedidas[i].etiqueta,
                    style: const TextStyle(fontSize: 11),
                  ),
                  selected: _ventana == i,
                  onSelected: (_) => setState(() => _ventana = i),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              _dato('Cortes', '${resultado.totalCortes}'),
              _dato('Pruebas', '${resultado.pruebas}'),
              _dato('Supervivientes', '${resultado.supervivientes}',
                  color: resultado.supervivientes == 0 ? _tinta : _verde),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              _dato('Mejor z (10)', resultado.maxZ10.toStringAsFixed(2)),
              _dato('Media z', resultado.mediaZ.toStringAsFixed(2)),
              _dato('Puede ver', '${resultado.exceso10.toStringAsFixed(2)} pts'),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: resultado.supervivientes == 0
                  ? const Color(0xFFF1F5F9)
                  : const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              resultado.veredicto,
              style: const TextStyle(fontSize: 11.5, height: 1.4, color: _tinta),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Los seis más fuertes en esta ventana',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: _suave,
            ),
          ),
          const SizedBox(height: 6),
          for (final candidato in resultado.top)
            _filaCandidato(candidato),
          const SizedBox(height: 10),
          const Text(
            '«Puede ver» es el exceso de acierto que esta ventana distingue del '
            'azar exigiendo tres desvíos. Lo más fino que eso no se puede ni '
            'afirmar ni descartar.',
            style: TextStyle(fontSize: 10, color: _suave, height: 1.35),
          ),
          if (masCorta.totalCortes < completo.totalCortes) ...<Widget>[
            const SizedBox(height: 10),
            _aviso(
              'Con todo el histórico el mejor z es '
              '${completo.maxZ10.toStringAsFixed(2)} y con '
              '${masCorta.totalCortes} cortes es '
              '${masCorta.maxZ10.toStringAsFixed(2)}. Ninguno de los dos '
              'sobrevive a la corrección: con pocos datos el número se mueve '
              'mucho más, y por eso impresiona sin significar nada.',
              _ambar,
            ),
          ],
        ],
      ),
    );
  }

  Widget _filaCandidato(CandidatoMedido c) {
    final color = c.z10.abs() < 2
        ? _tinta
        : c.z10 > 0
            ? _verde
            : _rojo;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              c.nombre,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: _tinta),
            ),
          ),
          SizedBox(
            width: 46,
            child: Text(
              '${c.tasa10.toStringAsFixed(2)} %',
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 10.5, color: _suave),
            ),
          ),
          SizedBox(
            width: 42,
            child: Text(
              'z ${c.z10.toStringAsFixed(2)}',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- notas ----------------------------------------------------------------

  Widget _notaVentana() {
    return _tarjeta(
      titulo: 'Por qué hay cuatro ventanas',
      nota: 'Porque la ventana cambia lo que se puede concluir.',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Analizar el año en curso y el anterior es lo que se hace para '
            'jugar, y está bien: es lo más parecido al sorteo de mañana. Pero '
            'una ventana de dos años son unos 2.700 cortes, y con esa muestra '
            'solo se detectan diferencias de más de dos puntos en los diez '
            'primeros fijos.',
            style: TextStyle(fontSize: 11.5, height: 1.45),
          ),
          const SizedBox(height: 8),
          const Text(
            'Por eso el buscador mide también con todo el histórico: no para '
            'jugar con datos de 1988, sino para saber si lo que aparece en la '
            'ventana corta es real o es el efecto de tener pocos datos. Si '
            'aparece en las dos, vale la pena mirarlo; si solo aparece en la '
            'corta, es ruido.',
            style: TextStyle(fontSize: 11.5, height: 1.45),
          ),
          const SizedBox(height: 10),
          _aviso(
            'Regenerar estos números: flutter test '
            'tool/generar_laboratorio_test.dart',
            _suave,
          ),
        ],
      ),
    );
  }

  // --- piezas ---------------------------------------------------------------

  Widget _punto(String titulo, String texto) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Padding(
          padding: EdgeInsets.only(top: 3),
          child: Icon(Icons.circle, size: 6, color: _suave),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                titulo,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _tinta,
                ),
              ),
              Text(
                texto,
                style: const TextStyle(fontSize: 11, color: _suave, height: 1.35),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _aviso(String texto, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        texto,
        style: TextStyle(fontSize: 11, height: 1.4, color: color),
      ),
    );
  }

  Widget _campo(
    String etiqueta,
    TextEditingController controlador, {
    String? sufijo,
    bool habilitado = true,
  }) {
    return TextField(
      controller: controlador,
      enabled: habilitado,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        labelText: etiqueta,
        labelStyle: const TextStyle(fontSize: 11),
        suffixText: sufijo,
        isDense: true,
      ),
    );
  }

  Widget _dato(String titulo, String valor, {Color? color}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(titulo, style: const TextStyle(fontSize: 9.5, color: _suave)),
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
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              titulo,
              style: TextStyle(
                fontSize: fuerte ? 12 : 11,
                color: fuerte ? _tinta : _suave,
                fontWeight: fuerte ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          Text(
            valor,
            style: TextStyle(
              fontSize: fuerte ? 13 : 11.5,
              fontWeight: FontWeight.w800,
              color: color ?? _tinta,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tarjeta({
    required String titulo,
    required Widget hijo,
    String? nota,
  }) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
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
}
