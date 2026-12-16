import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../export/compartir.dart';
import '../export/patron_imagen.dart';
import '../logic/color_engine.dart';
import '../logic/patron_tabla.dart';
import '../logic/vtp_actions.dart';
import '../logic/vtp_language.dart';
import '../logic/vtp_service.dart';
import '../state/app_state.dart';
import 'laboratorio_formulas_page.dart';

const Color _acento = Color(0xFF0E63C4);
const Color _tinta = Color(0xFF0F172A);
const Color _gris = Color(0xFF64748B);
const Color _borde = Color(0xFFE2E8F0);
const Color _fondoSuave = Color(0xFFF8FAFC);
const Color _ambar = Color(0xFFB45309);
const Color _ambarClaro = Color(0xFFFFF7E6);

/// Ventana de resultados del patrón: arriba el dibujo, abajo sus apariciones
/// de la más nueva a la más vieja.
///
/// En cada aparición se ven los fijos de toda la ventana —las casillas del
/// patrón con su color y el resto en blanco— y lo que salió en el objetivo.
class PatronResultadosPage extends StatefulWidget {
  const PatronResultadosPage({
    super.key,
    required this.state,
    required this.patron,
    required this.indices,
    this.filtros = FiltrosPatron.nada,
    this.vista = 1,
  });

  final AppState state;
  final PatronTabla patron;
  final Map<String, Map<int, Map<String, String>>> indices;
  final FiltrosPatron filtros;

  /// Vista de la tabla donde se dibujó: 0 Cubabingo, 1 por turnos.
  ///
  /// Las apariciones se muestran en la misma rejilla en la que se dibujó: el
  /// dibujo se hizo mirando una tabla, y cambiarla de forma hace perder la
  /// referencia de filas, meses y turnos.
  final int vista;

  @override
  State<PatronResultadosPage> createState() => _PatronResultadosPageState();
}

class _PatronResultadosPageState extends State<PatronResultadosPage> {
  List<CoincidenciaPatron> _coincidencias = const <CoincidenciaPatron>[];
  List<ConteoPatron> _objetivos = const <ConteoPatron>[];
  EntornoPatron _entorno = EntornoPatron.nada;

  /// Casillas del entorno respecto del ancla (días, turno).
  List<(int, String)> _anillo = const <(int, String)>[];

  /// Esas mismas casillas como claves de la rejilla del dibujo original.
  Set<String> _entornoClaves = const <String>{};
  int _sorteos = 0;
  VtpEjecucionVisual? _ejecucionVtp;

  @override
  void initState() {
    super.initState();
    _buscar();
  }

  void _buscar() {
    final estado = widget.patron.estado;
    _sorteos = widget.state.datos.where((s) => s.state == estado).length;
    _coincidencias = buscarPatron(
      indices: widget.indices,
      patron: widget.patron,
      filtros: widget.filtros,
      cubabingo: widget.vista == 0,
    );
    _objetivos = objetivosDe(_coincidencias);
    // El entorno es el de la vista por turnos: en Cubabingo las casillas
    // vecinas son otras y la tarjeta no se muestra.
    _anillo = widget.vista == 1
        ? anilloDePatron(widget.patron)
        : const <(int, String)>[];
    final ancla = fechaDeOrden(widget.patron.origen.first.orden);
    _entornoClaves = <String>{
      for (final (dias, turno) in _anillo)
        '${ordenDeFecha(sumarDias(ancla, dias))}|$turno',
    };
    _entorno = widget.vista == 1
        ? entornoDe(
            patron: widget.patron,
            coincidencias: _coincidencias,
            indices: widget.indices,
          )
        : EntornoPatron.nada;
  }

  @override
  Widget build(BuildContext context) {
    final patron = widget.patron;

    return Scaffold(
      backgroundColor: _fondoSuave,
      appBar: AppBar(
        title: const Text('Patrón encontrado'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: _tinta,
        actions: <Widget>[
          IconButton(
            onPressed: _exportar,
            icon: const Icon(Icons.ios_share, size: 20),
            tooltip: 'Exportar (PNG o PDF)',
          ),
          IconButton(
              onPressed: _abrirLaboratorioVtp,
              icon: const Icon(Icons.functions, size: 20),
              tooltip: widget.vista == 0
                  ? 'Ejecutar fórmula VTP en Cubabingo'
                  : 'Ejecutar fórmula VTP',
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        children: <Widget>[
          _cabecera(patron),
          if (_coincidencias.isNotEmpty && _objetivos.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            _tarjetaObjetivos(),
          ],
          if (_ejecucionVtp != null) ...<Widget>[
            const SizedBox(height: 10),
            _tarjetaEjecucionVtp(),
          ],
          if (_coincidencias.isNotEmpty && !_entorno.vacio) ...<Widget>[
            const SizedBox(height: 10),
            _tarjetaEntorno(),
          ],
          const SizedBox(height: 12),
          if (_coincidencias.isEmpty)
            _sinResultados()
          else ...<Widget>[
            Row(
              children: <Widget>[
                const Expanded(
                  child: Text(
                    'De la más nueva a la más vieja',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _gris,
                    ),
                  ),
                ),
                Text(
                  '${_coincidencias.length} apariciones',
                  style: const TextStyle(fontSize: 11, color: _gris),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final coincidencia in _coincidencias) ...<Widget>[
              _tarjetaCoincidencia(patron, coincidencia),
              const SizedBox(height: 10),
            ],
            if (_coincidencias.length >= 500)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  'Se muestran las 500 apariciones más recientes.',
                  style: TextStyle(fontSize: 10.5, color: _gris),
                ),
              ),
          ],
        ],
      ),
    );
  }

  // --- laboratorio VTP -----------------------------------------------------

  void _abrirLaboratorioVtp() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Laboratorio de fórmulas')),
        body: LaboratorioFormulasPage(
          ejecutar: (condicion, acciones) {
            final servicio = const VtpServicioEjecucionVisual();
            final ejecucion = widget.vista == 0
                ? servicio.ejecutarPatronCubabingo(
                    condicion: condicion,
                    acciones: acciones,
                    patron: widget.patron,
                    coincidencias: _coincidencias,
                    indices: widget.indices,
                  )
                : servicio.ejecutarPatron(
                    condicion: condicion,
                    acciones: acciones,
                    patron: widget.patron,
                    coincidencias: _coincidencias,
                    indices: widget.indices,
                  );
            if (mounted) setState(() => _ejecucionVtp = ejecucion);
            return ejecucion;
          },
        ),
      ),
    ));
  }

  Widget _tarjetaEjecucionVtp() {
    final lote = _ejecucionVtp!.resultados;
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Resultado de la fórmula VTP',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: _tinta)),
          const SizedBox(height: 5),
          Text(
            '${lote.total} apariciones · ${lote.aceptadas} aceptadas · '
            '${lote.rechazadas} rechazadas · ${lote.errores} errores',
            style: const TextStyle(fontSize: 11, color: _gris),
          ),
          const SizedBox(height: 4),
          const Text(
            'Los detalles de marcas, cálculos y errores aparecen dentro de cada coincidencia.',
            style: TextStyle(fontSize: 10, color: _gris),
          ),
        ],
      ),
    );
  }

  Widget _detalleEjecucionVtp(int posicion) {
    final resultados = _ejecucionVtp?.resultados.resultados;
    if (resultados == null || posicion < 0 || posicion >= resultados.length) {
      return const SizedBox.shrink();
    }
    final resultado = resultados[posicion];
    final aceptada = resultado.estado == VtpEstadoAparicion.aceptada;
    final error = resultado.estado == VtpEstadoAparicion.error;
    final color = aceptada
        ? const Color(0xFF15803D)
        : (error ? const Color(0xFFB91C1C) : _gris);
    final titulo = aceptada
        ? 'Fórmula aceptada'
        : (error ? 'Error al evaluar' : 'Condición no cumplida');
    String valor(VtpValor dato) => dato.valor.toString();

    return Container(
      margin: const EdgeInsets.only(top: 7),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(
              aceptada ? Icons.check_circle : (error ? Icons.error : Icons.remove_circle_outline),
              size: 14,
              color: color,
            ),
            const SizedBox(width: 5),
            Text(titulo, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: color)),
          ]),
          if (resultado.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(resultado.error!, style: const TextStyle(fontSize: 10, color: Color(0xFFB91C1C))),
            ),
          for (final marca in resultado.marcas)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text('Marca ${marca.referencia}: ${valor(marca.valor)}',
                  style: const TextStyle(fontSize: 10, color: _tinta)),
            ),
          for (final calculo in resultado.calculos)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text('${calculo.clave}: ${valor(calculo.valor)}',
                  style: const TextStyle(fontSize: 10, color: _tinta)),
            ),
        ],
      ),
    );
  }

  // --- exportación ---------------------------------------------------------

  Future<void> _exportar() async {
    final mensajero = ScaffoldMessenger.of(context);

    mensajero.showSnackBar(const SnackBar(
      duration: Duration(seconds: 3),
      content: Text('Generando la exportación…'),
    ));
    try {
      // La imagen usa la rejilla de meses con turnos; si el resultado es
      // demasiado alto, sale un PDF de varias páginas sin cortar tarjetas.
      final exportado = await exportarPatron(
        patron: widget.patron,
        coincidencias: _coincidencias,
        indices: widget.indices,
        filtros: widget.filtros,
        colorDe: widget.state.colorDe,
        sorteosBuscados: _sorteos,
        vista: widget.vista,
      );
      final nombre = 'patron_${widget.patron.estado}_'
          '${widget.patron.cantidad}.${exportado.extension}';
      final archivo = await archivoTemporal(nombre, exportado.bytes);
      await compartirArchivo(
        archivo,
        texto: 'Patrón ${nombreEstado(widget.patron.estado)} · '
            '${_coincidencias.length} apariciones'
            '${exportado.pdf ? ' · PDF de ${exportado.paginas} páginas' : ''}',
      );
    } catch (error) {
      mensajero.showSnackBar(SnackBar(
        duration: const Duration(seconds: 3),
        content: Text('No se pudo generar la imagen: $error'),
      ));
    }
  }

  // --- cabecera ------------------------------------------------------------

  Widget _cabecera(PatronTabla patron) {
    final desde = formatearOrden(patron.origen.first.orden);
    final hasta = formatearOrden(patron.origen.last.orden);
    final indice = widget.indices[patron.estado] ?? const <int, Map<String, String>>{};
    final ventana = ventanaDePatron(patron);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'Patrón dibujado',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _tinta,
                  ),
                ),
              ),
              _pastilla('${patron.cantidad} casillas'),
              const SizedBox(width: 6),
              _pastilla(nombreEstado(patron.estado)),
            ],
          ),
          const SizedBox(height: 10),
          _rejilla(
            indice: indice,
            inicio: ventana.$1,
            semanas: ventana.$2,
            estado: patron.estado,
            turnos: patron.turnos,
            claves: <String>{
              for (final celda in patron.origen)
                '${celda.orden}|${celda.turno}',
            },
            objetivo: patron.objetivo == null
                ? null
                : '${patron.objetivo!.orden}|${patron.objetivo!.turno}',
            entorno: _entornoClaves,
            altoMaximo: 300,
          ),
          const SizedBox(height: 10),
          Text(
            'Dibujo original: $desde → $hasta · turnos '
            '${patron.turnos.map(nombreTurno).join(', ')}',
            style: const TextStyle(fontSize: 10.5, color: _gris),
          ),
          if (patron.objetivo != null) ...<Widget>[
            const SizedBox(height: 3),
            Text(
              'Objetivo: ${patron.objetivo!.fijo.isEmpty ? 'casilla vacía' : patron.objetivo!.fijo}'
              ' · ${formatearOrden(patron.objetivo!.orden)} '
              '${nombreTurno(patron.objetivo!.turno)} '
              '${widget.filtros.mantenerAspecto || widget.vista == 0 ? '(cierra la figura)' : '(no entra en la comparación)'}',
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: _ambar,
              ),
            ),
          ],
          const SizedBox(height: 3),
          Text(
            widget.filtros.resumen,
            style: const TextStyle(fontSize: 10.5, height: 1.35, color: _gris),
          ),
          if (widget.filtros.activo) ...<Widget>[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final etiqueta in widget.filtros.etiquetas)
                  _pastilla(etiqueta),
              ],
            ),
          ],
          const SizedBox(height: 3),
          Text(
            widget.vista == 0
                ? 'En Cubabingo se busca la forma de la tabla: filas de días y '
                    'columnas de mes con turno. La casilla objetivo cierra la '
                    'figura.'
                : 'Se busca por la distancia entre las casillas: no exige caer '
                    'en el mismo día de la semana ni en el mismo mes.',
            style: const TextStyle(fontSize: 10.5, height: 1.35, color: _gris),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                '${_coincidencias.length}',
                style: const TextStyle(
                  fontSize: 26,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  color: _acento,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    _coincidencias.length == 1 ? 'aparición' : 'apariciones',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: _tinta),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                widget.filtros.global
                    ? 'en ${widget.indices.values.fold<int>(0, (a, m) => a + m.length)} días'
                    : 'en $_sorteos sorteos',
                style: const TextStyle(fontSize: 11, color: _gris),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(Icons.info_outline, size: 13, color: Color(0xFFB45309)),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Que el dibujo se repita es un hecho histórico: no cambia '
                    'la probabilidad del próximo sorteo. Sirve para estudiar '
                    'cómo se comportó la serie, no para asegurar un resultado.',
                    style: TextStyle(
                      fontSize: 10,
                      height: 1.35,
                      color: Color(0xFF92400E),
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

  /// El entorno de una aparición: el mismo anillo, corrido a su ancla.
  Set<String> _entornoDe(CoincidenciaPatron coincidencia) =>
      anilloDeCoincidencia(coincidencia);

  /// La rejilla que corresponde a la vista donde se dibujó.
  Widget _rejilla({
    required Map<int, Map<String, String>> indice,
    required DateTime inicio,
    required int semanas,
    required String estado,
    required List<String> turnos,
    required Set<String> claves,
    required String? objetivo,
    required double altoMaximo,
    Set<String> entorno = const <String>{},
  }) {
    if (widget.vista != 0) {
    return RejillaPatron(
      indice: indice,
      domingo: inicio,
      semanas: semanas,
      turnos: turnos,
      claves: claves,
      objetivo: objetivo,
      entorno: entorno,
      colorDe: widget.state.colorDe,
    );
  }
  // En Cubabingo la regilla se arma con las casillas mismas: la ventana de
  // semanas no dice nada cuando las filas son días del mes.
  return RejillaCubabingo(
    indice: indice,
    estado: estado,
    claves: claves,
    objetivo: objetivo,
    colorDe: widget.state.colorDe,
    altoMaximo: altoMaximo,
  );
  }

  /// Lo que salió en la casilla objetivo, agrupado por repeticiones.
  Widget _tarjetaObjetivos() {
    final total = _objetivos.isEmpty ? 0 : _objetivos.first.total;
    final vacios = _objetivos
        .where((c) => c.vacio)
        .fold<int>(0, (suma, c) => suma + c.veces);
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 9, 11, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.my_location, size: 14, color: _ambar),
              const SizedBox(width: 5),
              const Expanded(
                child: Text(
                  'Objetivos',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: _tinta,
                  ),
                ),
              ),
              _pastilla('$total apariciones'),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            'Lo que salió en la casilla objetivo, de más a menos repetido.'
            '${vacios > 0 ? ' $vacios quedaron vacías.' : ''}',
            style: const TextStyle(fontSize: 10, height: 1.35, color: _gris),
          ),
          const SizedBox(height: 7),
          for (var i = 0; i < _objetivos.length && i < 10; i++)
            _filaConteo(_objetivos[i], destacado: i == 0),
        ],
      ),
    );
  }

  /// El anillo de una casilla alrededor del dibujo, por repeticiones.
  Widget _tarjetaEntorno() {
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 9, 11, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.select_all, size: 14, color: _acento),
              const SizedBox(width: 5),
              const Expanded(
                child: Text(
                  'Entorno del dibujo',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: _tinta,
                  ),
                ),
              ),
              _pastilla('top 10'),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            'Los fijos de las ${_entorno.casillas} casillas vecinas del '
            'dibujo (las de al lado y las de las esquinas, como en el busca '
            'minas), en las ${_entorno.apariciones} apariciones. Un fijo '
            'cuenta una vez por aparición; en la rejilla van en azul.',
            style: const TextStyle(fontSize: 10, height: 1.35, color: _gris),
          ),
          const SizedBox(height: 7),
          for (var i = 0; i < _entorno.conteos.length; i++)
            _filaConteo(_entorno.conteos[i], destacado: i == 0),
        ],
      ),
    );
  }

  /// Una fila de conteo: el fijo, la barra y el porcentaje.
  Widget _filaConteo(ConteoPatron conteo, {required bool destacado}) {
    final color = conteo.vacio
        ? _gris
        : (destacado ? _acento : const Color(0xFF334155));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        children: <Widget>[
          Container(
            width: 34,
            padding: const EdgeInsets.symmetric(vertical: 2),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: destacado ? _acento : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: destacado ? _acento : const Color(0xFFE2E8F0),
              ),
            ),
            child: Text(
              conteo.etiqueta,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: destacado ? Colors.white : color,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: conteo.parte.clamp(0.0, 1.0),
                minHeight: 5,
                backgroundColor: const Color(0xFFF1F5F9),
                valueColor: AlwaysStoppedAnimation<Color>(
                  destacado ? _acento : const Color(0xFF93C5FD),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 26,
            child: Text(
              '×${conteo.veces}',
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
          SizedBox(
            width: 46,
            child: Text(
              conteo.porcentaje,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 9.5, color: _gris),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pastilla(String texto) => Container(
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

  Widget _sinResultados() => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _borde),
        ),
        child: const Column(
          children: <Widget>[
            Icon(Icons.search_off, size: 30, color: _gris),
            SizedBox(height: 8),
            Text(
              'Este dibujo no se repite en el historial.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: _tinta),
            ),
            SizedBox(height: 4),
            Text(
              'Probá con menos casillas, con filtros más flexibles o con otra '
              'lotería.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: _gris),
            ),
          ],
        ),
      );

  // --- una aparición -------------------------------------------------------

  Widget _tarjetaCoincidencia(
    PatronTabla patron,
    CoincidenciaPatron coincidencia,
  ) {
    final posicion = _coincidencias.indexOf(coincidencia);
    final indice = widget.indices[coincidencia.estado] ??
        const <int, Map<String, String>>{};
    final ventana = ventanaDeCoincidencia(patron, coincidencia);
    final objetivo = coincidencia.objetivoTurno == null ||
            coincidencia.ordenObjetivo == null
        ? null
        : '${coincidencia.ordenObjetivo}|${coincidencia.objetivoTurno}';

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.gesture, size: 13, color: _acento),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  coincidencia.rango,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: _tinta,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _pastilla('${nombreEstado(coincidencia.estado)} · '
                  '${nombreTurno(coincidencia.turno)}'),
            ],
          ),
          const SizedBox(height: 6),
          _rejilla(
            indice: indice,
            inicio: ventana.$1,
            semanas: ventana.$2,
            estado: coincidencia.estado,
            turnos: coincidencia.turnos,
            claves: coincidencia.claves,
            objetivo: objetivo,
            entorno: _entornoDe(coincidencia),
            altoMaximo: 240,
          ),
          if (coincidencia.objetivoTurno != null) ...<Widget>[
            const SizedBox(height: 6),
            Row(
              children: <Widget>[
                const Icon(Icons.my_location, size: 11, color: _ambar),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    coincidencia.objetivoFijo == null ||
                            coincidencia.objetivoFijo!.isEmpty
                        ? 'Objetivo: vacío · '
                            '${nombreTurno(coincidencia.objetivoTurno!)} '
                            '${formatearOrden(coincidencia.ordenObjetivo ?? 0)}'
                        : 'Objetivo: ${coincidencia.objetivoFijo} · '
                            '${nombreTurno(coincidencia.objetivoTurno!)} '
                            '${formatearOrden(coincidencia.ordenObjetivo ?? 0)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: _ambar,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (_ejecucionVtp != null)
            _detalleEjecucionVtp(posicion),
        ],
      ),
    );
  }
}

/// El dibujo dentro de su marco de semanas: una fila por semana y siete
/// columnas por turno, con todos los fijos de la ventana.
///
/// Solo las casillas del patrón llevan color; el objetivo se marca en ámbar y
/// el resto queda en blanco.
class RejillaPatron extends StatelessWidget {
  const RejillaPatron({
    super.key,
    required this.indice,
    required this.domingo,
    required this.semanas,
    required this.turnos,
    required this.claves,
    required this.colorDe,
    this.objetivo,
    this.entorno = const <String>{},
  });

  final Map<int, Map<String, String>> indice;
  final DateTime domingo;
  final int semanas;
  final List<String> turnos;
  final Set<String> claves;
  final Color? Function(String) colorDe;
  final String? objetivo;

  /// Casillas del entorno del dibujo (`aaaammdd|turno`): se pintan en azul.
  final Set<String> entorno;

  @override
  Widget build(BuildContext context) {
    if (semanas > 10) return _listaCasillas();

    return LayoutBuilder(
      builder: (context, limites) {
        // Las casillas se achican para que entren los turnos del patrón: con
        // tres bloques de siete días no puede quedar nada fuera de la tarjeta.
        final disponible =
            limites.maxWidth.isFinite ? limites.maxWidth : 330.0;
        final hueco = 8.0 * (turnos.length - 1);
        final lado = ((disponible - 26 - hueco) / (7 * turnos.length))
            .clamp(9.0, 24.0);
        final alto = lado * 0.95;
        final fuente = lado >= 20
            ? 9.5
            : (lado >= 17
                ? 8.5
                : (lado >= 13 ? 7.5 : 6.5));

        final filas = <Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const SizedBox(width: 26),
              for (var i = 0; i < turnos.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: 8),
                SizedBox(
                  width: lado * 7,
                  child: Text(
                    nombreTurno(turnos[i]),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: _acento,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),
        ];

        for (var semana = 0; semana < semanas; semana++) {
          final domingoFila = sumarDias(domingo, semana * 7);
          filas.add(
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SizedBox(
                  width: 26,
                  child: Text(
                    nombreMes(domingoFila.month).substring(0, 3).toUpperCase(),
                    style: const TextStyle(
                      fontSize: 7.5,
                      fontWeight: FontWeight.w700,
                      color: _gris,
                    ),
                  ),
                ),
                for (var t = 0; t < turnos.length; t++) ...<Widget>[
                  if (t > 0) const SizedBox(width: 8),
                  for (var d = 0; d < 7; d++)
                    _casilla(
                      sumarDias(domingoFila, d),
                      turnos[t],
                      lado,
                      alto,
                      fuente,
                    ),
                ],
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: filas,
        );
      },
    );
  }

  Widget _casilla(
    DateTime fecha,
    String turno,
    double lado,
    double alto,
    double fuente,
  ) {
    final orden = ordenDeFecha(fecha);
    final clave = '$orden|$turno';
    final fijo = indice[orden]?[turno];
    final esPatron = claves.contains(clave);
    final esObjetivo = clave == objetivo;
    final esEntorno = entorno.contains(clave);
    final colorRegla = fijo == null ? null : colorDe(fijo);

    final fondo = esPatron
        ? (colorRegla ?? const Color(0xFFEFF6FF))
        : (esObjetivo
            ? _ambarClaro
            : (esEntorno ? const Color(0xFFDBEAFE) : Colors.white));
    final borde = esObjetivo
        ? const Border.fromBorderSide(
            BorderSide(color: Color(0xFFF59E0B), width: 1.6),
          )
        : (esPatron
            ? const Border.fromBorderSide(
                BorderSide(color: _acento, width: 1.3),
              )
            : const Border.fromBorderSide(
                BorderSide(color: Color(0xFFEDF2F7), width: 0.6),
              ));

    Color texto;
    if (esPatron) {
      texto = ColorEngine.esClaro(fondo)
          ? const Color(0xFF111111)
          : Colors.white;
    } else if (esObjetivo) {
      texto = _ambar;
    } else if (esEntorno) {
      // El entorno va en azul fuerte: es lo que el estudio cuenta como vecino.
      texto = const Color(0xFF1D4ED8);
    } else {
      texto = _gris;
    }

    return Container(
      width: lado,
      height: alto,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: fondo, border: borde),
      child: (fijo == null || fijo.isEmpty)
          ? null
          : Text(
              fijo,
              style: TextStyle(
                fontSize: fuente,
                fontWeight: esEntorno
                    ? FontWeight.w800
                    : (esPatron || esObjetivo
                        ? FontWeight.w700
                        : FontWeight.w500),
                color: texto,
              ),
            ),
    );
  }

  /// Para dibujos que abarcan muchas semanas: una línea por casilla.
  Widget _listaCasillas() => const Text(
        'El dibujo abarca demasiadas semanas para mostrarlo como rejilla.',
        style: TextStyle(fontSize: 10.5, color: _gris),
      );
}

/// La figura en la rejilla de Cubabingo: los días del mes en las filas y cada
/// mes con sus turnos en las columnas, igual que la tabla.
///
/// Solo se pinta la región de la figura más dos casillas de margen: la tabla
/// entera son doce meses por tres turnos y no cabía en la tarjeta. El alto se
/// queda fijo y la región se mueve en los dos ejes, con la primera vista puesta
/// en la casilla objetivo.
class RejillaCubabingo extends StatefulWidget {
  const RejillaCubabingo({
    super.key,
    required this.indice,
    required this.estado,
    required this.claves,
    required this.colorDe,
    this.objetivo,
    this.altoMaximo = 260,
    this.margen = 2,
  });

  final Map<int, Map<String, String>> indice;

  final String estado;

  /// Casillas de la figura, como `aaaammdd|turno`.
  final Set<String> claves;

  final String? objetivo;
  final Color? Function(String) colorDe;
  final double altoMaximo;

  /// Casillas de margen alrededor de la figura.
  final int margen;

  @override
  State<RejillaCubabingo> createState() => _RejillaCubabingoState();
}

/// Una columna de la rejilla: un mes de un año con un turno.
typedef _Columna = (int, int, String);

class _RejillaCubabingoState extends State<RejillaCubabingo> {
  static const double _anchoDia = 30;
  static const double _alto = 23;
  static const double _altoTitulo = 17;
  static const double _altoTurno = 15;

  late final ScrollController _horizontal;
  late final ScrollController _vertical;

  late final List<String> _turnos;
  late final List<int> _filas;
  late final List<_Columna> _columnas;

  /// Ancho de casilla: se estira para llenar la tarjeta y solo se queda en el
  /// mínimo cuando hay tantas columnas que no entran.
  double _ancho = 34;

  @override
  void initState() {
    super.initState();
    _horizontal = ScrollController();
    _vertical = ScrollController();
    _turnos = kTurnosPorState[widget.estado] ?? const <String>['M'];
    _armarRegion();
    WidgetsBinding.instance.addPostFrameCallback((_) => _enfocar());
  }

  @override
  void dispose() {
    _horizontal.dispose();
    _vertical.dispose();
    super.dispose();
  }

  /// Columna absoluta: los años corren uno detrás de otro, así que diciembre y
  /// enero quedan pegados aunque cambie el año.
  int _absoluta(int orden, String turno) {
    final anio = orden ~/ 10000;
    final mes = (orden ~/ 100) % 100;
    final indice = _turnos.indexOf(turno);
    return (anio * 12 + mes - 1) * _turnos.length +
        (indice < 0 ? 0 : indice);
  }

  _Columna _columna(int absoluta) {
    final ancho = _turnos.length;
    // Piso, no truncamiento: la columna -1 es diciembre del año anterior.
    final mes = (absoluta - absoluta % ancho) ~/ ancho;
    final anio = (mes - mes % 12) ~/ 12;
    return (anio, mes % 12 + 1, _turnos[absoluta % ancho]);
  }

  void _armarRegion() {
    final puntos = <(int, int)>[]; // (columna absoluta, día)
    for (final clave in <String>[
      ...widget.claves,
      if (widget.objetivo != null) widget.objetivo!,
    ]) {
      final partes = clave.split('|');
      final orden = int.tryParse(partes.first);
      if (orden == null) continue;
      final turno = partes.length > 1 ? partes[1] : _turnos.first;
      puntos.add((_absoluta(orden, turno), orden % 100));
    }

    _filas = <int>[];
    _columnas = <_Columna>[];
    if (puntos.isEmpty) return;

    var colMin = puntos.first.$1;
    var colMax = colMin;
    var diaMin = puntos.first.$2;
    var diaMax = diaMin;
    for (final (columna, dia) in puntos) {
      if (columna < colMin) colMin = columna;
      if (columna > colMax) colMax = columna;
      if (dia < diaMin) diaMin = dia;
      if (dia > diaMax) diaMax = dia;
    }

    final margen = widget.margen;
    final desdeDia = (diaMin - margen).clamp(1, 31);
    final hastaDia = (diaMax + margen).clamp(1, 31);
    for (var dia = desdeDia; dia <= hastaDia; dia++) {
      _filas.add(dia);
    }

    final desdeCol = colMin - margen;
    final hastaCol = colMax + margen;
    for (var columna = desdeCol; columna <= hastaCol; columna++) {
      _columnas.add(_columna(columna));
    }
  }

  /// Deja la primera vista sobre la casilla objetivo (o la primera del dibujo).
  void _enfocar() {
    if (!mounted) return;
    final clave = widget.objetivo ??
        (widget.claves.isEmpty ? null : widget.claves.first);
    if (clave == null) return;
    final partes = clave.split('|');
    final orden = int.tryParse(partes.first);
    if (orden == null) return;
    final turno = partes.length > 1 ? partes[1] : _turnos.first;

    final columna = _columnas.indexOf(_columna(_absoluta(orden, turno)));
    final fila = _filas.indexOf(orden % 100);
    if (columna < 0 || fila < 0) return;

    final x = _anchoDia + columna * _ancho - _ancho;
    final y = _altoTitulo + _altoTurno + fila * _alto - _alto;
    if (_horizontal.hasClients) {
      _horizontal.jumpTo(x.clamp(0.0, _horizontal.position.maxScrollExtent));
    }
    if (_vertical.hasClients) {
      _vertical.jumpTo(y.clamp(0.0, _vertical.position.maxScrollExtent));
    }
  }

  @override
  Widget build(BuildContext context) {
    final columnas = _columnas.length;
    final altoTotal = _altoTitulo + _altoTurno + _filas.length * _alto;
    final altoCaja =
        altoTotal < widget.altoMaximo ? altoTotal : widget.altoMaximo;

    return LayoutBuilder(
      builder: (context, limites) {
        final disponible =
            limites.maxWidth.isFinite ? limites.maxWidth : 330.0;
        _ancho = columnas == 0
            ? 34
            : ((disponible - _anchoDia) / columnas).clamp(30.0, 72.0);
        final anchoTotal = _anchoDia + columnas * _ancho;

        return SizedBox(
          height: altoCaja,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            controller: _horizontal,
            child: SizedBox(
              width: anchoTotal,
              child: SingleChildScrollView(
                controller: _vertical,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _cabeceraMeses(),
                    _cabeceraTurnos(),
                    for (var i = 0; i < _filas.length; i++) _fila(i),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _cabeceraMeses() {
    // Los meses se agrupan de corrido: una figura que cruza de diciembre a
    // enero tiene un grupo para cada uno.
    final grupos = <(int, int, int)>[]; // (año, mes, columnas)
    for (var i = 0; i < _columnas.length; i++) {
      final (anio, mes, _) = _columnas[i];
      if (grupos.isNotEmpty && grupos.last.$1 == anio && grupos.last.$2 == mes) {
        grupos[grupos.length - 1] = (anio, mes, grupos.last.$3 + 1);
      } else {
        grupos.add((anio, mes, 1));
      }
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const SizedBox(width: _anchoDia, height: _altoTitulo),
        for (final (_, mes, ancho) in grupos)
          SizedBox(
            width: ancho * _ancho,
            height: _altoTitulo,
            child: Container(
              alignment: Alignment.center,
              color: const Color(0xFF4472C4),
              child: Text(
                nombreMes(mes).substring(0, 3).toUpperCase(),
                style: const TextStyle(
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _cabeceraTurnos() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: _anchoDia,
          height: _altoTurno,
          alignment: Alignment.center,
          color: const Color(0xFF4472C4),
          child: const Text(
            'Día',
            style: TextStyle(
              fontSize: 7.5,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
        for (final (_, _, turno) in _columnas)
          Container(
            width: _ancho,
            height: _altoTurno,
            alignment: Alignment.center,
            color: const Color(0xFF6085BF),
            child: Text(
              nombreTurno(turno),
              style: const TextStyle(
                fontSize: 7.5,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
      ],
    );
  }

  Widget _fila(int indice) {
    final dia = _filas[indice];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: _anchoDia,
          height: _alto,
          alignment: Alignment.center,
          color: const Color(0xFFEEEEEE),
          child: Text(
            dia.toString().padLeft(2, '0'),
            style: const TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              color: _tinta,
            ),
          ),
        ),
        for (final (anio, mes, turno) in _columnas) _casilla(anio, mes, dia, turno),
      ],
    );
  }

  Widget _casilla(int anio, int mes, int dia, String turno) {
    final fecha = DateTime(anio, mes, dia);
    // Un 30 de febrero no existe: la casilla se queda en blanco y sin clave.
    final existe = fecha.month == mes && fecha.day == dia;
    final orden = ordenDeFecha(fecha);
    final clave = '$orden|$turno';
    final fijo = existe ? (widget.indice[orden]?[turno]) : null;
    final esPatron = existe && widget.claves.contains(clave);
    final esObjetivo = existe && clave == widget.objetivo;
    final colorRegla = fijo == null ? null : widget.colorDe(fijo);

    final fondo = esPatron
        ? (colorRegla ?? const Color(0xFFEFF6FF))
        : (esObjetivo
            ? _ambarClaro
            : (fijo == null ? Colors.white : const Color(0xFFF8FAFC)));
    final borde = esObjetivo
        ? const Border.fromBorderSide(
            BorderSide(color: Color(0xFFF59E0B), width: 1.6),
          )
        : (esPatron
            ? const Border.fromBorderSide(
                BorderSide(color: _acento, width: 1.3),
              )
            : const Border.fromBorderSide(
                BorderSide(color: Color(0xFFEDF2F7), width: 0.6),
              ));

    Color texto;
    if (esPatron) {
      texto =
          ColorEngine.esClaro(fondo) ? const Color(0xFF111111) : Colors.white;
    } else if (esObjetivo) {
      texto = _ambar;
    } else {
      texto = _tinta;
    }

    return Container(
      width: _ancho,
      height: _alto,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: fondo, border: borde),
      child: fijo == null || fijo.isEmpty
          ? null
          : Text(
              fijo,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight:
                    esPatron || esObjetivo ? FontWeight.w700 : FontWeight.w500,
                color: esPatron || esObjetivo ? texto : _gris,
              ),
            ),
    );
  }
}
