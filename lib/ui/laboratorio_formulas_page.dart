import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../logic/patron_tabla.dart';
import '../logic/vtp_blocks.dart';
import '../logic/vtp_formula_model.dart';
import '../logic/vtp_formula_repository.dart';
import '../logic/vtp_formula_search.dart';
import '../logic/vtp_language.dart';
import '../logic/vtp_service.dart';
import '../models/sorteo.dart';
import '../state/app_state.dart';
import 'formula_resultados_page.dart';
import 'widgets/vtp_blocks_ui.dart';

/// Laboratorio de fórmulas VTP: un editor por bloques para construir los
/// filtros que aceptan o rechazan las apariciones de la vista por turnos.
///
/// El diseño sigue la pauta de los editores por bloques clásicos (Sketchware):
///
/// * una **rejilla de referencia** arriba, compacta y plegable, donde se dibuja
///   el patrón y de la que se arrastran las casillas como bloques;
/// * la **mesa de trabajo** en el centro, con el enchufe grande del filtro,
///   la pila de acciones y una bandeja para bloques sueltos;
/// * la **paleta de categorías** al costado derecho, siempre visible, con
///   bloques listos para arrastrar;
/// * un **buscador propio**: la fórmula se ejecuta sobre el histórico con
///   filtros de lotería, turno y día, y abre una ventana con los resultados
///   por rejilla.
///
/// La fórmula es el árbol que se ve: no hay texto libre ni precedencia
/// escondida. Compilar recorre el árbol y entrega bloques del motor VTP.
class LaboratorioFormulasPage extends StatefulWidget {
  const LaboratorioFormulasPage({super.key, this.ejecutar, this.repositorio, this.state});

  /// Ejecuta la fórmula compilada sobre apariciones reales, si se proporciona.
  final VtpRepositorioFormulas? repositorio;

  final AppState? state;

  final VtpEjecucionVisual Function(
    VtpBloqueVisual condicion,
    List<VtpBloqueAccion> acciones,
  )?
  ejecutar;

  @override
  State<LaboratorioFormulasPage> createState() => _LaboratorioFormulasPageState();
}

class _LaboratorioFormulasPageState extends State<LaboratorioFormulasPage> {
  static const Color _tinta = Color(0xFF0F172A);
  static const Color _suave = Color(0xFF64748B);
  static const Color _borde = Color(0xFFE2E8F0);
  static const Color _verde = Color(0xFF15803D);
  static const Color _rojo = Color(0xFFB91C1C);

  static const List<String> _columnas = <String>[
    'A',
    'B',
    'C',
    'D',
    'E',
    'F',
    'G',
  ];

  VtpDocumentoFormula _documento = VtpDocumentoFormula();
  String _nombreFormula = 'Nueva fórmula';
  String? _estadoValidacion;
  bool? _formulaCompilada;
  bool _rejillaAbierta = true;
  bool _paletaAbierta = true;
  String _categoriaActiva = 'logica';

  /// Filtros del buscador de la fórmula.
  final Set<String> _estadosBusqueda = <String>{};
  final Set<String> _turnosBusqueda = <String>{};
  bool _semana = false;
  bool _diaMes = false;
  bool _mantenerAspecto = false;

  late final VtpRepositorioFormulas _repositorio =
      widget.repositorio ?? VtpRepositorioFormulas();

  late final VtpAccionesEditor _editor = VtpAccionesEditor(
    alPulsarBloque: _editarBloque,
    alSoltarEnEnchufe: _soltarEnEnchufe,
    alPulsarEnchufeVacio: (ocupante, escribir) => _abrirHojaRapida(escribir),
  );

  // --- topes de tamaño -------------------------------------------------------

  bool _hayCupo() {
    if (_documento.cantidadNodos >= kVtpNodosMaximo ||
        _documento.acciones.length >= 100 ||
        _documento.declaraciones.length >= 100) {
      _aviso('Se alcanzó el máximo de bloques de la fórmula.');
      return false;
    }
    return true;
  }

  // --- arrastres -------------------------------------------------------------

  /// Soltar cualquier cosa sobre un enchufe de expresión.
  void _soltarEnEnchufe(
    VtpArrastre datos,
    VtpNodoFormula? ocupante,
    void Function(VtpNodoFormula?) escribir,
  ) {
    switch (datos) {
      case VtpArrastreCasilla(:final casilla):
        if (!_hayCupo()) return;
        _desplazarABandeja(ocupante);
        escribir(VtpNodoReferencia(_documento.crearId(), casilla));
        _marcarCasilla(casilla);
      case VtpArrastrePlantilla(:final plantilla):
        if (plantilla is! VtpPlantillaNodo) return;
        if (!_hayCupo()) return;
        _desplazarABandeja(ocupante);
        escribir(plantilla.crear(_documento.crearId()));
      case VtpArrastreNodo(:final nodo):
        if (nodo.id == ocupante?.id) return;
        if (ocupante != null && vtpBuscarNodo(nodo, ocupante.id) != null) {
          _aviso('Ese bloque no puede quedar dentro de sí mismo.');
          return;
        }
        _documento.extraerPorId(nodo.id);
        _desplazarABandeja(ocupante);
        escribir(nodo);
      case VtpArrastreAccion():
        return;
      case VtpArrastreDeclaracion():
        // La declaración entera solo se reordena en su pila; en un enchufe de
        // expresión se usa la ficha de la variable, no el bloque que la define.
        return;
    }
    setState(() {});
  }

  /// El bloque que vivía en el enchufe se aparta a la bandeja.
  ///
  /// Las filas de condiciones no: su árbol viejo lo aparta la escritura de
  /// la propia fila, sin sacar la fila de la pila.
  void _desplazarABandeja(VtpNodoFormula? ocupante) {
    if (ocupante == null) return;
    final esFila = _documento.condiciones.any(
      (fila) => fila.id == ocupante.id,
    );
    if (esFila) return;
    final extraido = _documento.extraerPorId(ocupante.id);
    if (extraido != null) {
      _documento.borradores.add(extraido);
    }
  }

  /// Insertar en la pila de acciones (por hueco o al final).
  void _insertarEnAcciones(int indice, VtpArrastre datos) {
    switch (datos) {
      case VtpArrastreAccion(:final accion):
        _documento.extraerAccion(accion.id);
        _documento.acciones.insert(
          indice.clamp(0, _documento.acciones.length),
          accion,
        );
      case VtpArrastrePlantilla(:final plantilla):
        if (plantilla is! VtpPlantillaAccion) return;
        if (!_hayCupo()) return;
        _documento.acciones.insert(
          indice.clamp(0, _documento.acciones.length),
          plantilla.crear(_documento.crearId()),
        );
      case VtpArrastreCasilla(:final casilla):
        if (!_hayCupo()) return;
        _documento.acciones.insert(
          indice.clamp(0, _documento.acciones.length),
          VtpAccionMarcarFormula(_documento.crearId(), casilla),
        );
        _marcarCasilla(casilla);
      case VtpArrastreNodo():
        return;
      case VtpArrastreDeclaracion():
        // Las declaraciones viven en su propia pila, no entre las acciones.
        return;
    }
    setState(() {});
  }

  static bool _aceptaEnAcciones(VtpArrastre? datos) {
    if (datos == null) return false;
    if (datos is VtpArrastreAccion) return true;
    if (datos is VtpArrastreCasilla) return true;
    return datos is VtpArrastrePlantilla &&
        datos.plantilla is VtpPlantillaAccion;
  }

  static bool _aceptaEnBandeja(VtpArrastre? datos) {
    if (datos == null) return false;
    if (datos is VtpArrastreNodo || datos is VtpArrastreCasilla) return true;
    return datos is VtpArrastrePlantilla && datos.plantilla is VtpPlantillaNodo;
  }

  void _soltarEnBandeja(VtpArrastre datos) {
    switch (datos) {
      case VtpArrastreNodo(:final nodo):
        final extraido = _documento.extraerPorId(nodo.id);
        if (extraido != null) _documento.borradores.add(extraido);
      case VtpArrastreCasilla(:final casilla):
        if (!_hayCupo()) return;
        _documento.borradores.add(
          VtpNodoReferencia(_documento.crearId(), casilla),
        );
        _marcarCasilla(casilla);
      case VtpArrastrePlantilla(:final plantilla):
        if (plantilla is! VtpPlantillaNodo) return;
        if (!_hayCupo()) return;
        _documento.borradores.add(plantilla.crear(_documento.crearId()));
      case VtpArrastreAccion():
        return;
      case VtpArrastreDeclaracion():
        // La bandeja de expresiones no recibe declaraciones: cada una sigue
        // en su pila hasta que se elimina o se reordena allá mismo.
        return;
    }
    setState(() {});
  }

  void _eliminarArrastre(VtpArrastre datos) {
    switch (datos) {
      case VtpArrastreNodo(:final nodo):
        _documento.extraerPorId(nodo.id);
      case VtpArrastreAccion(:final accion):
        _documento.extraerAccion(accion.id);
      case VtpArrastreDeclaracion(:final declaracion):
        _documento.extraerDeclaracion(declaracion.id);
      default:
        return;
    }
    setState(() {});
  }

  // --- hoja rápida (crear tocando el hueco) -----------------------------------

  Future<void> _abrirHojaRapida(void Function(VtpNodoFormula?) escribir) async {
    final creado = await showModalBottomSheet<VtpNodoFormula>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: 480,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: <Widget>[
              const Text(
                'Elige un bloque para este hueco',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              const Text(
                'También puedes arrastrar casillas de la rejilla o bloques de la paleta.',
                style: TextStyle(fontSize: 11, color: _suave),
              ),
              if (_documento.seleccionRejilla.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                _seccionHoja('Casillas del patrón', kCategoriaCasillas.color, [
                  for (final casilla in _documento.seleccionRejilla)
                    _fichaHoja(
                      casilla,
                      kCategoriaCasillas.color,
                      VtpNodoReferencia(_documento.crearId(), casilla),
                    ),
                ]),
              ],
              if (_documento.declaraciones.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                _seccionHoja('Variables declaradas', kCategoriaVariables.color, [
                  for (final declaracion in _documento.declaraciones)
                    _fichaHoja(
                      declaracion.nombre,
                      kCategoriaVariables.color,
                      VtpNodoVariable(_documento.crearId(), declaracion.nombre),
                    ),
                ]),
              ],
              for (final categoria in kCategoriasVtp.where(
                (c) => const <String>{
                      'casillas',
                      'acciones',
                      'declaraciones',
                      'variables',
                    }.contains(c.id) ==
                    false,
              ))
                _seccionHoja(categoria.nombre, categoria.color, [
                  for (final plantilla in vtpPlantillasDe(
                    categoria.id,
                  ).cast<VtpPlantillaNodo>())
                    _fichaHoja(
                      plantilla.etiqueta,
                      categoria.color,
                      plantilla.crear(_documento.crearId()),
                    ),
                ]),
            ],
          ),
        ),
      ),
    );
    if (creado == null || !mounted) return;
    setState(() => escribir(creado));
  }

  Widget _seccionHoja(String titulo, Color color, List<Widget> fichas) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                titulo,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _tinta,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: fichas),
        ],
      ),
    );
  }

  Widget _fichaHoja(String etiqueta, Color color, VtpNodoFormula nodo) {
    return InkWell(
      key: ValueKey('ficha-rapida-$etiqueta'),
      borderRadius: BorderRadius.circular(9),
      onTap: () => Navigator.of(context).pop(nodo),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: color),
        ),
        child: Text(
          etiqueta,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: vtpOscurecer(color, factor: 0.85),
          ),
        ),
      ),
    );
  }

  // --- edición de parámetros -------------------------------------------------

  Future<void> _editarBloque(VtpNodoFormula nodo) async {
    switch (nodo) {
      case VtpNodoNumero():
        final texto = await _pedirTexto(
          titulo: 'Editar número',
          etiqueta: 'Valor numérico',
          inicial: nodo.valor.toString(),
          teclado: const TextInputType.numberWithOptions(decimal: true),
        );
        if (texto == null) return;
        final numero = num.tryParse(texto.replaceAll(',', '.'));
        if (numero == null || !numero.isFinite) {
          _aviso('«$texto» no es un número válido.');
          return;
        }
        nodo.valor = numero;
      case VtpNodoReferencia():
        final referencia = await _elegirSufijoReferencia(nodo.referencia);
        if (referencia != null) nodo.referencia = referencia;
      case VtpNodoCampo():
        final campo = await showDialog<VtpCampoContexto>(
          context: context,
          builder: (context) => SimpleDialog(
            title: const Text('Dato de contexto'),
            children: <Widget>[
              for (final valor in VtpCampoContexto.values)
                ListTile(
                  dense: true,
                  title: Text(valor.etiqueta),
                  trailing: nodo.campo == valor
                      ? const Icon(Icons.check)
                      : null,
                  onTap: () => Navigator.of(context).pop(valor),
                ),
            ],
          ),
        );
        if (campo != null) nodo.campo = campo;
      case VtpNodoOperador():
        final operador = await _elegirOperador(nodo.operador);
        if (operador != null) nodo.operador = operador;
      case VtpNodoFuncion():
        final funcion = await showDialog<VtpFuncion>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Función VTP'),
            content: SizedBox(
              width: double.maxFinite,
              child: ListView(
                shrinkWrap: true,
                children: <Widget>[
                  for (final valor in VtpFuncion.values)
                    ListTile(
                      dense: true,
                      title: Text(valor.etiqueta),
                      subtitle: Text(valor.descripcion),
                      trailing: nodo.funcion == valor
                          ? const Icon(Icons.check)
                          : null,
                      onTap: () => Navigator.of(context).pop(valor),
                    ),
                ],
              ),
            ),
          ),
        );
        if (funcion != null) nodo.funcion = funcion;
      case VtpNodoRepetir():
        final texto = await _pedirTexto(
          titulo: 'Editar Repetir',
          etiqueta: 'Cantidad de repeticiones (0–1000)',
          inicial: nodo.veces.toString(),
          teclado: TextInputType.number,
        );
        if (texto == null) return;
        final veces = int.tryParse(texto.trim());
        if (veces == null || veces < 0 || veces > 1000) {
          _aviso('Repetir admite entre 0 y 1000 repeticiones.');
          return;
        }
        nodo.veces = veces;
      case VtpNodoVariable():
        final texto = await _pedirTexto(
          titulo: 'Editar variable',
          etiqueta: 'Nombre (debe estar en Declaraciones)',
          inicial: nodo.nombre,
        );
        if (texto == null) return;
        final nombre = texto.trim();
        if (nombre.isEmpty || nombre.length > 30) {
          _aviso('El nombre debe tener entre 1 y 30 caracteres.');
          return;
        }
        nodo.nombre = nombre;
      case VtpNodoSi() || VtpNodoIndice() || VtpNodoNegacion():
        return;
    }
    setState(() {});
  }

  Future<void> _editarAccion(VtpAccionFormula accion) async {
    switch (accion) {
      case VtpAccionMarcarFormula():
        final referencia = await _elegirSufijoReferencia(accion.referencia);
        if (referencia != null) accion.referencia = referencia;
      case VtpAccionCalcularFormula():
        final texto = await _pedirTexto(
          titulo: 'Nombre del cálculo',
          etiqueta: 'Clave del resultado',
          inicial: accion.clave,
        );
        if (texto == null || texto.isEmpty) return;
        accion.clave = texto.trim();
    }
    setState(() {});
  }

  /// Renombra la variable de una declaración; comprueba que no exista otra
  /// con el mismo nombre.
  Future<void> _editarDeclaracion(VtpDeclaracionFormula declaracion) async {
    final texto = await _pedirTexto(
      titulo: 'Nombre de la variable',
      etiqueta: 'Nombre (se lee en condiciones y acciones)',
      inicial: declaracion.nombre,
      campo: const ValueKey('nombre-variable-input'),
    );
    if (texto == null) return;
    final nombre = texto.trim();
    if (nombre.isEmpty || nombre.length > 30) {
      _aviso('El nombre debe tener entre 1 y 30 caracteres.');
      return;
    }
    final repetida = _documento.declaraciones.any(
      (d) => d.id != declaracion.id && d.nombre.trim() == nombre,
    );
    if (repetida) {
      _aviso('Ya hay una variable llamada «$nombre».');
      return;
    }
    setState(() => declaracion.nombre = nombre);
  }

  Future<String?> _elegirSufijoReferencia(String referencia) {
    final base = referencia.contains('.')
        ? referencia.substring(0, referencia.indexOf('.'))
        : referencia;
    return showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Referencia $referencia'),
        children: <Widget>[
          ListTile(
            leading: const Icon(Icons.grid_on_outlined),
            title: Text(base),
            subtitle: const Text('el fijo completo de la casilla'),
            onTap: () => Navigator.of(context).pop(base),
          ),
          ListTile(
            leading: const Icon(Icons.looks_one_outlined),
            title: Text('$base.1'),
            subtitle: const Text('el primer dígito del fijo'),
            onTap: () => Navigator.of(context).pop('$base.1'),
          ),
          ListTile(
            leading: const Icon(Icons.looks_two_outlined),
            title: Text('$base.2'),
            subtitle: const Text('el segundo dígito del fijo'),
            onTap: () => Navigator.of(context).pop('$base.2'),
          ),
        ],
      ),
    );
  }

  Future<VtpOperador?> _elegirOperador(VtpOperador actual) {
    Widget grupo(String titulo, Color color, List<VtpOperador> operadores) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 4),
            child: Text(
              titulo,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: vtpOscurecer(color, factor: 0.9),
              ),
            ),
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (final operador in operadores)
                InkWell(
                  borderRadius: BorderRadius.circular(9),
                  onTap: () => Navigator.of(context).pop(operador),
                  child: Container(
                    width: 44,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: operador == actual
                          ? color
                          : color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: color),
                    ),
                    child: Text(
                      operador.simbolo,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: operador == actual
                            ? Colors.white
                            : vtpOscurecer(color, factor: 0.8),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      );
    }

    return showDialog<VtpOperador>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Elegir operador'),
        content: SizedBox(
          width: 340,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                grupo('Aritmética', kCategoriaOperadores.color, <VtpOperador>[
                  VtpOperador.sumar,
                  VtpOperador.restar,
                  VtpOperador.multiplicar,
                  VtpOperador.dividir,
                  VtpOperador.modulo,
                ]),
                grupo('Comparación', kCategoriaLogica.color, <VtpOperador>[
                  VtpOperador.mayor,
                  VtpOperador.menor,
                  VtpOperador.mayorIgual,
                  VtpOperador.menorIgual,
                  VtpOperador.igual,
                  VtpOperador.distinto,
                ]),
                grupo('Lógica', kCategoriaLogica.color, <VtpOperador>[
                  VtpOperador.y,
                  VtpOperador.o,
                ]),
              ],
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );
  }

  Future<String?> _pedirTexto({
    required String titulo,
    required String etiqueta,
    required String inicial,
    TextInputType? teclado,
    ValueKey<String>? campo,
    ValueKey<String>? confirmar,
  }) {
    return showDialog<String>(
      context: context,
      builder: (context) => _DialogoTexto(
        titulo: titulo,
        etiqueta: etiqueta,
        inicial: inicial,
        teclado: teclado,
        campo: campo,
        confirmar: confirmar,
      ),
    );
  }

  // --- rejilla de referencia ---------------------------------------------------

  void _alternarCasilla(String referencia) {
    setState(() {
      if (!_documento.seleccionRejilla.remove(referencia)) {
        _documento.seleccionRejilla.add(referencia);
      }
    });
  }

  void _marcarCasilla(String referencia) {
    _documento.seleccionRejilla.add(referencia);
  }

  /// La rejilla compacta: plegable, dos filas visibles y el resto con scroll
  /// interno. No le roba el sitio a la mesa de trabajo.
  Widget _panelRejilla() {
    return AnimatedSize(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(Icons.grid_on, size: 15, color: _suave),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _documento.seleccionRejilla.isEmpty
                        ? 'Rejilla'
                        : 'Patrón: ${_documento.seleccionRejilla.join(', ')}',
                    key: const ValueKey('casilla-seleccionada'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (_documento.seleccionRejilla.isNotEmpty)
                  Text(
                    '${_documento.seleccionRejilla.length} casillas',
                    style: const TextStyle(fontSize: 10, color: _suave),
                  ),
                const SizedBox(width: 4),
                _botonFilas(-1),
                _botonFilas(1),
                IconButton(
                  key: const ValueKey('alternar-rejilla'),
                  tooltip: _rejillaAbierta
                      ? 'Esconder la rejilla'
                      : 'Mostrar la rejilla',
                  onPressed: () =>
                      setState(() => _rejillaAbierta = !_rejillaAbierta),
                  icon: Icon(
                    _rejillaAbierta ? Icons.expand_less : Icons.expand_more,
                    size: 19,
                  ),
                ),
              ],
            ),
            if (_rejillaAbierta)
              SizedBox(
                height: 34.0 * 3 + 14, // encabezado de columnas + 2 filas
                child: SingleChildScrollView(
                  child: _cuerpoRejilla(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Botón compacto de filas: suma o resta una fila de la rejilla.
  Widget _botonFilas(int delta) {
    final operable = delta > 0
        ? _documento.filasRejilla < kVtpFilasRejillaMaximo
        : _documento.filasRejilla > 1;
    return SizedBox(
      width: 24,
      height: 24,
      child: IconButton(
        key: ValueKey(
          delta > 0 ? 'agregar-fila' : 'quitar-fila',
        ),
        padding: EdgeInsets.zero,
        onPressed: operable
            ? () => setState(() => _documento.filasRejilla += delta)
            : null,
        icon: Icon(delta > 0 ? Icons.add : Icons.remove, size: 16),
      ),
    );
  }

  /// Los turnos de la lotería activa: cada fila de la rejilla del dibujo es
  /// un turno de una semana, igual que la vista por turnos de la tabla. Con
  /// Florida y New York hay dos filas por semana (Día, Tarde); con Georgia,
  /// tres (Día, Tarde, Noche).
  List<String> _turnosDelDibujo() {
    final state = widget.state;
    if (state == null) {
      return kTurnosPorState[kEstados.first] ?? const <String>['M'];
    }
    return kTurnosPorState[state.estado] ?? const <String>['M'];
  }

  Widget _cuerpoRejilla() {
    final turnos = _turnosDelDibujo();
    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            const SizedBox(width: 34),
            for (final columna in _columnas)
              Expanded(
                child: Center(
                  child: Text(
                    columna,
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: _suave,
                    ),
                  ),
                ),
              ),
          ],
        ),
        for (var fila = 1; fila <= _documento.filasRejilla; fila++)
          Row(
            children: <Widget>[
              SizedBox(
                width: 34,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '$fila',
                      style: const TextStyle(fontSize: 9, color: _suave),
                    ),
                    Text(
                      nombreTurno(turnos[(fila - 1) % turnos.length]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 6.8,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                  ],
                ),
              ),
              for (final columna in _columnas)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(1),
                    child: CasillaRejilla(
                      casilla: '$columna$fila',
                      seleccionada: _documento.seleccionRejilla.contains(
                        '$columna$fila',
                      ),
                      alPulsar: () => _alternarCasilla('$columna$fila'),
                    ),
                  ),
                ),
            ],
          ),
        const SizedBox(height: 2),
        if (_documento.seleccionRejilla.isNotEmpty)
          SizedBox(
            height: 28,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: <Widget>[
                for (final casilla in _documento.seleccionRejilla)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: _ChipCasillaArrastrable(
                      key: ValueKey('chip-casilla-$casilla'),
                      casilla: casilla,
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 2),
      ],
    );
  }

  // --- mesa de trabajo ---------------------------------------------------------

  Widget _mesa() {
    return Stack(
      children: <Widget>[
        const Positioned.fill(child: CustomPaint(painter: PintorPuntosFondo())),
        SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _tarjetaDeclaraciones(),
              const SizedBox(height: 10),
              _tarjetaCondiciones(),
              const SizedBox(height: 10),
              _tarjetaAcciones(),
              const SizedBox(height: 10),
              _tarjetaBandeja(),
              if (_estadoValidacion != null) ...<Widget>[
                const SizedBox(height: 10),
                _tarjetaResultado(),
              ],
            ],
          ),
        ),
        // La papelera vive en la mesa: cerca de los bloques, fuera del flujo.
        Positioned(
          top: 8,
          right: 8,
          child: PapeleraBloques(
            key: const ValueKey('papelera'),
            alEliminar: _eliminarArrastre,
          ),
        ),
      ],
    );
  }

  Widget _encabezadoTarjeta(String titulo, IconData icono, String nota) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icono, size: 17, color: _suave),
        const SizedBox(width: 7),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                titulo,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _tinta,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                nota,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: _suave,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tarjeta(Color colorAcento, Widget child) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _borde),
      ),
      child: child,
    );
  }

  Widget _tarjetaCondiciones() {
    final condiciones = _documento.condiciones;
    return _tarjeta(
      kCategoriaCasillas.color,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _encabezadoTarjeta(
            'Condiciones',
            Icons.filter_alt_outlined,
            'La o las condiciones que deciden si cada aparición de la vista '
                'por turnos pasa o queda rechazada. Varias filas se unen con '
                'y / o.',
          ),
          const SizedBox(height: 10),
          if (condiciones.isEmpty)
            EnchufeVtp(
              key: const ValueKey('enchufe-filtro'),
              contenido: null,
              escribir: _agregarFila,
              editor: _editor,
              pista: 'comparación o lógica',
              amplio: true,
            )
          else ...<Widget>[
            for (var i = 0; i < condiciones.length; i++) ...<Widget>[
              if (i > 0) ...<Widget>[
                const SizedBox(height: 6),
                _chipConector(i - 1),
                const SizedBox(height: 6),
              ],
              Align(
                alignment: Alignment.centerLeft,
                child: EnchufeVtp(
                  key: ValueKey(i == 0 ? 'enchufe-filtro' : 'enchufe-condicion-$i'),
                  contenido: condiciones[i],
                  escribir: (nuevo) => _escribirFila(i, nuevo),
                  editor: _editor,
                  pista: 'comparación o lógica',
                ),
              ),
            ],
            const SizedBox(height: 8),
            _enchufeAgregarCondicion(),
          ],
        ],
      ),
    );
  }

  /// El enchufe de agregar otra condición al final de la pila.
  Widget _enchufeAgregarCondicion() {
    return EnchufeVtp(
      key: const ValueKey('enchufe-agregar-condicion'),
      contenido: null,
      escribir: _agregarFila,
      editor: _editor,
      pista: '+ otra condición',
    );
  }

  /// Escribe en la fila `i`: el árbol anterior se aparta a la bandeja y la
  /// fila queda en su sitio con el nuevo.
  void _escribirFila(int i, VtpNodoFormula? nuevo) {
    if (nuevo == null) {
      _quitarFila(i);
      return;
    }
    if (i < _documento.condiciones.length) {
      final anterior = _documento.condiciones[i];
      if (anterior.id == nuevo.id) return;
      // El árbol viejo se aparta sin sacar la fila de la pila.
      _documento.borradores.add(anterior);
      _documento.condiciones[i] = nuevo;
    } else {
      _documento.condiciones.add(nuevo);
    }
  }

  void _agregarFila(VtpNodoFormula? nuevo) {
    if (nuevo == null) return;
    _documento.condiciones.add(nuevo);
    if (_documento.condiciones.length > 1 &&
        _documento.conectores.length < _documento.condiciones.length - 1) {
      _documento.conectores.add(VtpOperador.y);
    }
  }

  void _quitarFila(int i) {
    _documento.condiciones.removeAt(i);
    if (_documento.conectores.isNotEmpty) {
      _documento.conectores.removeAt(i > 0 ? i - 1 : 0);
    }
  }

  /// El conector entre dos filas: y / o, se alterna al tocarlo.
  Widget _chipConector(int indice) {
    final conector = _documento.conectores[indice];
    final esY = conector == VtpOperador.y;
    return Align(
      alignment: Alignment.center,
      child: InkWell(
        key: ValueKey('conector-$indice'),
        borderRadius: BorderRadius.circular(10),
        onTap: () => setState(() {
          _documento.conectores[indice] =
              esY ? VtpOperador.o : VtpOperador.y;
        }),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: esY
                ? const Color(0xFFEDE7F6)
                : const Color(0xFFFFF3E0),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: esY ? const Color(0xFF7C4DFF) : const Color(0xFFEF6C00),
            ),
          ),
          child: Text(
            conector.simbolo == 'y' ? 'y (todas)' : 'o (alguna)',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: esY
                  ? const Color(0xFF5E35B1)
                  : const Color(0xFFE65100),
            ),
          ),
        ),
      ),
    );
  }

  /// La pila de declaraciones: variables que corren antes de las
  /// condiciones, de arriba abajo.
  Widget _tarjetaDeclaraciones() {
    final declaraciones = _documento.declaraciones;
    return _tarjeta(
      kCategoriaDeclaraciones.color,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _encabezadoTarjeta(
            'Declaraciones',
            Icons.numbers_outlined,
            'Variables que se calculan primero, en cada aparición, y que '
                'las condiciones y acciones pueden leer por su nombre.',
          ),
          const SizedBox(height: 8),
          if (declaraciones.isEmpty)
            _huecoDeclaracionesVacio()
          else
            DragTarget<VtpArrastre>(
              key: const ValueKey('pila-declaraciones'),
              onWillAcceptWithDetails: (detalles) =>
                  _aceptaEnDeclaraciones(detalles.data),
              onAcceptWithDetails: (detalles) => _insertarEnDeclaraciones(
                declaraciones.length,
                detalles.data,
              ),
              builder: (context, candidatos, _) {
                final resaltado =
                    candidatos.isNotEmpty &&
                    _aceptaEnDeclaraciones(candidatos.first);
                return Container(
                  decoration: resaltado
                      ? BoxDecoration(
                          color: kCategoriaDeclaraciones.color.withValues(
                            alpha: 0.08,
                          ),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                            color: kCategoriaDeclaraciones.color,
                            width: 1.2,
                          ),
                        )
                      : null,
                  child: Column(
                    children: <Widget>[
                      for (var i = 0; i <= declaraciones.length; i++) ...<Widget>[
                        _huecoInsertarDeclaracion(i),
                        if (i < declaraciones.length)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: BloqueDeclaracionEditor(
                              declaracion: declaraciones[i],
                              editor: _editor,
                              alPulsar: () =>
                                  _editarDeclaracion(declaraciones[i]),
                            ),
                          ),
                      ],
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _huecoDeclaracionesVacio() {
    return DragTarget<VtpArrastre>(
      key: const ValueKey('zona-declaraciones'),
      onWillAcceptWithDetails: (detalles) =>
          _aceptaEnDeclaraciones(detalles.data),
      onAcceptWithDetails: (detalles) => _insertarEnDeclaraciones(
        _documento.declaraciones.length,
        detalles.data,
      ),
      builder: (context, candidatos, _) {
        final resaltado = candidatos.isNotEmpty;
        return Container(
          height: 62,
          width: double.infinity,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: resaltado
                ? kCategoriaDeclaraciones.color.withValues(alpha: 0.08)
                : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: resaltado
                  ? kCategoriaDeclaraciones.color
                  : _borde,
              width: resaltado ? 1.3 : 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'Arrastra Definir variable de la paleta\n'
              'para crear variables y operaciones',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.5,
                color: resaltado
                    ? kCategoriaDeclaraciones.color
                    : _suave,
                height: 1.3,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _huecoInsertarDeclaracion(int indice) {
    return DragTarget<VtpArrastre>(
      key: ValueKey('hueco-declaraciones-$indice'),
      onWillAcceptWithDetails: (detalles) =>
          _aceptaEnDeclaraciones(detalles.data),
      onAcceptWithDetails: (detalles) =>
          _insertarEnDeclaraciones(indice, detalles.data),
      builder: (context, candidatos, _) {
        final resaltado = candidatos.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          height: resaltado ? 10 : 4,
          margin: const EdgeInsets.symmetric(vertical: 1),
          decoration: BoxDecoration(
            color: resaltado
                ? kCategoriaDeclaraciones.color.withValues(alpha: 0.45)
                : null,
            borderRadius: BorderRadius.circular(3),
          ),
        );
      },
    );
  }

  static bool _aceptaEnDeclaraciones(VtpArrastre? datos) {
    if (datos == null) return false;
    if (datos is VtpArrastreDeclaracion) return true;
    return datos is VtpArrastrePlantilla &&
        datos.plantilla is VtpPlantillaDeclaracion;
  }

  void _insertarEnDeclaraciones(int indice, VtpArrastre datos) {
    switch (datos) {
      case VtpArrastreDeclaracion(:final declaracion):
        _documento.extraerDeclaracion(declaracion.id);
        _documento.declaraciones.insert(
          indice.clamp(0, _documento.declaraciones.length),
          declaracion,
        );
      case VtpArrastrePlantilla(:final plantilla):
        if (plantilla is! VtpPlantillaDeclaracion) return;
        if (!_hayCupo()) return;
        // La nueva variable arranca con el nombre siguiente libre (x, y,
        // z…): así se pueden declarar varias seguidas para encadenar
        // operaciones sin pisar el nombre de la anterior.
        final creada = plantilla.crear(_documento.crearId());
        creada.nombre = vtpNombreVariableSiguiente(
          _documento.declaraciones.map((d) => d.nombre.trim()),
        );
        _documento.declaraciones.insert(
          indice.clamp(0, _documento.declaraciones.length),
          creada,
        );
      default:
        return;
    }
    setState(() {});
  }

  Widget _tarjetaAcciones() {
    final acciones = _documento.acciones;
    return _tarjeta(
      kCategoriaAcciones.color,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _encabezadoTarjeta(
            'Acciones',
            Icons.play_arrow_outlined,
            'Se ejecutan sobre las apariciones que el filtro acepta: marcar '
                'casillas o calcular valores.',
          ),
          const SizedBox(height: 8),
          if (acciones.isEmpty)
            _huecoAccionesVacio()
          else
            DragTarget<VtpArrastre>(
              key: const ValueKey('pila-acciones'),
              onWillAcceptWithDetails: (detalles) =>
                  _aceptaEnAcciones(detalles.data),
              onAcceptWithDetails: (detalles) =>
                  _insertarEnAcciones(acciones.length, detalles.data),
              builder: (context, candidatos, _) {
                final resaltado =
                    candidatos.isNotEmpty &&
                    _aceptaEnAcciones(candidatos.first);
                return Container(
                  decoration: resaltado
                      ? BoxDecoration(
                          color: kCategoriaAcciones.color.withValues(
                            alpha: 0.08,
                          ),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                            color: kCategoriaAcciones.color,
                            width: 1.2,
                          ),
                        )
                      : null,
                  child: Column(
                    children: <Widget>[
                      for (var i = 0; i <= acciones.length; i++) ...<Widget>[
                        _huecoInsertarAccion(i),
                        if (i < acciones.length)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: BloqueAccionEditor(
                              accion: acciones[i],
                              editor: _editor,
                              alPulsar: () => _editarAccion(acciones[i]),
                            ),
                          ),
                      ],
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _huecoAccionesVacio() {
    return DragTarget<VtpArrastre>(
      key: const ValueKey('zona-acciones'),
      onWillAcceptWithDetails: (detalles) => _aceptaEnAcciones(detalles.data),
      onAcceptWithDetails: (detalles) =>
          _insertarEnAcciones(_documento.acciones.length, detalles.data),
      builder: (context, candidatos, _) {
        final resaltado = candidatos.isNotEmpty;
        return Container(
          height: 74,
          width: double.infinity,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: resaltado
                ? kCategoriaAcciones.color.withValues(alpha: 0.08)
                : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: resaltado ? kCategoriaAcciones.color : _borde,
              width: resaltado ? 1.3 : 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'Arrastra aquí Marcar o Calcular de la paleta,\n'
              'o una casilla de la rejilla para marcarla',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.5,
                color: resaltado ? kCategoriaAcciones.color : _suave,
                height: 1.3,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _huecoInsertarAccion(int indice) {
    return DragTarget<VtpArrastre>(
      key: ValueKey('hueco-acciones-$indice'),
      onWillAcceptWithDetails: (detalles) => _aceptaEnAcciones(detalles.data),
      onAcceptWithDetails: (detalles) =>
          _insertarEnAcciones(indice, detalles.data),
      builder: (context, candidatos, _) {
        final resaltado = candidatos.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          height: resaltado ? 10 : 4,
          margin: const EdgeInsets.symmetric(vertical: 1),
          decoration: BoxDecoration(
            color: resaltado
                ? kCategoriaAcciones.color.withValues(alpha: 0.45)
                : null,
            borderRadius: BorderRadius.circular(3),
          ),
        );
      },
    );
  }

  Widget _tarjetaBandeja() {
    final borradores = _documento.borradores;
    return _tarjeta(
      kCategoriaValores.color,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _encabezadoTarjeta(
            'Bandeja',
            Icons.inbox_outlined,
            'Bloques sueltos que aún no forman parte de la fórmula.',
          ),
          const SizedBox(height: 8),
          DragTarget<VtpArrastre>(
            key: const ValueKey('zona-bandeja'),
            onWillAcceptWithDetails: (detalles) =>
                _aceptaEnBandeja(detalles.data),
            onAcceptWithDetails: (detalles) => _soltarEnBandeja(detalles.data),
            builder: (context, candidatos, _) {
              final resaltado =
                  candidatos.isNotEmpty && _aceptaEnBandeja(candidatos.first);
              return Container(
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: resaltado
                      ? const Color(0xFFF0F9FF)
                      : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: resaltado ? const Color(0xFF2563EB) : _borde,
                  ),
                ),
                child: borradores.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Center(
                          child: Text(
                            'Suelta aquí bloques que quieras apartar',
                            style: TextStyle(fontSize: 10.5, color: _suave),
                          ),
                        ),
                      )
                    : Wrap(
                        spacing: 6,
                        runSpacing: 2,
                        children: <Widget>[
                          for (final borrador in borradores)
                            BloqueExpr(
                              key: ValueKey('borrador-${borrador.id}'),
                              nodo: borrador,
                              editor: _editor,
                            ),
                        ],
                      ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _tarjetaResultado() {
    final compilada = _formulaCompilada == true;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: compilada ? const Color(0xFFF0FDF4) : const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: compilada ? const Color(0xFFBBF7D0) : const Color(0xFFFECACA),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            compilada ? Icons.check_circle : Icons.error_outline,
            size: 18,
            color: compilada ? _verde : _rojo,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              _estadoValidacion!,
              key: const ValueKey('estado-validacion-formula'),
              style: TextStyle(
                fontSize: 11.5,
                height: 1.4,
                color: compilada
                    ? const Color(0xFF166534)
                    : const Color(0xFF991B1B),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- paleta lateral -----------------------------------------------------------

  /// La paleta de Sketchware: al costado derecho, estrecha, con las categorías
  /// en vertical y los bloques de la categoría activa apilados con scroll.
  Widget _paleta() {
    return Container(
      width: 92,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(left: BorderSide(color: _borde)),
      ),
      child: Column(
        children: <Widget>[
          // Encabezado plegable.
          InkWell(
            key: const ValueKey('alternar-paleta'),
            onTap: () => setState(() => _paletaAbierta = !_paletaAbierta),
            child: SizedBox(
              height: 30,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    _paletaAbierta
                        ? Icons.chevron_right
                        : Icons.chevron_left,
                    size: 17,
                    color: _suave,
                  ),
                ],
              ),
            ),
          ),
          if (_paletaAbierta)
            Expanded(
              child: Column(
                children: <Widget>[
                  // Las categorías apiladas en vertical, todas visibles.
                  Column(
                    children: <Widget>[
                      for (final categoria in kCategoriasVtp)
                        _pestanaCategoria(categoria),
                    ],
                  ),
                  const Divider(height: 1, color: _borde),
                  // Los bloques de la categoría activa.
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
                      children: <Widget>[
                        if (_categoriaActiva == 'casillas')
                          _contenidoCategoriaCasillas()
                        else if (_categoriaActiva == 'variables')
                          _contenidoCategoriaVariables()
                        else
                          for (final plantilla in vtpPlantillasDe(
                            _categoriaActiva,
                          ))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: _vistaPlantilla(plantilla),
                            ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            Expanded(child: Container()),
        ],
      ),
    );
  }

  Widget _pestanaCategoria(VtpCategoriaBloque categoria) {
    final activa = categoria.id == _categoriaActiva;
    return InkWell(
      key: ValueKey('paleta-tab-${categoria.id}'),
      onTap: () => setState(() => _categoriaActiva = categoria.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: activa
              ? categoria.color.withValues(alpha: 0.16)
              : Colors.white,
          border: Border(
            left: BorderSide(
              color: activa ? categoria.color : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Text(
          categoria.nombre,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: activa
                ? vtpOscurecer(categoria.color, factor: 0.85)
                : _suave,
          ),
        ),
      ),
    );
  }

  Widget _contenidoCategoriaCasillas() {
    if (_documento.seleccionRejilla.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Text(
          'Toca casillas en la rejilla y arrástralas a la mesa.',
          style: TextStyle(fontSize: 9.5, color: _suave, height: 1.3),
        ),
      );
    }
    return Column(
      children: <Widget>[
        for (final casilla in _documento.seleccionRejilla)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: _ChipCasillaArrastrable(casilla: casilla),
            ),
          ),
      ],
    );
  }

  Widget _contenidoCategoriaVariables() {
    if (_documento.declaraciones.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Text(
          'Define variables en la pila de Declaraciones\n'
          'y aparecerán acá para arrastrarlas.',
          style: TextStyle(fontSize: 9.5, color: _suave, height: 1.3),
        ),
      );
    }
    return Column(
      children: <Widget>[
        for (final declaracion in _documento.declaraciones)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: _ChipVariableArrastrable(nombre: declaracion.nombre),
            ),
          ),
      ],
    );
  }

  Widget _vistaPlantilla(VtpPlantilla plantilla) {
    final Widget vista;
    switch (plantilla) {
      case VtpPlantillaNodo():
        vista = BloqueExpr(
          nodo: plantilla.crear('v0'),
          editor: VtpAccionesEditor.vacia,
          estatico: true,
        );
      case VtpPlantillaAccion():
        // En la paleta estrecha la etiqueta dice más que el bloque entero.
        vista = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              plantilla.etiqueta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: _suave,
              ),
            ),
            BloqueAccionEditor(
              accion: plantilla.crear('v0'),
              editor: VtpAccionesEditor.vacia,
              alPulsar: () {},
              estatico: true,
            ),
          ],
        );
      case VtpPlantillaDeclaracion():
        vista = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              plantilla.etiqueta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: _suave,
              ),
            ),
            BloqueDeclaracionEditor(
              declaracion: plantilla.crear('v0'),
              editor: VtpAccionesEditor.vacia,
              alPulsar: () {},
              estatico: true,
            ),
          ],
        );
    }
    return LongPressDraggable<VtpArrastre>(
      data: VtpArrastrePlantilla(plantilla),
      feedback: Material(
        type: MaterialType.transparency,
        child: MediaQuery.withNoTextScaling(child: vista),
      ),
      childWhenDragging: Opacity(
        opacity: 0.35,
        child: vista,
      ),
      child: vista,
    );
  }

  // --- barra superior --------------------------------------------------------------

  Widget _barraSuperior() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
      child: Row(
        children: <Widget>[
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: _renombrarFormula,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Icon(Icons.functions, size: 14, color: _suave),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        _nombreFormula,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _tinta,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.edit_outlined, size: 13, color: _suave),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            key: const ValueKey('guardar-formula'),
            tooltip: 'Guardar fórmula',
            icon: const Icon(Icons.save_outlined, size: 20),
            onPressed: _guardarFormula,
          ),
          IconButton(
            key: const ValueKey('cargar-formula'),
            tooltip: 'Abrir fórmula guardada',
            icon: const Icon(Icons.folder_open_outlined, size: 20),
            onPressed: _cargarFormula,
          ),
          FilledButton.tonalIcon(
            key: const ValueKey('validar-formula'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            onPressed: _validarFormula,
            icon: const Icon(Icons.check_circle_outline, size: 18),
            label: const Text('Validar'),
          ),
        ],
      ),
    );
  }

  Future<void> _renombrarFormula() async {
    final texto = await _pedirTexto(
      titulo: 'Nombre de la fórmula',
      etiqueta: 'Nombre',
      inicial: _nombreFormula,
    );
    if (texto == null || texto.isEmpty || !mounted) return;
    setState(() => _nombreFormula = texto);
  }

  // --- guardar y abrir --------------------------------------------------------------

  Future<void> _guardarFormula() async {
    if (_documento.estaVacio) {
      _aviso('La fórmula está vacía: arrastra al menos una condición.');
      return;
    }
    final texto = await _pedirTexto(
      titulo: 'Guardar fórmula VTP',
      etiqueta: 'Nombre de la fórmula',
      inicial: _nombreFormula == 'Nueva fórmula' ? '' : _nombreFormula,
      campo: const ValueKey('nombre-formula-input'),
      confirmar: const ValueKey('confirmar-guardar-formula'),
    );
    if (texto == null || texto.isEmpty || !mounted) return;
    try {
      await _repositorio.guardar(nombre: texto, contenido: _documento.aJson());
      if (!mounted) return;
      setState(() => _nombreFormula = texto);
      _aviso('Fórmula «$texto» guardada.');
    } on Object catch (error) {
      if (!mounted) return;
      _aviso('No se pudo guardar: $error');
    }
  }

  Future<void> _cargarFormula() async {
    try {
      final formulas = await _repositorio.listar();
      if (!mounted) return;
      if (formulas.isEmpty) {
        _aviso('Todavía no hay fórmulas guardadas.');
        return;
      }
      final elegida = await showDialog<VtpFormulaGuardada>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Abrir fórmula VTP'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: <Widget>[
                for (final formula in formulas)
                  ListTile(
                    key: ValueKey('formula-guardada-${formula.nombre}'),
                    leading: const Icon(Icons.functions),
                    title: Text(formula.nombre),
                    subtitle: Text(
                      'Actualizada: ${formula.actualizada.toLocal()}',
                    ),
                    onTap: () => Navigator.of(dialogContext).pop(formula),
                  ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar'),
            ),
          ],
        ),
      );
      if (elegida == null || !mounted) return;
      final contenido = Map<String, dynamic>.from(elegida.contenido);
      final esVersion2 = contenido['version'] == 2;
      final documento = esVersion2
          ? VtpDocumentoFormula.desdeJson(contenido)
          : VtpDocumentoFormula.desdeLegado(contenido);
      setState(() {
        _documento = documento;
        _nombreFormula = elegida.nombre;
        _estadoValidacion = null;
        _formulaCompilada = null;
      });
      if (!esVersion2) {
        _aviso('Fórmula convertida al nuevo editor de bloques.');
      }
    } on Object catch (error) {
      if (!mounted) return;
      _aviso('No se pudo abrir la fórmula: $error');
    }
  }

  // --- validación y búsqueda -------------------------------------------------------

  void _validarFormula() {
    try {
      final hallazgos = _documento.analizar();
      final errores = hallazgos
          .where((hallazgo) => hallazgo.esError)
          .toList(growable: false);
      if (errores.isNotEmpty) {
        setState(() {
          _formulaCompilada = false;
          _estadoValidacion = errores
              .map((hallazgo) => hallazgo.mensaje)
              .join(' ');
        });
        return;
      }

      final compilada = _documento.compilar();
      if (widget.ejecutar == null) {
        const VtpCompiladorVisual().compilarRegla(
          condicion: compilada.condicion,
          acciones: compilada.acciones,
        );
        setState(() {
          _formulaCompilada = true;
          _estadoValidacion =
              'Bloques compilados correctamente. La fórmula no se ejecutó.';
        });
        return;
      }

      final ejecucion = widget.ejecutar!.call(
        compilada.condicion,
        compilada.acciones,
      );
      final estadisticas = ejecucion.estadisticas;
      final detalleCalculos = estadisticas.calculos.values
          .map(
            (dato) =>
                '${dato.clave}: suma ${dato.suma}, mín. ${dato.minimo}, '
                'máx. ${dato.maximo}, prom. ${dato.promedio}',
          )
          .join(' · ');
      final detalleSeries = estadisticas.porSerie.values
          .map(
            (serie) =>
                '${serie.estado} ${serie.turno}: ${serie.aceptadas}/${serie.total} '
                'aceptadas',
          )
          .join(' · ');
      setState(() {
        _formulaCompilada = true;
        _estadoValidacion =
            'Ejecución completada: '
            '${ejecucion.resultados.aceptadas} aceptadas, '
            '${ejecucion.resultados.rechazadas} rechazadas y '
            '${ejecucion.resultados.errores} con error.'
            '${detalleCalculos.isEmpty ? '' : ' Estadísticas: $detalleCalculos.'}'
            '${detalleSeries.isEmpty ? '' : ' Por serie: $detalleSeries.'}';
      });
    } on Object catch (error) {
      setState(() {
        _formulaCompilada = false;
        _estadoValidacion = error.toString().replaceFirst(
          'FormatException: ',
          '',
        );
      });
    }
  }

  /// Hoja de filtros del buscador y ejecución de la búsqueda.
  Future<void> _abrirBusqueda() async {
    final state = widget.state;
    if (state == null) {
      _aviso('El buscador necesita la base de datos de la app.');
      return;
    }
    if (_documento.condiciones.isEmpty) {
      _aviso('Primero arma la condición del filtro.');
      return;
    }

    var estados = <String>{..._estadosBusqueda};
    var turnos = <String>{..._turnosBusqueda};
    var semana = _semana;
    var diaMes = _diaMes;
    var mantenerAspecto = _mantenerAspecto;

    // Los turnos de TODAS las loterías se ofrecen siempre —Georgia trae la
    // Noche—: los que se marcan se aplican solo a las loterías que tienen
    // ese turno. Florida y New York no tienen Noche, así que marcarla no
    // cambia nada en ellas.
    final turnosDisponibles = <String>[
      for (final estado in kEstados)
        ...? kTurnosPorState[estado] ?? const <String>['M'],
    ].toSet().toList()
      ..sort((a, b) => a.compareTo(b));

    final lanzar = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (hoja) => StatefulBuilder(
        builder: (context, refrescar) {
          final alto = MediaQuery.of(context).size.height;
          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: alto * 0.85),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const Text(
                      'Buscar con la fórmula',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (_documento.resumenDeclaraciones.isNotEmpty) ...<Widget>[
                      Text(
                        'Declaraciones: ${_documento.resumenDeclaraciones}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFB45309),
                        ),
                      ),
                      const SizedBox(height: 2),
                    ],
                    Text(
                      'Condición: ${_documento.resumen}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'El patrón que se busca es el que forman las casillas que '
                          'usa la fórmula; cada sorteo del histórico que pase '
                          'estos filtros recibe su rejilla y se evalúa la '
                          'condición.',
                      style: const TextStyle(
                        fontSize: 11.5,
                        height: 1.35,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            _tituloFiltro('Loterías'),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: <Widget>[
                                for (final estado in kEstados)
                                  _chipFiltro(
                                    nombreEstado(estado),
                                    estados.contains(estado),
                                    () => refrescar(
                                      () => estados.contains(estado)
                                          ? estados.remove(estado)
                                          : estados.add(estado),
                                    ),
                                  ),
                              ],
                            ),
                            _tituloFiltro('Turnos'),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: <Widget>[
                                for (final turno in turnosDisponibles)
                                  _chipFiltro(
                                    nombreTurno(turno),
                                    turnos.contains(turno),
                                    () => refrescar(
                                      () => turnos.contains(turno)
                                          ? turnos.remove(turno)
                                          : turnos.add(turno),
                                    ),
                                  ),
                              ],
                            ),
                            const Padding(
                              padding: EdgeInsets.only(top: 6),
                              child: Text(
                                'Sin turnos marcados se buscan todos los turnos '
                                'de cada lotería: Florida y New York (Día, '
                                'Tarde) y Georgia (Día, Tarde, Noche). Al '
                                'marcar turnos, cada lotería se busca solo en '
                                'los que tiene: la Noche solo existe en '
                                'Georgia.',
                                style: TextStyle(
                                  fontSize: 10,
                                  height: 1.3,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ),
                            _tituloFiltro('Día del ancla'),
                            _opcionFiltro(
                              'Mismo día de la semana',
                              'El sorteo ancla cae el mismo día de la semana '
                                  'que el sorteo activo de la tabla.',
                              semana,
                              (v) => refrescar(() => semana = v),
                            ),
                            _opcionFiltro(
                              'Mismo día del mes',
                              'El sorteo ancla cae el mismo día del mes que el '
                                  'sorteo activo de la tabla.',
                              diaMes,
                              (v) => refrescar(() => diaMes = v),
                            ),
                            _tituloFiltro('Forma del patrón'),
                            _opcionFiltro(
                              'Mantener aspecto',
                              'Solo cuentan las apariciones donde ninguna '
                                  'casilla del patrón cruza el borde de la '
                                  'semana y la figura se ve tal como se '
                                  'dibujó.',
                              mantenerAspecto,
                              (v) => refrescar(() => mantenerAspecto = v),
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
                            onPressed: () => Navigator.of(hoja).pop(false),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                            ),
                            icon: const Icon(Icons.close, size: 17),
                            label: const Text(
                              'Cancelar',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            key: const ValueKey('buscar-formula'),
                            onPressed: () => Navigator.of(hoja).pop(true),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 44),
                            ),
                            icon: const Icon(Icons.search, size: 17),
                            label: const Text(
                              'Buscar',
                              style: TextStyle(fontSize: 13),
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
      ),
    );

    if (lanzar != true || !mounted) return;

    // Guarda los filtros elegidos para la próxima.
    _estadosBusqueda
      ..clear()
      ..addAll(estados);
    _turnosBusqueda
      ..clear()
      ..addAll(turnos);
    _semana = semana;
    _diaMes = diaMes;
    _mantenerAspecto = mantenerAspecto;

    try {
      final compilada = _documento.compilar();
      final indices = indicesDe(state.datos);
      final activo = _sorteoActivo(state);
      if (activo == null) {
        _aviso('No hay un sorteo activo para fijar la referencia del día.');
        return;
      }
      final filtros = FiltrosFormula(
        estados: estados,
        turnos: turnos,
        semana: semana,
        diaMes: diaMes,
        mantenerAspecto: mantenerAspecto,
      );
      final busqueda = VtpBuscadorFormula().buscar(
        formula: compilada,
        indices: indices,
        datos: state.datos,
        referencia: activo,
        patron: _documento.celdasUsadas(),
        filtros: filtros,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => FormulaResultadosPage(
            busqueda: busqueda,
            nombre: _nombreFormula,
            filtros: filtros,
            resumen: _documento.resumen,
            resumenDeclaraciones: _documento.resumenDeclaraciones,
            patronDibujo: _documento.celdasUsadas(),
            filasDibujo: _documento.filasRejilla,
            indices: indices,
            referencia: activo,
            colorDe: state.colorDe,
          ),
        ),
      );
    } on Object catch (error) {
      _aviso('No se pudo buscar: $error');
    }
  }


  /// El sorteo más reciente de la lotería activa: fija el día de referencia
  /// de los filtros de semana y día del mes.
  Sorteo? _sorteoActivo(AppState state) {
    final deLaLoteria = state.datos
        .where((s) => s.state == state.estado)
        .toList(growable: false);
    if (deLaLoteria.isEmpty) return null;
    deLaLoteria.sort((a, b) => b.orden.compareTo(a.orden));
    return deLaLoteria.first;
  }

  Widget _tituloFiltro(String titulo) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: Text(
        titulo,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Color(0xFF0F172A),
        ),
      ),
    );
  }

  Widget _chipFiltro(String texto, bool activo, VoidCallback alTocar) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: alTocar,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: activo ? const Color(0xFF1D4ED8) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF1D4ED8)),
        ),
        child: Text(
          texto,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: activo ? Colors.white : const Color(0xFF1D4ED8),
          ),
        ),
      ),
    );
  }

  Widget _opcionFiltro(
    String titulo,
    String detalle,
    bool valor,
    void Function(bool) alCambiar,
  ) {
    return SwitchListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(
        titulo,
        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        detalle,
        style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
      ),
      value: valor,
      onChanged: alCambiar,
    );
  }

  void _aviso(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(texto), duration: const Duration(seconds: 2)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final conBuscador = widget.state != null;
    return Column(
      children: <Widget>[
        _barraSuperior(),
        _panelRejilla(),
        Expanded(
          child: Row(
            children: <Widget>[
              Expanded(child: _mesa()),
              _paleta(),
            ],
          ),
        ),
        if (conBuscador)
          SafeArea(
            top: false,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: _borde)),
              ),
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: FilledButton.icon(
                      key: const ValueKey('ejecutar-busqueda'),
                      onPressed: _abrirBusqueda,
                      icon: const Icon(Icons.search, size: 18),
                      label: const Text('Buscar con la fórmula'),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Ficha de casilla seleccionada: se arrastra igual que la casilla de la
/// rejilla, para tener a mano el patrón ya dibujado.
class _DialogoTexto extends StatefulWidget {
  const _DialogoTexto({
    required this.titulo,
    required this.etiqueta,
    required this.inicial,
    this.teclado,
    this.campo,
    this.confirmar,
  });

  final String titulo;
  final String etiqueta;
  final String inicial;
  final TextInputType? teclado;
  final ValueKey<String>? campo;
  final ValueKey<String>? confirmar;

  @override
  State<_DialogoTexto> createState() => _DialogoTextoState();
}

class _DialogoTextoState extends State<_DialogoTexto> {
  late final TextEditingController _controlador;

  @override
  void initState() {
    super.initState();
    _controlador = TextEditingController(text: widget.inicial);
  }

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.titulo),
      content: TextField(
        key: widget.campo ?? const ValueKey('parametro-bloque'),
        controller: _controlador,
        autofocus: true,
        keyboardType: widget.teclado,
        decoration: InputDecoration(labelText: widget.etiqueta),
        onSubmitted: (valor) => Navigator.of(context).pop(valor.trim()),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: widget.confirmar,
          onPressed: () => Navigator.of(context).pop(_controlador.text.trim()),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

class _ChipCasillaArrastrable extends StatelessWidget {
  const _ChipCasillaArrastrable({super.key, required this.casilla});

  final String casilla;

  static const Color _azul = Color(0xFF2563EB);

  @override
  Widget build(BuildContext context) {
    final cuerpo = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: _azul.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _azul.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(Icons.grid_view, size: 12, color: _azul),
          const SizedBox(width: 4),
          Text(
            casilla,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1D4ED8),
            ),
          ),
        ],
      ),
    );
    return LongPressDraggable<VtpArrastre>(
      data: VtpArrastreCasilla(casilla),
      feedback: Material(
        type: MaterialType.transparency,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: _azul,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: const Color(0xFF1D4ED8)),
          ),
          child: Text(
            casilla,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
      ),
      child: cuerpo,
    );
  }
}

/// Ficha de variable declarada: se arrastra a cualquier hueco de expresión.
class _ChipVariableArrastrable extends StatelessWidget {
  const _ChipVariableArrastrable({super.key, required this.nombre});

  final String nombre;

  static const Color _cafe = Color(0xFF795548);

  @override
  Widget build(BuildContext context) {
    final cuerpo = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: _cafe.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _cafe.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(Icons.tag, size: 12, color: _cafe),
          const SizedBox(width: 4),
          Text(
            nombre,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Color(0xFF5D4037),
            ),
          ),
        ],
      ),
    );
    return LongPressDraggable<VtpArrastre>(
      data: VtpArrastrePlantilla(
        VtpPlantillaNodo(
          nombre,
          'variables',
          (id) => VtpNodoVariable(id, nombre),
        ),
      ),
      feedback: Material(
        type: MaterialType.transparency,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: _cafe,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: const Color(0xFF5D4037)),
          ),
          child: Text(
            nombre,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
      ),
      child: cuerpo,
    );
  }
}
