import 'dart:math';

import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../logic/economia.dart';
import '../data/charadas.dart';
import 'adivinanzas_page.dart';
import '../models/prediccion_guardada.dart';
import '../models/sorteo.dart';
import '../state/app_state.dart';
import 'widgets/iconos.dart';

class HistorialPage extends StatefulWidget {
  const HistorialPage({super.key, required this.state});

  final AppState state;

  @override
  State<HistorialPage> createState() => _HistorialPageState();
}

class _HistorialPageState extends State<HistorialPage> {
  int _modo = 0;
  int? _anio;
  int? _mes;

  /// Filtro de estado del historial por mes: null = todos.
  String? _estadoMes;

  Map<String, List<String>> _charada = <String, List<String>>{};
  Map<String, List<CadenaCharada>> _cadena = <String, List<CadenaCharada>>{};
  List<CharadaPalabra> _palabras = <CharadaPalabra>[];
  bool _cargandoDatos = true;

  final TextEditingController _buscarCharada = TextEditingController();
  final TextEditingController _buscarCadena = TextEditingController();
  final TextEditingController _buscarPalabra = TextEditingController();
  String? _resultadoCharada;
  List<CadenaCharada>? _resultadoCadena;
  List<CharadaPalabra>? _resultadoPalabras;
  int _modoCharada = 0;

  // Juego de adivinanza
  String? _palabraJuego;
  String? _numeroCorrecto;
  List<String> _opciones = <String>[];
  String? _mensajeJuego;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  @override
  void dispose() {
    _buscarCharada.dispose();
    _buscarCadena.dispose();
    _buscarPalabra.dispose();
    super.dispose();
  }

  Future<void> _cargarDatos() async {
    try {
      final numeros = await Charadas.numeros();
      final cadena = await Charadas.cadena();
      final palabras = await Charadas.palabras();
      if (!mounted) return;
      setState(() {
        _charada = numeros;
        _cadena = cadena;
        _palabras = palabras;
        _cargandoDatos = false;
      });
      _nuevaAdivinanza();
    } catch (_) {
      if (mounted) setState(() => _cargandoDatos = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[
      _selectorModo(),
      const SizedBox(height: 10),
      ...switch (_modo) {
        0 => _contenidoHoy(),
        1 => _contenidoMes(),
        2 => _contenidoPredicciones(),
        _ => _contenidoExtras(),
      },
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
      children: children,
    );
  }

  Widget _selectorModo() {
    return SegmentedButton<int>(
      showSelectedIcon: false,
      segments: const <ButtonSegment<int>>[
        ButtonSegment<int>(value: 0, label: Text('Hoy')),
        ButtonSegment<int>(value: 1, label: Text('Mes')),
        ButtonSegment<int>(value: 2, label: Text('Prdcn')),
        ButtonSegment<int>(value: 3, label: Text('Extras')),
      ],
      selected: <int>{_modo},
      onSelectionChanged: (seleccion) =>
          setState(() => _modo = seleccion.first),
    );
  }

  // --- historial de hoy ----------------------------------------------------

  List<Widget> _contenidoHoy() {
    final datos = widget.state.datos;
    if (datos.isEmpty) {
      return <Widget>[_aviso('La base está vacía.')];
    }

    final ultimo = datos.last;
    final delDia = <Sorteo>[
      for (final sorteo in datos)
        if (sorteo.orden == ultimo.orden) sorteo,
    ];

    return <Widget>[
      _tarjeta(
        titulo: 'Historial del día: ${ultimo.date}',
        hijo: Column(
          children: <Widget>[
            for (final sorteo in delDia) _filaSorteo(sorteo),
          ],
        ),
      ),
    ];
  }

  Widget _filaSorteo(Sorteo sorteo) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: <Widget>[
          IconoEstado(sorteo.state, tamano: 28),
          const SizedBox(width: 10),
          IconoTurno(sorteo.draw, tamano: 28),
          const Spacer(),
          FilaNumeros(sorteo.numbers),
        ],
      ),
    );
  }

  // --- historial por mes ---------------------------------------------------

  List<Widget> _contenidoMes() {
    final anios = widget.state.anios.reversed.toList();
    if (anios.isEmpty) return <Widget>[_aviso('La base está vacía.')];

    final anio = _anio ?? int.parse(anios.first);
    final mes = _mes ?? _mesPorDefecto(anio);

    final filas = <Sorteo>[
      for (final sorteo in widget.state.datos)
        if (sorteo.anio == anio &&
            sorteo.mes == mes &&
            (_estadoMes == null || sorteo.state == _estadoMes))
          sorteo,
    ];

    return <Widget>[
      _tarjeta(
        titulo: 'Historial por mes',
        hijo: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _chipEstado(null, 'Todos'),
                for (final estado in kEstados)
                  _chipEstado(estado, nombreEstado(estado)),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: <Widget>[
                _desplegable<int>(
                  ancho: 110,
                  valor: anio,
                  items: <DropdownMenuItem<int>>[
                    for (final a in anios)
                      DropdownMenuItem<int>(
                        value: int.parse(a),
                        child: Text(a),
                      ),
                  ],
                  onChanged: (valor) => setState(() => _anio = valor),
                ),
                _desplegable<int>(
                  ancho: 150,
                  valor: mes,
                  items: <DropdownMenuItem<int>>[
                    for (var m = 1; m <= 12; m++)
                      DropdownMenuItem<int>(
                        value: m,
                        child: Text(nombreMes(m)),
                      ),
                  ],
                  onChanged: (valor) => setState(() => _mes = valor),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '${filas.length} sorteos',
              style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 430,
              child: filas.isEmpty
                  ? const Center(
                      child: Text(
                        'Sin sorteos en ese mes.',
                        style: TextStyle(color: Color(0xFF64748B)),
                      ),
                    )
                  : ListView.builder(
                      itemCount: filas.length,
                      itemBuilder: (context, indice) {
                        final sorteo = filas[indice];
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: <Widget>[
                              IconoDia(sorteo.dia, tamano: 28),
                              const SizedBox(width: 8),
                              IconoEstado(sorteo.state, tamano: 22),
                              const SizedBox(width: 8),
                              IconoTurno(sorteo.draw, tamano: 22),
                              const Spacer(),
                              FilaNumeros(sorteo.numbers, tamano: 22),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _chipEstado(String? estado, String etiqueta) {
    final activo = _estadoMes == estado;
    return ChoiceChip(
      label: Text(etiqueta),
      selected: activo,
      onSelected: (_) => setState(() => _estadoMes = estado),
      visualDensity: VisualDensity.compact,
      labelStyle: TextStyle(
        fontSize: 11.5,
        fontWeight: activo ? FontWeight.bold : FontWeight.normal,
        color: activo ? Colors.white : const Color(0xFF334155),
      ),
      selectedColor: const Color(0xFF0F172A),
      backgroundColor: const Color(0xFFF1F5F9),
      side: BorderSide(
        color: activo ? const Color(0xFF0F172A) : const Color(0xFFE2E8F0),
      ),
    );
  }

  /// Último mes con datos del año elegido, para no abrir en enero vacío.
  int _mesPorDefecto(int anio) {
    var mes = 1;
    for (final sorteo in widget.state.datos) {
      if (sorteo.anio == anio) mes = sorteo.mes;
    }
    return mes;
  }

  // --- predicciones guardadas ---------------------------------------------

  List<Widget> _contenidoPredicciones() {
    final historial = widget.state.historial;
    if (historial.isEmpty) {
      return <Widget>[
        _aviso('Todavía no has guardado predicciones.\n'
            'Genera una en la pestaña Predicción y pulsa "Guardar".'),
      ];
    }

    return <Widget>[
      Row(
        children: <Widget>[
          Text(
            'Prdcn (${historial.length})',
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          TextButton.icon(
            onPressed: _confirmarBorrado,
            icon: const Icon(Icons.delete_outline, size: 18),
            label: const Text('Borrar'),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFDC2626),
            ),
          ),
        ],
      ),
      for (final prediccion in historial) ...<Widget>[
        _entradaPrediccion(prediccion),
        const SizedBox(height: 8),
      ],
    ];
  }

  Sorteo? _siguienteSorteo(PrediccionGuardada prediccion) {
    final lista =
        widget.state.registrosDe(prediccion.estado, prediccion.turno);
    for (final sorteo in lista) {
      if (sorteo.orden > prediccion.ordenUltimo) return sorteo;
    }
    return null;
  }

  Widget _entradaPrediccion(PrediccionGuardada prediccion) {
    final siguiente = _siguienteSorteo(prediccion);
    final fijoReal = siguiente == null || siguiente.fijos.isEmpty
        ? null
        : int.tryParse(siguiente.fijos.first);
    final acierto =
        fijoReal == null ? null : prediccion.top.contains(fijoReal);

    final Color color;
    final String etiqueta;
    if (acierto == null) {
      color = const Color(0xFF64748B);
      etiqueta = 'PENDIENTE';
    } else if (acierto) {
      color = const Color(0xFF16A34A);
      etiqueta = 'ACIERTO';
    } else {
      color = const Color(0xFFDC2626);
      etiqueta = 'FALLO';
    }

    return Card(
      shape: _forma(),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    '${nombreEstado(prediccion.estado)} · '
                    '${nombreTurno(prediccion.turno)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: color.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    etiqueta,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                IconButton(
                  tooltip: 'Borrar esta predicción',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 30,
                    minHeight: 30,
                  ),
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 17,
                    color: Color(0xFF94A3B8),
                  ),
                  onPressed: () => _borrarUna(prediccion),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Row(
              children: <Widget>[
                const Icon(
                  Icons.event_outlined,
                  size: 12,
                  color: Color(0xFF0E63C4),
                ),
                const SizedBox(width: 4),
                Text(
                  _paraTexto(prediccion, siguiente),
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0E63C4),
                  ),
                ),
                if (prediccion.secuencia1) ...<Widget>[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: const Color(0xFFBFDBFE)),
                    ),
                    child: const Text(
                      'sec. 1',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1D4ED8),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (prediccion.tieneJuego) ...<Widget>[
              const SizedBox(height: 7),
              _jugadaPrincipal(prediccion),
            ],
            const SizedBox(height: 8),
            // La predicción completa: todos los fijos, con el que salió
            // marcado. Antes se cortaban en cinco y no se veía el resto.
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final fijo in prediccion.top)
                  Container(
                    width: 34,
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: fijo == fijoReal
                          ? color.withValues(alpha: 0.15)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: fijo == fijoReal
                            ? color
                            : const Color(0xFFE2E8F0),
                        width: fijo == fijoReal ? 1.5 : 1,
                      ),
                    ),
                    child: Text(
                      fijo.toString().padLeft(2, '0'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: fijo == fijoReal
                            ? FontWeight.w900
                            : FontWeight.bold,
                        color: fijo == fijoReal ? color : null,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Flexible(
                  child: fijoReal != null
                      ? Text(
                          'Salió ${fijoReal.toString().padLeft(2, '0')}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: color,
                          ),
                        )
                      : const Text(
                          'Sin sorteo posterior todavía',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                ),
                const Spacer(),
                if (prediccion.decena != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      'decena ${prediccion.decena}',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0E63C4),
                      ),
                    ),
                  ),
                if (prediccion.terminal != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      'terminal ${prediccion.terminal}',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0E63C4),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Último sorteo: ${prediccion.ultimaFecha} · '
              '${prediccion.top.length} fijos · peso ${prediccion.total}',
              style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
            ),
            if (prediccion.motivo != null) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                '⚠ ${prediccion.motivo}',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFB45309),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// La jugada principal: los fijos que pidió la cuenta cuando se guardó la
  /// predicción, con el monto por fijo y lo que paga si pega uno.
  Widget _jugadaPrincipal(PrediccionGuardada prediccion) {
    return Container(
      padding: const EdgeInsets.fromLTRB(9, 7, 9, 8),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.savings, size: 13, color: Color(0xFF0E63C4)),
              const SizedBox(width: 5),
              const Expanded(
                child: Text(
                  'Jugada principal',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1D4ED8),
                  ),
                ),
              ),
              Text(
                '${prediccion.juego.length} fijos',
                style: const TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1D4ED8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: <Widget>[
              for (final fijo in prediccion.juego)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFF93C5FD)),
                  ),
                  child: Text(
                    fijo.toString().padLeft(2, '0'),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1D4ED8),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            '${dinero(prediccion.juegoPorFijo)} en cada uno · '
            'si pega ${dinero(prediccion.juegoPremio)} · '
            '${prediccion.juegoProbabilidad.toStringAsFixed(1)} % de llegar',
            style: const TextStyle(
              fontSize: 9.5,
              height: 1.35,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E3A8A),
            ),
          ),
        ],
      ),
    );
  }

  /// El día que se está prediciendo: el del sorteo siguiente si ya salió, o
  /// el día después del último sorteo usado mientras está pendiente.
  String _paraTexto(PrediccionGuardada prediccion, Sorteo? siguiente) {
    final proximo = siguiente?.fecha ??
        _fechaDeTexto(prediccion.ultimaFecha)?.add(const Duration(days: 1));
    if (proximo == null) return 'Para el próximo sorteo';
    final dia = proximo.day.toString().padLeft(2, '0');
    final mes = proximo.month.toString().padLeft(2, '0');
    return 'Para $dia/$mes';
  }

  /// Las fechas del historial vienen como `dd/MM/aa`.
  DateTime? _fechaDeTexto(String texto) {
    final partes = texto.split('/');
    if (partes.length != 3) return null;
    final dia = int.tryParse(partes[0]);
    final mes = int.tryParse(partes[1]);
    final anio = int.tryParse(partes[2]);
    if (dia == null || mes == null || anio == null) return null;
    return DateTime(anio < 100 ? 2000 + anio : anio, mes, dia);
  }

  Future<void> _borrarUna(PrediccionGuardada prediccion) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: const Text('Borrar predicción'),
        content: Text(
          'Se quitará del historial la de ${nombreEstado(prediccion.estado)} · '
          '${nombreTurno(prediccion.turno)}. Las demás no se tocan.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogo).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogo).pop(true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );

    if (confirmado == true) {
      await widget.state.eliminarPrediccion(prediccion.fecha);
    }
  }

  Future<void> _confirmarBorrado() async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: const Text('Borrar historial'),
        content: const Text('Se eliminarán todas las predicciones guardadas.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogo).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogo).pop(true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );

    if (confirmado == true) {
      await widget.state.borrarHistorial();
    }
  }

  // --- extras --------------------------------------------------------------

  List<Widget> _contenidoExtras() {
    if (_cargandoDatos) {
      return <Widget>[_aviso('Cargando charadas…')];
    }

    return <Widget>[
      _juegoAdivinanza(),
      const SizedBox(height: 10),
      _charadaNumerica(),
      const SizedBox(height: 10),
      _cadenaDeCharada(),
      const SizedBox(height: 10),
      _accesoAdivinanzas(),
    ];
  }

  Widget _accesoAdivinanzas() {
    return Card(
      shape: _forma(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const AdivinanzasPage()),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.auto_awesome, color: Color(0xFF2563EB)),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Adivinanzas y especiales',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Adivinanza, pronóstico, número de la suerte, Coti '
                      'Chiquita, Los Pasos, Miami Fla y más.',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _juegoAdivinanza() {
    return _tarjeta(
      titulo: 'Adivinanza lúdica',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            '¿Qué número corresponde a esta palabra?',
            style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 8),
          Text(
            _palabraJuego ?? '—',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final opcion in _opciones)
                OutlinedButton(
                  onPressed: () => _responder(opcion),
                  child: Text(opcion),
                ),
            ],
          ),
          if (_mensajeJuego != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              _mensajeJuego!,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _mensajeJuego!.startsWith('¡Bien')
                    ? const Color(0xFF16A34A)
                    : const Color(0xFFDC2626),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _nuevaAdivinanza() {
    if (_charada.isEmpty) return;
    final numeros = _charada.keys.toList();
    final azar = Random();
    final correcto = numeros[azar.nextInt(numeros.length)];
    final palabras = _charada[correcto] ?? const <String>[];
    if (palabras.isEmpty) return;

    final opciones = <String>{correcto};
    while (opciones.length < 4 && numeros.length >= 4) {
      opciones.add(numeros[azar.nextInt(numeros.length)]);
    }
    final lista = opciones.toList()..shuffle(azar);

    setState(() {
      _numeroCorrecto = correcto;
      _palabraJuego = palabras[azar.nextInt(palabras.length)];
      _opciones = lista;
      _mensajeJuego = null;
    });
  }

  void _responder(String opcion) {
    if (opcion == _numeroCorrecto) {
      setState(() => _mensajeJuego = '¡Bien! Era el $_numeroCorrecto.');
      Future<void>.delayed(const Duration(milliseconds: 900), () {
        if (mounted) _nuevaAdivinanza();
      });
    } else {
      setState(() => _mensajeJuego = 'No era $opcion. Intenta otra vez.');
    }
  }

  Widget _charadaNumerica() {
    return _tarjeta(
      titulo: 'Charada',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: const <ButtonSegment<int>>[
              ButtonSegment<int>(value: 0, label: Text('Por número')),
              ButtonSegment<int>(value: 1, label: Text('Por palabra')),
            ],
            selected: <int>{_modoCharada},
            onSelectionChanged: (seleccion) => setState(() {
              _modoCharada = seleccion.first;
              _resultadoCharada = null;
              _resultadoPalabras = null;
            }),
          ),
          const SizedBox(height: 10),
          if (_modoCharada == 0) ...<Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _buscarCharada,
                    maxLength: 2,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Número (00-99)',
                      counterText: '',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: _buscarCharadaNumero,
                  child: const Text('Buscar'),
                ),
              ],
            ),
            if (_resultadoCharada != null) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                _resultadoCharada!,
                style: const TextStyle(fontSize: 12.5, height: 1.4),
              ),
            ],
          ] else ...<Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _buscarPalabra,
                    decoration: const InputDecoration(
                      labelText: 'Palabra (ej: gato)',
                    ),
                    onSubmitted: (_) => _buscarPorPalabra(),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: _buscarPorPalabra,
                  child: const Text('Buscar'),
                ),
              ],
            ),
            if (_resultadoPalabras != null) ...<Widget>[
              const SizedBox(height: 10),
              if (_resultadoPalabras!.isEmpty)
                const Text(
                  'Sin coincidencias con esa palabra.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                )
              else
                for (final item in _resultadoPalabras!.take(20))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      '${item.palabra}: ${item.numeros}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
            ],
          ],
        ],
      ),
    );
  }

  void _buscarPorPalabra() {
    final consulta = _buscarPalabra.text.trim().toLowerCase();
    if (consulta.isEmpty) return;
    setState(() {
      _resultadoPalabras = _palabras
          .where((item) => item.palabra.toLowerCase().contains(consulta))
          .toList();
    });
  }

  void _buscarCharadaNumero() {
    final texto = _buscarCharada.text.trim().padLeft(2, '0');
    final palabras = _charada[texto];
    setState(() {
      _resultadoCharada = palabras == null || palabras.isEmpty
          ? 'Sin palabras para el $texto.'
          : '$texto · ${palabras.take(8).join(', ')}';
    });
  }

  Widget _cadenaDeCharada() {
    final items = _resultadoCadena;
    return _tarjeta(
      titulo: 'Cadena de charada',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _buscarCadena,
                  maxLength: 2,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Número (00-99)',
                    counterText: '',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: _buscarCadenaNumero,
                child: const Text('Ver cadena'),
              ),
            ],
          ),
          if (items != null) ...<Widget>[
            const SizedBox(height: 10),
            if (items.isEmpty)
              const Text(
                'Sin cadena para ese número.',
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              )
            else ...<Widget>[
              Text(
                'Después de ${items.first.numero} · ${items.first.palabra} '
                '${items.first.icono}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              for (final item in items.skip(1))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    '${item.numero} · ${item.palabra} ${item.icono}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
            ],
          ],
        ],
      ),
    );
  }

  void _buscarCadenaNumero() {
    final texto = _buscarCadena.text.trim().padLeft(2, '0');
    setState(() => _resultadoCadena = _cadena[texto] ?? <CadenaCharada>[]);
  }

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
