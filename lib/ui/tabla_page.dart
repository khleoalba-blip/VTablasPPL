import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../export/compartir.dart';
import '../export/excel_tabla.dart';
import '../export/imagen_tabla.dart';
import '../logic/patron_tabla.dart';
import '../models/regla_color.dart';
import '../state/app_state.dart';
import 'patron_resultados_page.dart';
import 'reglas_page.dart';
import 'widgets/tabla_grid.dart';

class TablaPage extends StatefulWidget {
  const TablaPage({super.key, required this.state});

  final AppState state;

  @override
  State<TablaPage> createState() => _TablaPageState();
}

class _TablaPageState extends State<TablaPage> {
  /// Modo patrón: la tabla no cambia, solo se pueden tocar las casillas.
  bool _modoPatron = false;
  final Set<String> _seleccion = <String>{};

  /// Filtros con los que se dibujó la tabla. Si cambian, la selección se
  /// limpia: las casillas elegidas ya no existen.
  String _firma = '';

  /// Casilla marcada como objetivo: su suerte se lee en cada aparición.
  CeldaOrigen? _objetivo;

  /// Series indexadas por lotería, para no recorrer los 66 000 sorteos en cada
  /// búsqueda.
  Map<String, Map<int, Map<String, String>>>? _indices;
  String _firmaIndice = '';

  AppState get state => widget.state;

  String get _firmaActual => '${state.estado}|${state.vista}|'
      '${state.anio}|${state.mesesVisibles.join(',')}';

  @override
  void didUpdateWidget(covariant TablaPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final firma = _firmaActual;
    if (_firma.isEmpty) _firma = firma;
    if (firma != _firma) {
      _firma = firma;
      _seleccion.clear();
      _objetivo = null;
    }
  }

  /// Las reglas de color se editan desde la misma tabla: es donde se ven.
  ///
  /// La ventana es la misma hoja que la de notificaciones (se arrastra y
  /// ocupa parte de la pantalla), con las funciones de siempre y su refresco.
  void _abrirReglas() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => AnimatedBuilder(
        animation: state,
        builder: (context, _) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          maxChildSize: 0.92,
          minChildSize: 0.4,
          builder: (context, scroll) => ReglasPage(state: state, scroll: scroll),
        ),
      ),
    );
  }

  void _activarPatron() {
    setState(() {
      _modoPatron = true;
      _seleccion.clear();
      _objetivo = null;
      _firma = _firmaActual;
    });
  }

  void _salirPatron() {
    setState(() {
      _modoPatron = false;
      _seleccion.clear();
      _objetivo = null;
    });
  }

  void _tocarCelda(String clave) {
    final partes = clave.split('|');
    final orden = int.tryParse(partes.first) ?? 0;
    final turno = partes.length > 1 ? partes[1] : 'M';
    // Una casilla vacía no se puede seleccionar, pero sí marcar como objetivo.
    if (_indiceDeLaSerie(state.estado)[orden]?[turno] == null) return;

    setState(() {
      if (!_seleccion.remove(clave)) _seleccion.add(clave);
      if (_objetivo != null && '${_objetivo!.orden}|${_objetivo!.turno}' == clave) {
        _objetivo = null;
      }
    });
  }

  void _marcarObjetivo(String clave) {
    final partes = clave.split('|');
    final orden = int.tryParse(partes.first) ?? 0;
    final turno = partes.length > 1 ? partes[1] : 'M';
    final actual = _objetivo;
    if (actual != null && actual.orden == orden && actual.turno == turno) {
      setState(() => _objetivo = null);
      return;
    }
    setState(() {
      _objetivo = CeldaOrigen(
        orden: orden,
        turno: turno,
        fijo: _indiceDeLaSerie(state.estado)[orden]?[turno] ?? '',
      );
      _seleccion.remove(clave);
    });
  }

  void _tocarCeldaLarga(String clave) {
    if (_modoPatron) {
      _marcarObjetivo(clave);
      return;
    }
    _abrirMenuColor(clave);
  }

  /// Menú de color de una casilla: al mantenerla pulsada sale la paleta en
  /// círculos (del tamaño que aguante la pantalla) y el color elegido queda
  /// por encima de cualquier regla.
  Future<void> _abrirMenuColor(String clave) async {
    final partes = clave.split('|');
    final orden = int.tryParse(partes.first) ?? 0;
    final turno = partes.length > 1 ? partes[1] : 'M';
    final fijo = _indiceDeLaSerie(state.estado)[orden]?[turno] ?? '';
    final esManual = state.coloresManuales.containsKey(clave);

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (hoja) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Color de la casilla'
                  '${fijo.isEmpty ? '' : ' $fijo'} · ${formatearOrden(orden)} '
                  '${nombreTurno(turno)}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Se pinta por encima de cualquier regla.',
                  style: TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, limites) {
                    // Círculos que se adaptan al ancho: entran seis por fila
                    // y se achican en pantallas chicas.
                    const columnas = 6;
                    const hueco = 8.0;
                    final ancho = limites.maxWidth.isFinite
                        ? limites.maxWidth
                        : 320.0;
                    final lado = ((ancho - hueco * (columnas - 1)) / columnas)
                        .clamp(28.0, 52.0);
                    return Wrap(
                      spacing: hueco,
                      runSpacing: hueco,
                      children: <Widget>[
                        for (final hex in kPaleta)
                          _circuloColor(hoja, clave, hex, lado, esManual),
                      ],
                    );
                  },
                ),
                if (esManual) ...<Widget>[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(hoja).pop();
                      state.setColorManual(clave, null);
                    },
                    icon: const Icon(Icons.format_color_reset, size: 17),
                    label: const Text('Quitar el color de esta casilla'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFDC2626),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _circuloColor(
    BuildContext hoja,
    String clave,
    String hex,
    double lado,
    bool esManual,
  ) {
    final color = ReglaColor.colorDe(hex);
    final actual = state.coloresManuales[clave] == hex;
    return InkWell(
      key: ValueKey<String>('color-casilla-$hex'),
      customBorder: const CircleBorder(),
      onTap: () {
        Navigator.of(hoja).pop();
        state.setColorManual(clave, hex);
      },
      child: Container(
        width: lado,
        height: lado,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: actual ? const Color(0xFF0F172A) : const Color(0xFF94A3B8),
            width: actual ? 3 : 1,
          ),
        ),
        child: actual
            ? const Icon(Icons.check, size: 18, color: Colors.white)
            : null,
      ),
    );
  }

  Map<String, Map<int, Map<String, String>>> _indicesDeDatos() {
    final firma = '${state.datos.length}|${state.ultimaFecha}';
    final cache = _indices;
    if (cache != null && firma == _firmaIndice) return cache;
    final nuevo = indicesDe(state.datos);
    _indices = nuevo;
    _firmaIndice = firma;
    return nuevo;
  }

  Map<int, Map<String, String>> _indiceDeLaSerie(String estado) =>
      _indicesDeDatos()[estado] ?? <int, Map<String, String>>{};

  /// Las casillas elegidas, con el fijo que tenían en el historial.
  List<CeldaOrigen> _elegidas() {
    final indice = _indiceDeLaSerie(state.estado);
    final salida = <CeldaOrigen>[];
    for (final clave in _seleccion) {
      final partes = clave.split('|');
      final orden = int.tryParse(partes.first) ?? 0;
      final turno = partes.length > 1 ? partes[1] : 'M';
      final fijo = indice[orden]?[turno];
      if (fijo == null) continue;
      salida.add(CeldaOrigen(orden: orden, turno: turno, fijo: fijo));
    }
    return salida;
  }

  void _buscarCon(FiltrosPatron filtros) {
    final patron = PatronTabla.construir(
      estado: state.estado,
      elegidas: _elegidas(),
      objetivo: _objetivo,
    );
    Navigator.of(context).pop();
    if (patron == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        duration: Duration(seconds: 3),
        content: Text('Elegí al menos dos casillas con fijo para buscar.'),
      ));
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PatronResultadosPage(
          state: state,
          patron: patron,
          indices: _indicesDeDatos(),
          filtros: filtros,
          vista: state.vista,
        ),
      ),
    );
  }

  /// Hoja con los dos caminos: buscar tal cual o con filtros.
  Future<void> _abrirBusqueda() {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (hoja) {
        var filtros = FiltrosPatron.nada;

        return StatefulBuilder(
          builder: (context, refrescar) {
            void alternar(FiltrosPatron nuevo) => refrescar(() => filtros = nuevo);

            // Los botones no se van con el scroll: con nueve filtros la lista
            // no entra en una pantalla chica y Buscar tiene que verse igual.
            final alto = MediaQuery.of(context).size.height;
            return SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: alto * 0.85),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                    const Text(
                      'Buscar el patrón',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      state.vista == 0
                          ? 'En Cubabingo la figura se busca con la forma de '
                              'la tabla: filas de días y columnas de mes con '
                              'turno.'
                          : '«Buscar» compara los mismos fijos en las mismas '
                              'posiciones; los filtros aflojan la comparación.',
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.35,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            for (final opcion in _opcionesPatron)
                              // En Cubabingo la forma ya es la regla de la
                              // rejilla y «sin turno» no dice nada: el ancla
                              // puede caer en cualquier turno de cualquier mes.
                              if (state.vista != 0 || !opcion.soloTurnos)
                              _opcion(
                                titulo: opcion.titulo,
                                detalle: opcion.detalle,
                                valor: opcion.leer(filtros),
                                bloqueado:
                                    opcion.bloqueado?.call(filtros) ?? false,
                                onChanged: (v) =>
                                    alternar(opcion.aplicar(filtros, v)),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _buscarCon(FiltrosPatron.nada),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                            ),
                            icon: const Icon(Icons.search, size: 17),
                            label: const Text(
                              'Buscar',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _buscarCon(filtros),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 44),
                            ),
                            icon: const Icon(Icons.filter_alt, size: 17),
                            label: Text(
                              filtros.activo
                                  ? 'Con filtro (${filtros.cantidad})'
                                  : 'Con filtro',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                      ],
                    ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _opcion({
    required String titulo,
    required String detalle,
    required bool valor,
    required ValueChanged<bool> onChanged,
    bool bloqueado = false,
  }) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      value: valor,
      onChanged: bloqueado ? null : onChanged,
      dense: true,
      visualDensity: VisualDensity.compact,
      title: Text(
        titulo,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(detalle, style: const TextStyle(fontSize: 10.5)),
    );
  }

  /// Las opciones de la hoja de filtros, en orden.
  ///
  /// Cada una sabe leer su valor y cómo se combina con las demás: decena y
  /// terminal se pisan, global arrastra sin turno, y mantener aspecto apaga el
  /// rotativo (si las casillas cambian de lugar ya no hay aspecto que mirar).
  static final List<_OpcionPatron> _opcionesPatron = <_OpcionPatron>[
    _OpcionPatron(
      'Mantener aspecto',
      'La figura conserva su forma y se corre entera de turno.',
      (f) => f.mantenerAspecto,
      (f, v) => f.copyWith(mantenerAspecto: v, rotativo: v ? false : null),
      soloTurnos: true,
    ),
    _OpcionPatron(
      'Rotativo',
      'Los mismos fijos en cualquier casilla.',
      (f) => f.rotativo,
      (f, v) => f.copyWith(rotativo: v, mantenerAspecto: v ? false : null),
    ),
    _OpcionPatron(
      'Fijar con decena',
      'Compara solo la decena.',
      (f) => f.decena,
      (f, v) => f.copyWith(decena: v, terminal: v ? false : null),
    ),
    _OpcionPatron(
      'Fijar con terminal',
      'Compara solo la terminal.',
      (f) => f.terminal,
      (f, v) => f.copyWith(terminal: v, decena: v ? false : null),
    ),
    _OpcionPatron(
      'Fijar con parejas',
      'Cualquier pareja vale por la dibujada.',
      (f) => f.parejas,
      (f, v) => f.copyWith(parejas: v),
    ),
    _OpcionPatron(
      'Búsqueda sin turno',
      'También en los otros turnos.',
      (f) => f.sinTurno || f.global,
      (f, v) => f.copyWith(sinTurno: v),
      bloqueado: (f) => f.global,
      soloTurnos: true,
    ),
    _OpcionPatron(
      'Búsqueda global',
      'Las tres loterías, todos los turnos.',
      (f) => f.global,
      (f, v) => f.copyWith(global: v, sinTurno: v ? true : null),
    ),
    _OpcionPatron(
      'Respetar semana',
      'Mismo día de la semana que el original.',
      (f) => f.semana,
      (f, v) => f.copyWith(semana: v),
    ),
    _OpcionPatron(
      'Respetar día del mes',
      'Mismo día del mes que el original.',
      (f) => f.diaMes,
      (f, v) => f.copyWith(diaMes: v),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final tabla = state.construirTabla();

    return Column(
      children: <Widget>[
        _barraSuperior(context),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              clipBehavior: Clip.antiAlias,
              child: tabla == null
                  ? const Center(
                      child: Text('No hay datos para los filtros elegidos.'),
                    )
                  : TablaGrid(
                      tabla: tabla,
                      zoom: state.zoom,
                      modoPatron: _modoPatron,
                      seleccion: _seleccion,
                      objetivo: _objetivo == null
                          ? null
                          : '${_objetivo!.orden}|${_objetivo!.turno}',
                      onCelda: _tocarCelda,
                      onCeldaLarga: _tocarCeldaLarga,
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _barraSuperior(BuildContext context) {
    if (_modoPatron) return _barraPatron();

    final resumen = <String>[
      nombreEstado(state.estado),
      state.anio ?? '—',
      state.mes == null ? 'Todos los meses' : nombreMes(state.mes!),
      state.vista == 0 ? 'Cubabingo' : 'Turnos',
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${resumen[0]} · ${resumen[1]}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              IconButton.filledTonal(
            onPressed: _abrirReglas,
            icon: const Icon(Icons.palette_outlined, size: 20),
            tooltip: 'Reglas de color',
          ),
          const SizedBox(width: 6),
          IconButton.filledTonal(
            onPressed: _activarPatron,
            icon: const Icon(Icons.gesture, size: 20),
            tooltip: 'Buscar patrón',
          ),
          const SizedBox(width: 6),
          IconButton.filledTonal(
            onPressed: () => _abrirFiltros(context),
            icon: const Icon(Icons.tune, size: 20),
            tooltip: 'Filtros',
          ),
          const SizedBox(width: 6),
          IconButton.filled(
            onPressed: () => _mostrarExportacion(context),
            icon: const Icon(Icons.ios_share, size: 20),
            tooltip: 'Exportar',
          ),
            ],
          ),
          const SizedBox(height: 2),
          // El resumen ocupa su propia línea: así «Todos los meses · Turnos»
          // no se corta aunque haya cuatro botones arriba.
          Text(
            '${resumen[2]} · ${resumen[3]}',
            maxLines: 2,
            style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  // --- modo patrón ---------------------------------------------------------

  Widget _barraPatron() {
    final elegidas = _seleccion.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.gesture, size: 17, color: Color(0xFF0E63C4)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Patrón · $elegidas ${elegidas == 1 ? 'casilla' : 'casillas'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              TextButton(
                onPressed: elegidas == 0 && _objetivo == null
                    ? null
                    : () => setState(() {
                          _seleccion.clear();
                          _objetivo = null;
                        }),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: const Text('Limpiar', style: TextStyle(fontSize: 11.5)),
              ),
              FilledButton.icon(
                onPressed: elegidas < 2 ? null : _abrirBusqueda,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                icon: const Icon(Icons.search, size: 16),
                label: const Text('Buscar', style: TextStyle(fontSize: 12)),
              ),
              IconButton(
                onPressed: _salirPatron,
                icon: const Icon(Icons.close, size: 18),
                tooltip: 'Salir del modo patrón',
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          Text(
            _objetivo == null
                ? 'Toca las casillas del dibujo. Mantené pulsada una casilla '
                    'para marcarla como objetivo.'
                : 'Objetivo: ${_objetivo!.fijo.isEmpty ? 'casilla vacía' : _objetivo!.fijo}'
                    ' · ${_objetivo!.turno} '
                    '${formatearOrden(_objetivo!.orden)}. Mantené pulsada otra '
                    'casilla para moverlo.',
            softWrap: true,
            style: TextStyle(
              fontSize: 10.5,
              height: 1.3,
              fontWeight: _objetivo == null ? FontWeight.w400 : FontWeight.w600,
              color: _objetivo == null
                  ? const Color(0xFF64748B)
                  : const Color(0xFFB45309),
            ),
          ),
        ],
      ),
    );
  }

  // --- filtros -------------------------------------------------------------

  Future<void> _abrirFiltros(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (hoja) {
        return SafeArea(
          child: AnimatedBuilder(
            animation: state,
            builder: (context, _) {
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Text(
                      'Filtros',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _desplegable<String>(
                            valor: state.anios.contains(state.anio)
                                ? state.anio
                                : null,
                            pista: 'Elige un año',
                            items: <DropdownMenuItem<String>>[
                              for (final anio in state.anios)
                                DropdownMenuItem<String>(
                                  value: anio,
                                  child: Text(anio),
                                ),
                            ],
                            onChanged: (valor) => state.setAnio(valor),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _desplegable<int>(
                            valor: state.mes ?? 0,
                            items: <DropdownMenuItem<int>>[
                              const DropdownMenuItem<int>(
                                value: 0,
                                child: Text('Todos los meses'),
                              ),
                              for (var mes = 1; mes <= 12; mes++)
                                DropdownMenuItem<int>(
                                  value: mes,
                                  child: Text(nombreMes(mes)),
                                ),
                            ],
                            onChanged: (valor) => state.setMes(
                              valor == null || valor == 0 ? null : valor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Lotería',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    SegmentedButton<String>(
                      showSelectedIcon: false,
                      segments: <ButtonSegment<String>>[
                        for (final estado in kEstados)
                          ButtonSegment<String>(
                            value: estado,
                            label: Text(estado),
                          ),
                      ],
                      selected: <String>{state.estado},
                      onSelectionChanged: (seleccion) =>
                          state.setEstado(seleccion.first),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Vista',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    SegmentedButton<int>(
                      showSelectedIcon: false,
                      segments: const <ButtonSegment<int>>[
                        ButtonSegment<int>(
                          value: 0,
                          label: Text('Cubabingo'),
                          icon: Icon(Icons.grid_on, size: 16),
                        ),
                        ButtonSegment<int>(
                          value: 1,
                          label: Text('Turnos'),
                          icon: Icon(Icons.calendar_view_week, size: 16),
                        ),
                      ],
                      selected: <int>{state.vista},
                      onSelectionChanged: (seleccion) =>
                          state.setVista(seleccion.first),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: <Widget>[
                        const Text(
                          'Zoom',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Expanded(
                          child: Slider(
                            value: state.zoom,
                            min: 0.6,
                            max: 2,
                            divisions: 14,
                            label: '${(state.zoom * 100).round()}%',
                            onChanged: state.setZoom,
                          ),
                        ),
                        SizedBox(
                          width: 46,
                          child: Text(
                            '${(state.zoom * 100).round()}%',
                            textAlign: TextAlign.end,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: () => Navigator.of(hoja).pop(),
                      child: const Text('Listo'),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _desplegable<T>({
    required T? valor,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
    String? pista,
  }) {
    return SizedBox(
      height: 48,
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
            hint: pista == null ? null : Text(pista),
            isExpanded: true,
            icon: const Icon(Icons.expand_more, size: 20),
            style: const TextStyle(fontSize: 14, color: Color(0xFF1E293B)),
            items: items,
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }

  // --- exportación ---------------------------------------------------------

  void _mostrarExportacion(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (hoja) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.image_outlined),
                title: const Text('Compartir imagen (PNG o PDF)'),
                subtitle: const Text(
                  'La tabla completa, tal como se ve; si es muy alta, en PDF',
                ),
                onTap: () {
                  Navigator.of(hoja).pop();
                  _compartirImagen(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.table_chart_outlined),
                title: const Text('Compartir Excel (.xlsx)'),
                subtitle: const Text('Con colores y celdas combinadas'),
                onTap: () {
                  Navigator.of(hoja).pop();
                  _compartirExcel(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _compartirImagen(BuildContext context) async {
    final tabla = state.construirTabla();
    if (tabla == null) return;
    final mensajero = ScaffoldMessenger.of(context);
    mensajero.showSnackBar(const SnackBar(
      duration: const Duration(seconds: 3),content: Text('Generando la imagen…'),
    ));
    try {
      // Si la tabla es demasiado alta (la vista por turnos lo es), sale un PDF
      // de varias páginas con la cabecera repetida y ninguna fila cortada.
      final exportada = await exportarTabla(tabla);
      final nombre = 'tabla_${state.estado}_${state.anio}_'
          '${state.vista == 0 ? 'cubabingo' : 'turnos'}.${exportada.extension}';
      final archivo = await archivoTemporal(nombre, exportada.bytes);
      await compartirArchivo(
        archivo,
        texto: 'Tabla ${nombreEstado(state.estado)} ${state.anio}'
            '${exportada.pdf ? ' · PDF de ${exportada.paginas} páginas' : ''}',
      );
    } catch (error) {
      mensajero.showSnackBar(SnackBar(
      duration: const Duration(seconds: 3),content: Text('No se pudo generar la imagen: $error')),
      );
    }
  }

  Future<void> _compartirExcel(BuildContext context) async {
    final tabla = state.construirTabla();
    if (tabla == null) return;
    final mensajero = ScaffoldMessenger.of(context);
    mensajero.showSnackBar(const SnackBar(
      duration: const Duration(seconds: 3),content: Text('Generando Excel…')),
    );
    try {
      final bytes = exportarTablaXlsx(tabla);
      final nombre = 'tabla_${state.estado}_${state.anio}_'
          '${state.vista == 0 ? 'cubabingo' : 'turnos'}.xlsx';
      final archivo = await archivoTemporal(nombre, bytes);
      await compartirArchivo(
        archivo,
        texto: 'Tabla ${nombreEstado(state.estado)} ${state.anio}',
      );
    } catch (error) {
      mensajero.showSnackBar(SnackBar(
      duration: const Duration(seconds: 3),content: Text('No se pudo generar el Excel: $error')),
      );
    }
  }
}

/// Una opción de la hoja de filtros del patrón: cómo se lee y cómo se aplica.
class _OpcionPatron {
  const _OpcionPatron(
    this.titulo,
    this.detalle,
    this.leer,
    this.aplicar, {
    this.bloqueado,
    this.soloTurnos = false,
  });

  final String titulo;
  final String detalle;
  final bool Function(FiltrosPatron) leer;
  final FiltrosPatron Function(FiltrosPatron, bool) aplicar;

  /// Cuándo la opción queda fija y no se puede tocar.
  final bool Function(FiltrosPatron)? bloqueado;

  /// Solo tiene sentido en la vista por turnos; en Cubabingo no se ofrece.
  final bool soloTurnos;
}
