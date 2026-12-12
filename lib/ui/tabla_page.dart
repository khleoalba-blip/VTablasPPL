import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../export/compartir.dart';
import '../export/excel_tabla.dart';
import '../export/imagen_tabla.dart';
import '../logic/patron_tabla.dart';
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
  void _abrirReglas() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Reglas de color')),
          body: AnimatedBuilder(
            animation: state,
            builder: (_, __) => ReglasPage(state: state),
          ),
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

            return SafeArea(
              child: SingleChildScrollView(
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
                      '«Buscar» compara los mismos fijos en las mismas '
                      'posiciones; los filtros aflojan la comparación.',
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.35,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _opcion(
                      titulo: 'Rotativo',
                      detalle: 'Los mismos fijos en cualquier casilla.',
                      valor: filtros.rotativo,
                      onChanged: (v) => alternar(FiltrosPatron(
                        rotativo: v,
                        decena: filtros.decena,
                        terminal: filtros.terminal,
                        parejas: filtros.parejas,
                        sinTurno: filtros.sinTurno,
                        global: filtros.global,
                        semana: filtros.semana,
                        diaMes: filtros.diaMes,
                      )),
                    ),
                    _opcion(
                      titulo: 'Fijar con decena',
                      detalle: 'Compara solo la decena.',
                      valor: filtros.decena,
                      onChanged: (v) => alternar(FiltrosPatron(
                        rotativo: filtros.rotativo,
                        decena: v,
                        terminal: v ? false : filtros.terminal,
                        parejas: filtros.parejas,
                        sinTurno: filtros.sinTurno,
                        global: filtros.global,
                        semana: filtros.semana,
                        diaMes: filtros.diaMes,
                      )),
                    ),
                    _opcion(
                      titulo: 'Fijar con terminal',
                      detalle: 'Compara solo la terminal.',
                      valor: filtros.terminal,
                      onChanged: (v) => alternar(FiltrosPatron(
                        rotativo: filtros.rotativo,
                        decena: v ? false : filtros.decena,
                        terminal: v,
                        parejas: filtros.parejas,
                        sinTurno: filtros.sinTurno,
                        global: filtros.global,
                        semana: filtros.semana,
                        diaMes: filtros.diaMes,
                      )),
                    ),
                    _opcion(
                      titulo: 'Fijar con parejas',
                      detalle: 'Cualquier pareja vale por la dibujada.',
                      valor: filtros.parejas,
                      onChanged: (v) => alternar(FiltrosPatron(
                        rotativo: filtros.rotativo,
                        decena: filtros.decena,
                        terminal: filtros.terminal,
                        parejas: v,
                        sinTurno: filtros.sinTurno,
                        global: filtros.global,
                        semana: filtros.semana,
                        diaMes: filtros.diaMes,
                      )),
                    ),
                    _opcion(
                      titulo: 'Búsqueda sin turno',
                      detalle: 'También en los otros turnos.',
                      valor: filtros.sinTurno || filtros.global,
                      bloqueado: filtros.global,
                      onChanged: (v) => alternar(FiltrosPatron(
                        rotativo: filtros.rotativo,
                        decena: filtros.decena,
                        terminal: filtros.terminal,
                        parejas: filtros.parejas,
                        sinTurno: v,
                        global: filtros.global,
                        semana: filtros.semana,
                        diaMes: filtros.diaMes,
                      )),
                    ),
                    _opcion(
                      titulo: 'Búsqueda global',
                      detalle: 'Las tres loterías, todos los turnos.',
                      valor: filtros.global,
                      onChanged: (v) => alternar(FiltrosPatron(
                        rotativo: filtros.rotativo,
                        decena: filtros.decena,
                        terminal: filtros.terminal,
                        parejas: filtros.parejas,
                        sinTurno: v ? true : filtros.sinTurno,
                        global: v,
                        semana: filtros.semana,
                        diaMes: filtros.diaMes,
                      )),
                    ),
                    _opcion(
                      titulo: 'Respetar semana',
                      detalle: 'Mismo día de la semana que el original.',
                      valor: filtros.semana,
                      onChanged: (v) => alternar(FiltrosPatron(
                        rotativo: filtros.rotativo,
                        decena: filtros.decena,
                        terminal: filtros.terminal,
                        parejas: filtros.parejas,
                        sinTurno: filtros.sinTurno,
                        global: filtros.global,
                        semana: v,
                        diaMes: filtros.diaMes,
                      )),
                    ),
                    _opcion(
                      titulo: 'Respetar día del mes',
                      detalle: 'Mismo día del mes que el original.',
                      valor: filtros.diaMes,
                      onChanged: (v) => alternar(FiltrosPatron(
                        rotativo: filtros.rotativo,
                        decena: filtros.decena,
                        terminal: filtros.terminal,
                        parejas: filtros.parejas,
                        sinTurno: filtros.sinTurno,
                        global: filtros.global,
                        semana: filtros.semana,
                        diaMes: v,
                      )),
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
                      onCeldaLarga: _marcarObjetivo,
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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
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
                title: const Text('Compartir imagen PNG'),
                subtitle: const Text('La tabla completa, tal como se ve'),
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
      duration: const Duration(seconds: 3),content: Text('Generando imagen…')),
    );
    try {
      final bytes = await renderizarTablaPng(tabla);
      final nombre = 'tabla_${state.estado}_${state.anio}_'
          '${state.vista == 0 ? 'cubabingo' : 'turnos'}.png';
      final archivo = await archivoTemporal(nombre, bytes);
      await compartirArchivo(
        archivo,
        texto: 'Tabla ${nombreEstado(state.estado)} ${state.anio}',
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
