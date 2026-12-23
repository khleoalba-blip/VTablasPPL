import 'package:flutter/material.dart';

import '../../logic/vtp_formula_model.dart';
import '../../logic/vtp_language.dart';

/// Categorías de la paleta y colores del lenguaje de bloques.
///
/// La forma es la del editor clásico por bloques (Sketchware): una rejilla de
/// referencia arriba, la mesa de trabajo en el centro y la paleta de categorías
/// al costado derecho. Cada categoría tiene un color propio para que el tipo
/// de bloque se reconozca de lejos, como en los editores por bloques de
/// escritorio.

class VtpCategoriaBloque {
  const VtpCategoriaBloque(this.id, this.nombre, this.color);

  final String id;
  final String nombre;
  final Color color;
}

const List<VtpCategoriaBloque> kCategoriasVtp = <VtpCategoriaBloque>[
  VtpCategoriaBloque('valores', 'Valores', Color(0xFF2FBF71)),
  VtpCategoriaBloque('casillas', 'Casillas', Color(0xFF1E88E5)),
  VtpCategoriaBloque('datos', 'Datos', Color(0xFF00BCD4)),
  VtpCategoriaBloque('operadores', 'Operadores', Color(0xFFFFA000)),
  VtpCategoriaBloque('logica', 'Lógica', Color(0xFF7C4DFF)),
  VtpCategoriaBloque('funciones', 'Funciones', Color(0xFFC2185B)),
  VtpCategoriaBloque('control', 'Control', Color(0xFFEF6C00)),
  VtpCategoriaBloque('declaraciones', 'Declarar', Color(0xFF3F51B5)),
  VtpCategoriaBloque('variables', 'Variables', Color(0xFF795548)),
  VtpCategoriaBloque('acciones', 'Acciones', Color(0xFF00897B)),
];

VtpCategoriaBloque get kCategoriaValores => kCategoriasVtp[0];
VtpCategoriaBloque get kCategoriaCasillas => kCategoriasVtp[1];
VtpCategoriaBloque get kCategoriaDatos => kCategoriasVtp[2];
VtpCategoriaBloque get kCategoriaOperadores => kCategoriasVtp[3];
VtpCategoriaBloque get kCategoriaLogica => kCategoriasVtp[4];
VtpCategoriaBloque get kCategoriaFunciones => kCategoriasVtp[5];
VtpCategoriaBloque get kCategoriaControl => kCategoriasVtp[6];
VtpCategoriaBloque get kCategoriaDeclaraciones => kCategoriasVtp[7];
VtpCategoriaBloque get kCategoriaVariables => kCategoriasVtp[8];
VtpCategoriaBloque get kCategoriaAcciones => kCategoriasVtp[9];

/// Oscurece un color de la paleta para el borde del bloque.
Color vtpOscurecer(Color color, {double factor = 0.68}) {
  final hsv = HSVColor.fromColor(color);
  return hsv.withValue((hsv.value * factor).clamp(0.0, 1.0)).toColor();
}

VtpCategoriaBloque vtpCategoriaDeNodo(VtpNodoFormula nodo) {
  return switch (nodo) {
    VtpNodoNumero() || VtpNodoIndice() => kCategoriaValores,
    VtpNodoReferencia() => kCategoriaCasillas,
    VtpNodoVariable() => kCategoriaVariables,
    VtpNodoCampo() => kCategoriaDatos,
    VtpNodoOperador() => switch (nodo.operador.familia) {
      VtpFamiliaOperador.aritmetica => kCategoriaOperadores,
      VtpFamiliaOperador.comparacion => kCategoriaLogica,
      VtpFamiliaOperador.logica => kCategoriaLogica,
    },
    VtpNodoNegacion() => kCategoriaLogica,
    VtpNodoFuncion() => kCategoriaFunciones,
    VtpNodoSi() || VtpNodoRepetir() => kCategoriaControl,
  };
}

// --- arrastres --------------------------------------------------------------

/// Lo que puede viajar por la mesa de trabajo.
sealed class VtpArrastre {
  const VtpArrastre();
}

/// Una casilla de la rejilla de referencia.
class VtpArrastreCasilla extends VtpArrastre {
  const VtpArrastreCasilla(this.casilla);

  final String casilla;
}

/// Una plantilla de la paleta inferior.
class VtpArrastrePlantilla extends VtpArrastre {
  const VtpArrastrePlantilla(this.plantilla);

  final VtpPlantilla plantilla;
}

/// Un bloque de expresión que ya está en la mesa.
class VtpArrastreNodo extends VtpArrastre {
  const VtpArrastreNodo(this.nodo);

  final VtpNodoFormula nodo;
}

/// Una acción que está en la pila de acciones.
class VtpArrastreAccion extends VtpArrastre {
  const VtpArrastreAccion(this.accion);

  final VtpAccionFormula accion;
}

/// Una declaración que está en la pila de declaraciones.
class VtpArrastreDeclaracion extends VtpArrastre {
  const VtpArrastreDeclaracion(this.declaracion);

  final VtpDeclaracionFormula declaracion;
}

// --- plantillas de la paleta -------------------------------------------------

sealed class VtpPlantilla {
  const VtpPlantilla(this.etiqueta, this.categoriaId);

  final String etiqueta;
  final String categoriaId;
}

class VtpPlantillaNodo extends VtpPlantilla {
  const VtpPlantillaNodo(super.etiqueta, super.categoriaId, this.crear);

  final VtpNodoFormula Function(String id) crear;
}

class VtpPlantillaAccion extends VtpPlantilla {
  const VtpPlantillaAccion(super.etiqueta, super.categoriaId, this.crear);

  final VtpAccionFormula Function(String id) crear;
}

class VtpPlantillaDeclaracion extends VtpPlantilla {
  const VtpPlantillaDeclaracion(super.etiqueta, super.categoriaId, this.crear);

  final VtpDeclaracionFormula Function(String id) crear;
}

VtpNodoFormula _crearNumero(String id) => VtpNodoNumero(id, 1);
VtpNodoFormula _crearIndice(String id) => VtpNodoIndice(id);
VtpNodoFormula _crearFecha(String id) =>
    VtpNodoCampo(id, VtpCampoContexto.fecha);
VtpNodoFormula _crearTurno(String id) =>
    VtpNodoCampo(id, VtpCampoContexto.turno);
VtpNodoFormula _crearPosicion(String id) =>
    VtpNodoCampo(id, VtpCampoContexto.posicion);
VtpNodoFormula _crearNegacion(String id) => VtpNodoNegacion(id, null);
VtpNodoFormula _crearSi(String id) => VtpNodoSi(id);
VtpNodoFormula _crearRepetir(String id) =>
    VtpNodoRepetir(id, veces: 3, cuerpo: null);
VtpAccionFormula _crearMarcar(String id) => VtpAccionMarcarFormula(id, 'A1');
VtpAccionFormula _crearCalcular(String id) =>
    VtpAccionCalcularFormula(id, 'resultado', null);
VtpDeclaracionFormula _crearDefinir(String id) =>
    VtpDeclaracionFormula(id, 'x', null);

/// Nombre de variable siguiente a los que ya existen: x, y, z, w…
///
/// Arrastrar «Definir variable» dos veces debe dejar «definir x» y «definir
/// y» listos para encadenar operaciones (x = …; y = …), sin el choque de
/// «x se declara dos veces» ni renombrar a mano.
String vtpNombreVariableSiguiente(Iterable<String> tomados) {
  const secuencia = <String>['x', 'y', 'z', 'w', 'v', 'u', 't', 's'];
  for (final candidato in secuencia) {
    if (!tomados.contains(candidato)) return candidato;
  }
  return 'variable';
}

VtpNodoFormula Function(String id) _operador(VtpOperador operador) =>
    (String id) => VtpNodoOperador(id, operador: operador);

VtpNodoFormula Function(String id) _funcion(VtpFuncion funcion) =>
    (String id) => VtpNodoFuncion(id, funcion, null);

const List<VtpPlantillaNodo> kPlantillasValores = <VtpPlantillaNodo>[
  VtpPlantillaNodo('Número', 'valores', _crearNumero),
  VtpPlantillaNodo('Índice', 'valores', _crearIndice),
];

const List<VtpPlantillaNodo> kPlantillasDatos = <VtpPlantillaNodo>[
  VtpPlantillaNodo('Fecha', 'datos', _crearFecha),
  VtpPlantillaNodo('Turno', 'datos', _crearTurno),
  VtpPlantillaNodo('Posición', 'datos', _crearPosicion),
];

final List<VtpPlantillaNodo> kPlantillasOperadores = <VtpPlantillaNodo>[
  VtpPlantillaNodo(
    VtpOperador.sumar.simbolo,
    'operadores',
    _operador(VtpOperador.sumar),
  ),
  VtpPlantillaNodo(
    VtpOperador.restar.simbolo,
    'operadores',
    _operador(VtpOperador.restar),
  ),
  VtpPlantillaNodo(
    VtpOperador.multiplicar.simbolo,
    'operadores',
    _operador(VtpOperador.multiplicar),
  ),
  VtpPlantillaNodo(
    VtpOperador.dividir.simbolo,
    'operadores',
    _operador(VtpOperador.dividir),
  ),
  VtpPlantillaNodo(
    VtpOperador.modulo.simbolo,
    'operadores',
    _operador(VtpOperador.modulo),
  ),
];

final List<VtpPlantillaNodo> kPlantillasLogica = <VtpPlantillaNodo>[
  VtpPlantillaNodo(
    VtpOperador.mayor.simbolo,
    'logica',
    _operador(VtpOperador.mayor),
  ),
  VtpPlantillaNodo(
    VtpOperador.menor.simbolo,
    'logica',
    _operador(VtpOperador.menor),
  ),
  VtpPlantillaNodo(
    VtpOperador.mayorIgual.simbolo,
    'logica',
    _operador(VtpOperador.mayorIgual),
  ),
  VtpPlantillaNodo(
    VtpOperador.menorIgual.simbolo,
    'logica',
    _operador(VtpOperador.menorIgual),
  ),
  VtpPlantillaNodo(
    VtpOperador.igual.simbolo,
    'logica',
    _operador(VtpOperador.igual),
  ),
  VtpPlantillaNodo(
    VtpOperador.distinto.simbolo,
    'logica',
    _operador(VtpOperador.distinto),
  ),
  VtpPlantillaNodo(VtpOperador.y.simbolo, 'logica', _operador(VtpOperador.y)),
  VtpPlantillaNodo(VtpOperador.o.simbolo, 'logica', _operador(VtpOperador.o)),
  const VtpPlantillaNodo('no', 'logica', _crearNegacion),
];

final List<VtpPlantillaNodo> kPlantillasFunciones = <VtpPlantillaNodo>[
  for (final funcion in VtpFuncion.values)
    VtpPlantillaNodo(funcion.etiqueta, 'funciones', _funcion(funcion)),
];

const List<VtpPlantillaNodo> kPlantillasControl = <VtpPlantillaNodo>[
  VtpPlantillaNodo('Si', 'control', _crearSi),
  VtpPlantillaNodo('Repetir', 'control', _crearRepetir),
];

const List<VtpPlantillaAccion> kPlantillasAcciones = <VtpPlantillaAccion>[
  VtpPlantillaAccion('Marcar casilla', 'acciones', _crearMarcar),
  VtpPlantillaAccion('Calcular valor', 'acciones', _crearCalcular),
];

const List<VtpPlantillaDeclaracion> kPlantillasDeclaraciones =
    <VtpPlantillaDeclaracion>[
      VtpPlantillaDeclaracion('Definir variable', 'declaraciones', _crearDefinir),
    ];

/// Plantillas de una categoría de la paleta.
List<VtpPlantilla> vtpPlantillasDe(String categoriaId) {
  return switch (categoriaId) {
    'valores' => kPlantillasValores,
    'datos' => kPlantillasDatos,
    'operadores' => kPlantillasOperadores,
    'logica' => kPlantillasLogica,
    'funciones' => kPlantillasFunciones,
    'control' => kPlantillasControl,
    'declaraciones' => kPlantillasDeclaraciones,
    'acciones' => kPlantillasAcciones,
    _ => const <VtpPlantilla>[],
  };
}

/// Todas las plantillas de expresiones, para la hoja de creación rápida.
List<VtpPlantillaNodo> get kPlantillasNodoTodas => <VtpPlantillaNodo>[
  ...kPlantillasValores,
  ...kPlantillasDatos,
  ...kPlantillasOperadores,
  ...kPlantillasLogica,
  ...kPlantillasFunciones,
  ...kPlantillasControl,
];

// --- puente de edición ------------------------------------------------------

/// Callbacks que conectan los bloques con el estado de la página.
///
/// Los métodos reciben el hueco afectado como `ocupante` + `escribir`, así
/// el widget no necesita conocer la posición del hueco dentro del árbol.
class VtpAccionesEditor {
  const VtpAccionesEditor({
    this.alPulsarBloque,
    this.alSoltarEnEnchufe,
    this.alPulsarEnchufeVacio,
  });

  /// Tocar un bloque para editar su parámetro.
  final void Function(VtpNodoFormula nodo)? alPulsarBloque;

  /// Soltar un arrastre sobre un enchufe ocupado o vacío.
  final void Function(
    VtpArrastre datos,
    VtpNodoFormula? ocupante,
    void Function(VtpNodoFormula?) escribir,
  )?
  alSoltarEnEnchufe;

  /// Tocar un enchufe vacío para crear un bloque con la hoja rápida.
  final void Function(
    VtpNodoFormula? ocupante,
    void Function(VtpNodoFormula?) escribir,
  )?
  alPulsarEnchufeVacio;

  static const VtpAccionesEditor vacia = VtpAccionesEditor();
}

// --- enchufe (hueco) --------------------------------------------------------

/// Enchufe: el hueco de una expresión. Acepta arrastres de casillas,
/// plantillas y bloques; si está vacío también responde al toque.
class EnchufeVtp extends StatelessWidget {
  const EnchufeVtp({
    super.key,
    required this.contenido,
    required this.escribir,
    required this.editor,
    this.pista = 'valor',
    this.estatico = false,
    this.amplio = false,
  });

  final VtpNodoFormula? contenido;
  final void Function(VtpNodoFormula?) escribir;
  final VtpAccionesEditor editor;
  final String pista;

  /// En modo estático (paleta) el enchufe solo se dibuja.
  final bool estatico;

  /// El enchufe grande del filtro: más alto y con texto de guía.
  final bool amplio;

  static bool acepta(VtpArrastre datos) {
    if (datos is VtpArrastreNodo) return true;
    if (datos is VtpArrastreCasilla) return true;
    return datos is VtpArrastrePlantilla && datos.plantilla is VtpPlantillaNodo;
  }

  static bool aceptaNullable(VtpArrastre? datos) =>
      datos != null && acepta(datos);

  @override
  Widget build(BuildContext context) {
    final cuerpo = _cuerpo(false);
    if (estatico) return cuerpo;
    return DragTarget<VtpArrastre>(
      onWillAcceptWithDetails: (detalles) => acepta(detalles.data),
      onAcceptWithDetails: (detalles) =>
          editor.alSoltarEnEnchufe?.call(detalles.data, contenido, escribir),
      builder: (context, candidatos, _) =>
          _cuerpo(candidatos.any(aceptaNullable)),
    );
  }

  Widget _cuerpo(bool resaltado) {
    final contenido = this.contenido;
    if (contenido != null) {
      return BloqueExpr(nodo: contenido, editor: editor, estatico: estatico);
    }
    return GestureDetector(
      onTap: estatico || editor.alPulsarEnchufeVacio == null
          ? null
          : () => editor.alPulsarEnchufeVacio?.call(contenido, escribir),
      child: HuecoEnchufe(pista: pista, resaltado: resaltado, amplio: amplio),
    );
  }}

/// El hueco vacío dibujado con borde punteado.
class HuecoEnchufe extends StatelessWidget {
  const HuecoEnchufe({
    super.key,
    required this.pista,
    required this.resaltado,
    this.amplio = false,
  });

  final String pista;
  final bool resaltado;
  final bool amplio;

  static const Color _gris = Color(0xFF94A3B8);
  static const Color _azul = Color(0xFF2563EB);

  @override
  Widget build(BuildContext context) {
    final color = resaltado ? _azul : _gris;
    if (amplio) {
      // El enchufe grande del filtro solo mantiene su tamaño de bienvenida
      // cuando está vacío: es el primer hueco con el que se topa quien abre
      // el editor. Al recibir un bloque se compacta igual que los demás.
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: resaltado ? const Color(0x142563EB) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
        ),
        child: CustomPaint(
          foregroundPainter: PintorBordePunteado(
            color: color,
            radio: 12,
            grosor: 1.3,
          ),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  pista,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: color.withValues(alpha: 0.95),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Arrastra bloques de la paleta o casillas de la rejilla,\n'
                  'o toca para elegir un bloque',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    color: color.withValues(alpha: 0.75),
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Container(
      height: 26,
      constraints: const BoxConstraints(minWidth: 40),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: resaltado ? const Color(0x142563EB) : Colors.white,
        borderRadius: BorderRadius.circular(13),
      ),
      child: CustomPaint(
        foregroundPainter: PintorBordePunteado(
          color: color,
          radio: 13,
          grosor: 1.3,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
          child: Text(
            pista,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: color.withValues(alpha: 0.9),
            ),
          ),
        ),
      ),
    );
  }
}

/// Borde punteado para el hueco vacío.
class PintorBordePunteado extends CustomPainter {
  PintorBordePunteado({
    required this.color,
    required this.radio,
    this.grosor = 1.2,
    this.segmento = 3.5,
    this.espacio = 3.5,
  });

  final Color color;
  final double radio;
  final double grosor;
  final double segmento;
  final double espacio;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radio)));
    final pintura = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = grosor;
    for (final metrica in path.computeMetrics()) {
      var distancia = 0.0;
      while (distancia < metrica.length) {
        final avance = distancia + segmento;
        final extraido = metrica.extractPath(distancia, avance);
        canvas.drawPath(extraido, pintura);
        distancia = avance + espacio;
      }
    }
  }

  @override
  bool shouldRepaint(PintorBordePunteado anterior) =>
      anterior.color != color || anterior.radio != radio;
}

// --- bloques de expresión ---------------------------------------------------

/// Un bloque de expresión dibujado según su categoría.
class BloqueExpr extends StatelessWidget {
  const BloqueExpr({
    super.key,
    required this.nodo,
    required this.editor,
    this.estatico = false,
  });

  final VtpNodoFormula nodo;
  final VtpAccionesEditor editor;
  final bool estatico;

  @override
  Widget build(BuildContext context) {
    final bloque = nodo;
    final cuerpo = switch (bloque) {
      VtpNodoNumero() => _pildora([
        GestureDetector(
          onTap: estatico ? null : () => editor.alPulsarBloque?.call(nodo),
          child: _texto(bloque.valor.toString()),
        ),
      ]),
      VtpNodoReferencia() => _pildora([
        GestureDetector(
          onTap: estatico ? null : () => editor.alPulsarBloque?.call(nodo),
          child: _texto(bloque.referencia),
        ),
      ]),
      VtpNodoVariable() => _pildora([
        GestureDetector(
          onTap: estatico ? null : () => editor.alPulsarBloque?.call(nodo),
          child: _texto(bloque.nombre),
        ),
      ]),
      VtpNodoCampo() => _pildora([
        GestureDetector(
          onTap: estatico ? null : () => editor.alPulsarBloque?.call(nodo),
          child: _texto(bloque.campo.etiqueta),
        ),
      ]),
      VtpNodoIndice() => _pildora([_texto('índice')]),
      VtpNodoOperador() => _pildora([
        _enchufe(bloque.izquierda, (nuevo) => bloque.izquierda = nuevo),
        GestureDetector(
          onTap: estatico ? null : () => editor.alPulsarBloque?.call(nodo),
          child: _texto(bloque.operador.simbolo, tamano: 13),
        ),
        _enchufe(bloque.derecha, (nuevo) => bloque.derecha = nuevo),
      ]),
      VtpNodoNegacion() => _pildora([
        _texto('no'),
        _enchufe(bloque.expresion, (nuevo) => bloque.expresion = nuevo),
      ]),
      VtpNodoFuncion() => _pildora([
        GestureDetector(
          onTap: estatico ? null : () => editor.alPulsarBloque?.call(nodo),
          child: _texto(bloque.funcion.etiqueta),
        ),
        _texto('('),
        _enchufe(
          bloque.argumento,
          (nuevo) => bloque.argumento = nuevo,
          pista: 'valor',
        ),
        _texto(')'),
      ]),
      VtpNodoSi() => _bloqueSi(bloque),
      VtpNodoRepetir() => _bloqueRepetir(bloque),
    };

    if (estatico) return cuerpo;
    return LongPressDraggable<VtpArrastre>(
      data: VtpArrastreNodo(nodo),
      feedback: Material(
        type: MaterialType.transparency,
        child: MediaQuery.withNoTextScaling(child: cuerpo),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: cuerpo),
      child: cuerpo,
    );
  }

  EnchufeVtp _enchufe(
    VtpNodoFormula? contenido,
    void Function(VtpNodoFormula?) escribir, {
    String pista = 'valor',
  }) {
    return EnchufeVtp(
      contenido: contenido,
      escribir: escribir,
      editor: editor,
      pista: pista,
      estatico: estatico,
    );
  }

  Widget _texto(String texto, {double tamano = 11.5}) => Text(
    texto,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      fontSize: tamano,
      fontWeight: FontWeight.w700,
      color: Colors.white,
      height: 1.1,
    ),
  );

  Widget _pildora(List<Widget> contenido, {Color? color}) {
    final categoria = color == null ? vtpCategoriaDeNodo(nodo) : null;
    final relleno = color ?? categoria!.color;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: relleno,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: vtpOscurecer(relleno)),
      ),
      child: Wrap(
        spacing: 5,
        runSpacing: 3,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: contenido,
      ),
    );
  }

  Widget _bloqueSi(VtpNodoSi nodo) {
    final color = kCategoriaControl.color;
    return _contenedorC(
      color: color,
      cabecera: <Widget>[
        _texto('si'),
        _enchufe(
          nodo.condicion,
          (nuevo) => nodo.condicion = nuevo,
          pista: 'condición',
        ),
      ],
      filas: <Widget>[
        _filaInterna(
          'entonces',
          _enchufe(
            nodo.entonces,
            (nuevo) => nodo.entonces = nuevo,
            pista: 'valor',
          ),
        ),
        _filaInterna(
          'si no',
          _enchufe(nodo.siNo, (nuevo) => nodo.siNo = nuevo, pista: 'valor'),
        ),
      ],
    );
  }

  Widget _bloqueRepetir(VtpNodoRepetir nodo) {
    final color = kCategoriaControl.color;
    return _contenedorC(
      color: color,
      cabecera: <Widget>[
        _texto('repetir'),
        GestureDetector(
          onTap: estatico ? null : () => editor.alPulsarBloque?.call(nodo),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: vtpOscurecer(color)),
            ),
            child: Text(
              '${nodo.veces} veces',
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
          ),
        ),
      ],
      filas: <Widget>[
        _filaInterna(
          'cuerpo',
          _enchufe(
            nodo.cuerpo,
            (nuevo) => nodo.cuerpo = nuevo,
            pista: 'expresión',
          ),
        ),
      ],
    );
  }

  /// Bloque en forma de C: cabecera, área interna con lomo y pie.
  Widget _contenedorC({
    required Color color,
    required List<Widget> cabecera,
    required List<Widget> filas,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: vtpOscurecer(color)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(9, 6, 9, 4),
            child: Wrap(
              spacing: 5,
              runSpacing: 3,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: cabecera,
            ),
          ),
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(6, 0, 6, 0),
            padding: const EdgeInsets.fromLTRB(9, 5, 9, 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.93),
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(4),
                right: Radius.circular(7),
              ),
              border: Border(
                left: BorderSide(color: vtpOscurecer(color), width: 5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: filas,
            ),
          ),
          const SizedBox(height: 7),
        ],
      ),
    );
  }

  Widget _filaInterna(String etiqueta, Widget enchufe) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Wrap(
        spacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Text(
            etiqueta,
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w600,
              color: Color(0xFF64748B),
              height: 1.1,
            ),
          ),
          enchufe,
        ],
      ),
    );
  }
}

// --- bloques de acción -------------------------------------------------------

/// Bloque apilable de la pila de acciones, con muesca y saliente.
class BloqueAccionEditor extends StatelessWidget {
  const BloqueAccionEditor({
    super.key,
    required this.accion,
    required this.editor,
    required this.alPulsar,
    this.estatico = false,
  });

  final VtpAccionFormula accion;
  final VtpAccionesEditor editor;
  final VoidCallback alPulsar;
  final bool estatico;

  @override
  Widget build(BuildContext context) {
    final color = kCategoriaAcciones.color;
    final bloque = accion;
    final Widget cuerpo;
    switch (bloque) {
      case VtpAccionMarcarFormula():
        cuerpo = _apilable(color, <Widget>[
          _texto('marcar'),
          _chipCasilla(
            bloque.referencia,
            alCambiar: (casilla) {
              bloque.referencia = casilla;
            },
          ),
        ]);
      case VtpAccionCalcularFormula():
        cuerpo = _apilable(color, <Widget>[
          _texto('calcular'),
          GestureDetector(
            onTap: estatico ? null : alPulsar,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: vtpOscurecer(color)),
              ),
              child: Text(
                bloque.clave.isEmpty ? 'clave' : bloque.clave,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
          ),
          _texto('='),
          EnchufeVtp(
            contenido: bloque.expresion,
            escribir: (nuevo) => bloque.expresion = nuevo,
            editor: editor,
            pista: 'expresión',
            estatico: estatico,
          ),
        ]);
    }
    if (estatico) return cuerpo;
    return LongPressDraggable<VtpArrastre>(
      data: VtpArrastreAccion(accion),
      feedback: Material(
        type: MaterialType.transparency,
        child: MediaQuery.withNoTextScaling(child: cuerpo),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: cuerpo),
      child: cuerpo,
    );
  }

  Widget _texto(String texto) => Text(
    texto,
    style: const TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.w700,
      color: Colors.white,
      height: 1.1,
    ),
  );

  Widget _apilable(Color color, List<Widget> contenido) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
      decoration: ShapeDecoration(
        color: color,
        shape: FormaBloqueApilable(
          side: BorderSide(color: vtpOscurecer(color)),
        ),
      ),
      child: Wrap(
        spacing: 6,
        runSpacing: 3,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: contenido,
      ),
    );
  }

  /// Ficha de casilla de Marcar: acepta arrastres y abre el menú de dígitos.
  Widget _chipCasilla(
    String referencia, {
    required void Function(String) alCambiar,
  }) {
    return DragTarget<VtpArrastre>(
      onWillAcceptWithDetails: (detalles) =>
          detalles.data is VtpArrastreCasilla,
      onAcceptWithDetails: (detalles) {
        final datos = detalles.data;
        if (datos is VtpArrastreCasilla) alCambiar(datos.casilla);
      },
      builder: (context, candidatos, _) {
        final resaltado = candidatos.isNotEmpty;
        return GestureDetector(
          onTap: estatico ? null : alPulsar,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: resaltado
                  ? const Color(0xFFDBEAFE)
                  : Colors.white.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: resaltado
                    ? const Color(0xFF2563EB)
                    : vtpOscurecer(kCategoriaAcciones.color),
              ),
            ),
            child: Text(
              referencia,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Bloque de declaración: define una variable que las condiciones pueden
/// leer. Se apila igual que las acciones, con muesca y saliente.
class BloqueDeclaracionEditor extends StatelessWidget {
  const BloqueDeclaracionEditor({
    super.key,
    required this.declaracion,
    required this.editor,
    required this.alPulsar,
    this.estatico = false,
  });

  final VtpDeclaracionFormula declaracion;
  final VtpAccionesEditor editor;
  final VoidCallback alPulsar;
  final bool estatico;

  @override
  Widget build(BuildContext context) {
    final color = kCategoriaDeclaraciones.color;
    final cuerpo = _apilable(color, <Widget>[
      _texto('definir'),
      GestureDetector(
        onTap: estatico ? null : alPulsar,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: vtpOscurecer(color)),
          ),
          child: Text(
            declaracion.nombre.isEmpty ? 'nombre' : declaracion.nombre,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
        ),
      ),
      _texto('='),
      EnchufeVtp(
        contenido: declaracion.expresion,
        escribir: (nuevo) => declaracion.expresion = nuevo,
        editor: editor,
        pista: 'expresión',
        estatico: estatico,
      ),
    ]);
    if (estatico) return cuerpo;
    return LongPressDraggable<VtpArrastre>(
      data: VtpArrastreDeclaracion(declaracion),
      feedback: Material(
        type: MaterialType.transparency,
        child: MediaQuery.withNoTextScaling(child: cuerpo),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: cuerpo),
      child: cuerpo,
    );
  }

  Widget _texto(String texto) => Text(
        texto,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          height: 1.1,
        ),
      );

  Widget _apilable(Color color, List<Widget> contenido) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
      decoration: ShapeDecoration(
        color: color,
        shape: FormaBloqueApilable(
          side: BorderSide(color: vtpOscurecer(color)),
        ),
      ),
      child: Wrap(
        spacing: 6,
        runSpacing: 3,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: contenido,
      ),
    );
  }
}

/// Forma de bloque apilable: rectángulo redondeado con muesca arriba y
/// saliente abajo, como las piezas de un rompecabezas.
class FormaBloqueApilable extends ShapeBorder {
  const FormaBloqueApilable({
    this.esquina = 8,
    this.muesca = 4,
    this.saliente = 4,
    this.centro = 20,
    this.side = const BorderSide(color: Color(0xFF00695C)),
  });

  final double esquina;
  final double muesca;
  final double saliente;
  final double centro;
  final BorderSide side;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _construir(rect, conSaliente: false);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _construir(rect, conSaliente: true);

  Path _construir(Rect rect, {required bool conSaliente}) {
    final w = rect.width;
    final h = rect.height;
    final r = esquina;
    final path = Path();

    // Lado izquierdo hasta la esquina superior.
    path.moveTo(r, 0);

    // Muesca superior (semicírculo hacia dentro).
    if (muesca > 0) {
      path.lineTo(centro - muesca, 0);
      path.arcToPoint(
        Offset(centro, muesca),
        radius: Radius.circular(muesca),
        clockwise: false,
      );
      path.arcToPoint(
        Offset(centro + muesca, 0),
        radius: Radius.circular(muesca),
        clockwise: false,
      );
    }
    path.lineTo(w - r, 0);
    path.arcToPoint(Offset(w, r), radius: Radius.circular(r));

    // Lado derecho y esquina inferior derecha.
    path.lineTo(w, h - r);
    path.arcToPoint(Offset(w - r, h), radius: Radius.circular(r));

    // Borde inferior con saliente (semicírculo hacia fuera).
    if (conSaliente && saliente > 0) {
      path.lineTo(centro + saliente, h);
      path.arcToPoint(
        Offset(centro, h + saliente),
        radius: Radius.circular(saliente),
      );
      path.arcToPoint(
        Offset(centro - saliente, h),
        radius: Radius.circular(saliente),
      );
    }
    path.lineTo(r, h);
    path.arcToPoint(Offset(0, h - r), radius: Radius.circular(r));

    // Esquina superior izquierda y cierre.
    path.lineTo(0, r);
    path.arcToPoint(Offset(r, 0), radius: Radius.circular(r));
    path.close();
    // El rect puede venir desplazado del origen: la forma lo acompaña.
    return path.shift(rect.topLeft);
  }

  @override
  ShapeBorder scale(double t) => FormaBloqueApilable(
    esquina: esquina * t,
    muesca: muesca * t,
    saliente: saliente * t,
    side: side.scale(t),
  );

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    final path = getOuterPath(rect);
    final pintura = Paint()
      ..color = side.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = side.width;
    canvas.drawPath(path, pintura);
  }

  @override
  bool operator ==(Object other) {
    return other is FormaBloqueApilable &&
        other.esquina == esquina &&
        other.muesca == muesca &&
        other.saliente == saliente &&
        other.centro == centro &&
        other.side == side;
  }

  @override
  int get hashCode => Object.hash(esquina, muesca, saliente, centro, side);
}

// --- rejilla -----------------------------------------------------------------

/// Casilla de la rejilla de referencia: se toca para elegirla y se arrastra
/// para llevarla a la mesa como bloque.
class CasillaRejilla extends StatelessWidget {
  const CasillaRejilla({
    super.key,
    required this.casilla,
    required this.seleccionada,
    required this.alPulsar,
  });

  final String casilla;
  final bool seleccionada;
  final VoidCallback alPulsar;

  static const Color _azul = Color(0xFF2563EB);

  @override
  Widget build(BuildContext context) {
    final cuerpo = InkWell(
      key: ValueKey('celda-$casilla'),
      borderRadius: BorderRadius.circular(7),
      onTap: alPulsar,
      child: Container(
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: seleccionada ? _azul : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(
            color: seleccionada
                ? const Color(0xFF1D4ED8)
                : const Color(0xFFE2E8F0),
            width: seleccionada ? 1.4 : 1,
          ),
        ),
        child: Text(
          seleccionada ? casilla : '·',
          maxLines: 1,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: seleccionada ? FontWeight.w800 : FontWeight.w500,
            color: seleccionada ? Colors.white : const Color(0xFF94A3B8),
          ),
        ),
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
      childWhenDragging: Opacity(opacity: 0.35, child: cuerpo),
      child: cuerpo,
    );
  }
}

// --- papelera ----------------------------------------------------------------

/// Papelera: arrastrar aquí un bloque o una acción lo elimina.
class PapeleraBloques extends StatelessWidget {
  const PapeleraBloques({super.key, required this.alEliminar});

  final void Function(VtpArrastre datos) alEliminar;

  @override
  Widget build(BuildContext context) {
    return DragTarget<VtpArrastre>(
      onWillAcceptWithDetails: (detalles) =>
          detalles.data is VtpArrastreNodo ||
          detalles.data is VtpArrastreAccion ||
          detalles.data is VtpArrastreDeclaracion,
      onAcceptWithDetails: (detalles) => alEliminar(detalles.data),
      builder: (context, candidatos, _) {
        final activa = candidatos.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: activa ? const Color(0xFFFEF2F2) : const Color(0xFFF1F5F9),
            shape: BoxShape.circle,
            border: Border.all(
              color: activa ? const Color(0xFFDC2626) : const Color(0xFFCBD5E1),
              width: activa ? 1.5 : 1,
            ),
          ),
          child: Icon(
            Icons.delete_outline,
            size: 20,
            color: activa ? const Color(0xFFDC2626) : const Color(0xFF64748B),
          ),
        );
      },
    );
  }
}

/// Fondo de puntos de la mesa de trabajo.
class PintorPuntosFondo extends CustomPainter {
  const PintorPuntosFondo({
    this.color = const Color(0xFFCBD5E1),
    this.paso = 18,
  });

  final Color color;
  final double paso;

  @override
  void paint(Canvas canvas, Size size) {
    final pintura = Paint()..color = color;
    for (var x = 0.0; x < size.width; x += paso) {
      for (var y = 0.0; y < size.height; y += paso) {
        canvas.drawCircle(Offset(x, y), 1.1, pintura);
      }
    }
  }

  @override
  bool shouldRepaint(PintorPuntosFondo anterior) =>
      anterior.color != color || anterior.paso != paso;
}
