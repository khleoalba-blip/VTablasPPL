import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../logic/estadisticas.dart';
import '../models/sorteo.dart';
import '../logic/medidas_vivas.dart';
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
          _ventanasDeAnios(),
          const SizedBox(height: 10),
          _doblesGeneral(analisis),
          const SizedBox(height: 10),
          _tarjeta(
            titulo: 'Puntaje FFG · Top 10 fijos',
            nota: 'Punt. combina frecuencia, atraso y DC (0-100). Med. es la mediana de sus saltos.',
            hijo: _TablaMetricas(
              encabezado: 'Fijo',
              conPuntaje: true,
              filas: <FilaMetrica>[
                for (final fijo in analisis.topPuntaje)
                  FilaMetrica.deFijo(fijo),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _tarjeta(
            titulo: 'Top 20 frecuentes',
            nota: 'Ordenado por Frec. Atr. es el atraso actual y Máx su peor racha.',
            hijo: _TablaMetricas(
              encabezado: 'Fijo',
              filas: <FilaMetrica>[
                for (final fijo in analisis.topFrecuentes)
                  FilaMetrica.deFijo(fijo),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _tarjeta(
            titulo: 'Análisis de dígitos (decena o terminal)',
            nota: 'Cada fila es un dígito de la decena o del terminal, según el filtro de arriba.',
            hijo: _TablaMetricas(
              encabezado: 'Dig',
              filas: <FilaMetrica>[
                for (final digito in analisis.digitos)
                  FilaMetrica.deDigito(digito),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _tarjeta(
            titulo: 'Dobles individuales',
            nota: 'Solo los fijos de dos cifras iguales (00, 11, … 99).',
            hijo: _TablaMetricas(
              encabezado: 'Fijo',
              filas: <FilaMetrica>[
                for (final doble in analisis.dobles)
                  FilaMetrica.deDoble(doble),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _posiciones(analisis),
          const SizedBox(height: 10),
          _tarjeta(
            titulo: 'Fijos críticos (DC ≥ 50%)',
            nota: 'Los que ya pasaron su espera razonable. ⚡ = percentil 80 alcanzado.',
            hijo: analisis.fijosCriticos.isEmpty
                ? const Text(
                    'Ningún fijo alcanza el umbral crítico con estos filtros.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  )
                : _TablaMetricas(
                    encabezado: 'Fijo',
                    conPuntaje: true,
                    filas: <FilaMetrica>[
                      for (final fijo in analisis.fijosCriticos.take(20))
                        FilaMetrica.deFijo(fijo),
                    ],
                  ),
          ),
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

  /// Compara la misma prueba en varias ventanas de años: jugar el cuadrante
  /// dominante. Sirve para ver si acortar la ventana mejora algo o solo deja
  /// menos casos para juzgar.
  Widget _ventanasDeAnios() {
    final registros = widget.state.registrosDe(_estado, _sorteo);
    if (registros.length < 600) return const SizedBox.shrink();

    final anioMax = registros.last.anio;

    // Se arma una sola lista con año y fijo, para que el recorte no se
    // desalinee si algún sorteo no tiene fijo válido.
    final pares = <List<int>>[];
    for (final sorteo in registros) {
      if (sorteo.fijos.isEmpty) continue;
      final fijo = int.tryParse(sorteo.fijos.first);
      if (fijo == null) continue;
      pares.add(<int>[sorteo.anio, fijo]);
    }

    final filas = <String, List<int>>{};
    for (final anio in <int>[1, 2, 3, 5]) {
      final desde = anioMax - anio + 1;
      filas['$anio año${anio == 1 ? '' : 's'}'] = <int>[
        for (final par in pares)
          if (par[0] >= desde) par[1],
      ];
    }
    filas['Todo'] = <int>[for (final par in pares) par[1]];

    return _tarjeta(
      titulo: 'Ventanas: ¿cuál sirve para predecir?',
      nota: 'Misma prueba en cada ventana: jugar el cuadrante con más salidas '
          'en los 50 sorteos anteriores. El azar es 25 %.',
      hijo: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: 430,
          child: Column(
            children: <Widget>[
              for (final entrada in filas.entries)
                _filaVentana(entrada.key, entrada.value),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filaVentana(String etiqueta, List<int> fijos) {
    final medidas = medirCuadrantes(fijos, ventanas: const <int>[50]);
    if (medidas.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: <Widget>[
            SizedBox(
              width: 80,
              child: Text(etiqueta, style: const TextStyle(fontSize: 11)),
            ),
            const Text(
              'sin datos suficientes',
              style: TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
            ),
          ],
        ),
      );
    }
    final m = medidas.first;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 80,
            child: Text(etiqueta, style: const TextStyle(fontSize: 11)),
          ),
          SizedBox(
            width: 58,
            child: Text(
              '${m.acierto.toStringAsFixed(2)} %',
              style: const TextStyle(fontSize: 11),
            ),
          ),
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
            style: const TextStyle(fontSize: 9, color: Color(0xFF94A3B8)),
          ),
        ],
      ),
    );
  }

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
              _dato('Frec', '${d.totalDobles}'),
              _dato('Atraso', '${d.atraso}'),
              _dato('Atraso máx.', '${d.skipMaximo}'),
              _dato('Atraso prom.', d.skipPromedio.toStringAsFixed(2)),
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
          _TablaMetricas(
            encabezado: 'Dig',
            conProxima: true,
            filas: <FilaMetrica>[
              for (final posicion in lista) FilaMetrica.dePosicion(posicion),
            ],
          ),
        ],
      ),
    );
  }

  // --- piezas de UI --------------------------------------------------------

  RoundedRectangleBorder _forma() => RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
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
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    titulo,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => _mostrarComoLeer(context),
                  borderRadius: BorderRadius.circular(20),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.help_outline,
                      size: 17,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            hijo,
            if (nota != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                nota,
                style: const TextStyle(
                  fontSize: 9.5,
                  height: 1.35,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Glosario rápido: siempre a un toque desde cualquier tabla.
  void _mostrarComoLeer(BuildContext context) {
    const filas = <({String termino, String texto})>[
      (
        termino: 'Frec',
        texto: 'Veces que ha salido con los filtros actuales.',
      ),
      (
        termino: 'Atr.',
        texto: 'Sorteos que lleva sin salir. En rojo, cuando ya está en su '
            'percentil 80 (marca ⚡).',
      ),
      (
        termino: 'Máx',
        texto: 'Su atraso más largo registrado.',
      ),
      (
        termino: 'Med.',
        texto: 'Mediana de sus saltos: lo que suele tardar en volver. '
            'Sustituye al promedio, que engaña porque la espera no tiene memoria.',
      ),
      (
        termino: 'Próx.',
        texto: 'Sorteos estimados para que vuelva a salir, según lo que '
            'tardaron los casos que superaron el atraso actual.',
      ),
      (
        termino: 'DC',
        texto: 'Probabilidad acumulada de que ya hubiera salido. Del 50 % en '
            'adelante es raro; del 75 %, muy raro.',
      ),
      (
        termino: 'Punt.',
        texto: 'Puntaje 0-100 que combina frecuencia, atraso y DC.',
      ),
      (
        termino: '⚡',
        texto: 'Atraso en el percentil 80 de su propia historia: salida '
            'probable en pocos sorteos.',
      ),
      (
        termino: 'Estado',
        texto: 'FRÍO, NORMAL, ALTO, CRÍTICO o EXTREMO según el atraso.',
      ),
    ];

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.92,
        minChildSize: 0.4,
        builder: (context, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: <Widget>[
            const Text(
              'Cómo leer la tabla',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text(
              'Cada fila es un fijo o un dígito. El atraso se compara con su '
              'propia historia, nunca con un promedio general.',
              style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 14),
            for (final fila in filas)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SizedBox(
                      width: 54,
                      child: Text(
                        fila.termino,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        fila.texto,
                        style: const TextStyle(fontSize: 11.5, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            const Divider(),
            const Text(
              'Cuándo mirar con más atención: atraso por encima de la mediana y '
              'cerca del percentil 80 (⚡), o DC por encima del 50 %.',
              style: TextStyle(
                fontSize: 11.5,
                height: 1.4,
                color: Color(0xFFB45309),
              ),
            ),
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

/// Fila normalizada: todas las tablas muestran las mismas columnas.
class FilaMetrica {
  const FilaMetrica({
    required this.etiqueta,
    required this.veces,
    required this.atraso,
    required this.atrasoMaximo,
    required this.mediana,
    required this.proxima,
    required this.dc,
    required this.estado,
    required this.colorEstado,
    required this.fulminante,
    this.puntaje,
  });

  factory FilaMetrica.deFijo(AnalisisFijo fijo) => FilaMetrica(
        etiqueta: fijo.etiqueta,
        veces: fijo.veces,
        atraso: fijo.atraso,
        atrasoMaximo: fijo.skipMaximo,
        mediana: fijo.perfil.mediana,
        proxima: fijo.perfil.proximaSalida,
        dc: fijo.dc,
        estado: fijo.estado.etiqueta,
        colorEstado: Color(fijo.estado.color),
        fulminante: fijo.perfil.fulminante,
        puntaje: fijo.puntaje,
      );

  factory FilaMetrica.deDoble(AnalisisDoble doble) => FilaMetrica(
        etiqueta: doble.etiqueta,
        veces: doble.veces,
        atraso: doble.atraso,
        atrasoMaximo: doble.skipMaximo,
        mediana: doble.perfil.mediana,
        proxima: doble.perfil.proximaSalida,
        dc: doble.dc,
        estado: doble.estado.etiqueta,
        colorEstado: Color(doble.estado.color),
        fulminante: doble.perfil.fulminante,
      );

  factory FilaMetrica.dePosicion(AnalisisPosicion posicion) => FilaMetrica(
        etiqueta: '${posicion.digito}',
        veces: posicion.veces,
        atraso: posicion.atraso,
        atrasoMaximo: posicion.skipMaximo,
        mediana: posicion.perfil.mediana,
        proxima: posicion.perfil.proximaSalida,
        dc: posicion.dc,
        estado: posicion.estado.etiqueta,
        colorEstado: Color(posicion.estado.color),
        fulminante: posicion.perfil.fulminante,
      );

  factory FilaMetrica.deDigito(AnalisisDigito digito) => FilaMetrica(
        etiqueta: '${digito.digito}',
        veces: digito.veces,
        atraso: digito.atraso,
        atrasoMaximo: digito.skipMaximo,
        mediana: digito.mediana,
        proxima: null,
        dc: digito.dc,
        estado: digito.estado.etiqueta,
        colorEstado: Color(digito.estado.color),
        fulminante: false,
      );

  final String etiqueta;
  final int veces;
  final int atraso;
  final int atrasoMaximo;
  final int mediana;
  final int? proxima;
  final double dc;
  final String estado;
  final Color colorEstado;
  final bool fulminante;
  final double? puntaje;
}

class _TablaMetricas extends StatelessWidget {
  const _TablaMetricas({
    required this.encabezado,
    required this.filas,
    this.conPuntaje = false,
    this.conProxima = false,
  });

  final String encabezado;
  final List<FilaMetrica> filas;
  final bool conPuntaje;
  final bool conProxima;

  static const double _wEtiqueta = 30;
  static const double _wFrec = 34;
  static const double _wAtraso = 34;
  static const double _wMax = 32;
  static const double _wMediana = 34;
  static const double _wProxima = 38;
  static const double _wDc = 38;
  static const double _wPuntaje = 36;
  static const double _wRayo = 16;
  static const double _wEstado = 58;

  @override
  Widget build(BuildContext context) {
    final anchos = <double>[
      _wEtiqueta,
      _wFrec,
      _wAtraso,
      _wMax,
      _wMediana,
      if (conProxima) _wProxima,
      _wDc,
      if (conPuntaje) _wPuntaje,
      _wRayo,
      _wEstado,
    ];
    final total = anchos.fold<double>(0, (a, b) => a + b);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: total),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _cabecera(anchos),
            for (var i = 0; i < filas.length; i++) _fila(filas[i], i, anchos),
          ],
        ),
      ),
    );
  }

  Widget _cabecera(List<double> anchos) {
    const estilo = TextStyle(
      fontSize: 9,
      fontWeight: FontWeight.w700,
      color: Color(0xFF94A3B8),
    );

    var i = 0;
    return Container(
      padding: const EdgeInsets.only(bottom: 6),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Row(
        children: <Widget>[
          _celda(encabezado, anchos[i++], estilo: estilo, centrado: true),
          _celda('Frec', anchos[i++], estilo: estilo, derecha: true),
          _celda('Atr.', anchos[i++], estilo: estilo, derecha: true),
          _celda('Máx', anchos[i++], estilo: estilo, derecha: true),
          _celda('Med.', anchos[i++], estilo: estilo, derecha: true),
          if (conProxima) _celda('Próx.', anchos[i++], estilo: estilo, derecha: true),
          _celda('DC', anchos[i++], estilo: estilo, derecha: true),
          if (conPuntaje) _celda('Punt.', anchos[i++], estilo: estilo, derecha: true),
          _celda('', anchos[i++], estilo: estilo),
          _celda('Estado', anchos[i++], estilo: estilo, derecha: true),
        ],
      ),
    );
  }

  Widget _fila(FilaMetrica fila, int indice, List<double> anchos) {
    const estilo = TextStyle(fontSize: 10, color: Color(0xFF1E293B));

    var i = 0;
    return Container(
      color: indice.isEven ? const Color(0xFFF8FAFC) : Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: <Widget>[
          _celda(
            fila.etiqueta,
            anchos[i++],
            estilo: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
            centrado: true,
          ),
          _celda('${fila.veces}', anchos[i++], estilo: estilo, derecha: true),
          _celda(
            '${fila.atraso}',
            anchos[i++],
            estilo: TextStyle(
              fontSize: 10,
              color: fila.fulminante
                  ? const Color(0xFFDC2626)
                  : const Color(0xFF1E293B),
              fontWeight: fila.fulminante ? FontWeight.bold : null,
            ),
            derecha: true,
          ),
          _celda('${fila.atrasoMaximo}', anchos[i++], estilo: estilo, derecha: true),
          _celda('${fila.mediana}', anchos[i++], estilo: estilo, derecha: true),
          if (conProxima)
            _celda(
              fila.proxima == null ? '—' : '${fila.proxima}',
              anchos[i++],
              estilo: const TextStyle(fontSize: 10, color: Color(0xFF2563EB)),
              derecha: true,
            ),
          _celda('${fila.dc.toStringAsFixed(0)}%', anchos[i++],
              estilo: estilo, derecha: true),
          if (conPuntaje)
            _celda(
              fila.puntaje == null ? '—' : fila.puntaje!.toStringAsFixed(1),
              anchos[i++],
              estilo: estilo,
              derecha: true,
            ),
          SizedBox(
            width: anchos[i++],
            child: fila.fulminante
                ? const Icon(Icons.bolt,
                    size: 13, color: Color(0xFFDC2626))
                : const SizedBox.shrink(),
          ),
          _celda(
            fila.estado,
            anchos[i++],
            estilo: TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
              color: fila.colorEstado,
            ),
            derecha: true,
          ),
        ],
      ),
    );
  }

  Widget _celda(
    String texto,
    double ancho, {
    required TextStyle estilo,
    bool derecha = false,
    bool centrado = false,
  }) {
    return SizedBox(
      width: ancho,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Text(
          texto,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: derecha
              ? TextAlign.right
              : centrado
                  ? TextAlign.center
                  : TextAlign.left,
          style: estilo,
        ),
      ),
    );
  }
}
