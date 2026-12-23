import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../logic/color_engine.dart';
import '../logic/patron_tabla.dart';
import '../logic/vtp_formula_search.dart';
import '../logic/vtp_language.dart';
import '../models/sorteo.dart';

const Color _acento = Color(0xFF0E63C4);
const Color _tinta = Color(0xFF0F172A);
const Color _gris = Color(0xFF64748B);
const Color _borde = Color(0xFFE2E8F0);
const Color _verde = Color(0xFF15803D);
const Color _ambar = Color(0xFFB45309);
const Color _ambarClaro = Color(0xFFFFF7E6);

/// Ventana de resultados del buscador de fórmulas, montada como la ventana
/// de patrones resultantes: arriba el dibujo con sus valores reales, el
/// conteo de apariciones y las tarjetas de marcas y cálculos; debajo, de la
/// más nueva a la más vieja, una tarjeta por **coincidencia** —solo las
/// apariciones que la fórmula aceptó— con la rejilla que miró (las casillas
/// usadas con su color, las marcas en ámbar), como hace la ventana de
/// patrones con las coincidencias halladas.
class FormulaResultadosPage extends StatelessWidget {
  const FormulaResultadosPage({
    super.key,
    required this.busqueda,
    required this.nombre,
    required this.filtros,
    required this.resumen,
    this.resumenDeclaraciones = '',
    this.patronDibujo = const <String>[],
    this.filasDibujo = 2,
    this.indices = const <String, Map<int, Map<String, String>>>{},
    this.referencia,
    this.colorDe,
  });

  final BusquedaFormula busqueda;
  final String nombre;
  final FiltrosFormula filtros;

  /// La condición en texto legible: `(C1 + C3) = C5`.
  final String resumen;

  /// Las declaraciones en texto: `x = A1 + C1`.
  final String resumenDeclaraciones;

  /// Casillas usadas por la fórmula, en orden: la primera es el ancla.
  final List<String> patronDibujo;

  /// Filas de la rejilla del laboratorio, para dibujar el patrón arriba.
  final int filasDibujo;

  final Map<String, Map<int, Map<String, String>>> indices;

  /// Sorteo activo de la tabla: ancla del dibujo de la cabecera.
  final Sorteo? referencia;

  final Color? Function(String fijo)? colorDe;

  /// Solo las coincidencias: apariciones que la fórmula aceptó, de la más
  /// nueva a la más vieja. Las rechazadas y las de error quedan en el conteo
  /// de la cabecera, no en la lista, como en la ventana de patrones.
  List<AparicionFormula> get coincidencias => busqueda.apariciones
      .where((a) => a.aceptada)
      .toList(growable: false);

  @override
  Widget build(BuildContext context) {
    final coincidencias = this.coincidencias;
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text('Fórmula: $nombre'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: _tinta,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        children: <Widget>[
          _cabecera(context),
          const SizedBox(height: 12),
          if (_hayConteos()) ...<Widget>[
            _tarjetaConteos(),
            const SizedBox(height: 12),
          ],
          if (coincidencias.isEmpty)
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
                  '${coincidencias.length} coincidencias',
                  style: const TextStyle(fontSize: 11, color: _gris),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final aparicion in coincidencias) ...<Widget>[
              _tarjetaAparicion(aparicion),
              const SizedBox(height: 10),
            ],
            if (coincidencias.length >= 500)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  'Se muestran las 500 coincidencias más recientes.',
                  style: TextStyle(fontSize: 10.5, color: _gris),
                ),
              ),
          ],
        ],
      ),
    );
  }

  // --- cabecera ------------------------------------------------------------

  Widget _cabecera(BuildContext context) {
    final coincidencias = this.coincidencias;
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
              const Icon(Icons.functions, size: 15, color: _acento),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Resultado de la búsqueda',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _tinta,
                  ),
                ),
              ),
              if (patronDibujo.isNotEmpty)
                _pastilla('${patronDibujo.length} casillas'),
              const SizedBox(width: 6),
              if (referencia != null)
                _pastilla(nombreEstado(referencia!.state)),
            ],
          ),
          const SizedBox(height: 10),
          if (patronDibujo.isNotEmpty) ...<Widget>[
            _rejillaDibujo(),
            const SizedBox(height: 10),
          ],
          if (resumenDeclaraciones.isNotEmpty) ...<Widget>[
            Text(
              'Declaraciones: $resumenDeclaraciones',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: _ambar,
              ),
            ),
            const SizedBox(height: 4),
          ],
          Text(
            'Condición: ${resumen.isEmpty ? 'sin condiciones' : resumen}',
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: _tinta,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            filtros.resumen,
            style: const TextStyle(
              fontSize: 10.5,
              height: 1.35,
              color: _gris,
            ),
          ),
          if (filtros.activo) ...<Widget>[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[for (final etiqueta in filtros.etiquetas) _pastilla(etiqueta)],
            ),
          ],
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                '${coincidencias.length}',
                style: const TextStyle(
                  fontSize: 26,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  color: _verde,
                ),
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: 2),
                  child: Text(
                    'coincidencias halladas',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: _tinta),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'en ${busqueda.serie} sorteos',
                style: const TextStyle(fontSize: 11, color: _gris),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${busqueda.rechazadas} rechazadas y ${busqueda.errores} con error, '
            'no se muestran: solo se listan las coincidencias.',
            style: const TextStyle(fontSize: 11, color: _gris),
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
                Icon(Icons.info_outline, size: 13, color: _ambar),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Que la fórmula se cumpla es un hecho histórico: no cambia '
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
              'Ningún sorteo cumple la fórmula con estos criterios.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: _tinta),
            ),
            SizedBox(height: 4),
            Text(
              'Probá aflojar los filtros o revisar la condición.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: _gris),
            ),
          ],
        ),
      );

  // --- dibujo de la cabecera ------------------------------------------------

  /// El dibujo del laboratorio con los fijos de hoy: el ancla del dibujo cae
  /// sobre el sorteo activo de la tabla, como cuando se busca.
  Widget _rejillaDibujo() {
    // El dibujo de la cabecera es la rejilla de referencia del laboratorio:
    // el patrón pintado, sin fijos, como el «Patrón dibujado» de la ventana
    // de patrones. Solo los turnos que el dibujo usa: una casilla en Día
    // no arrastra la banda de Tarde.
    final turnosLoteria = referencia == null
        ? const <String>['M']
        : kTurnosPorState[referencia!.state] ?? const <String>['M'];
    final usados = <String>{
      for (final casilla in patronDibujo)
        turnosLoteria[(int.parse(casilla.substring(1)) - 1) % turnosLoteria.length],
    }.toList()
      ..sort((a, b) => turnosLoteria.indexOf(a)
          .compareTo(turnosLoteria.indexOf(b)));
    final turnos = usados.isEmpty ? turnosLoteria.take(1).toList() : usados;
    final desplazes = <int>[
      for (final turno in turnos) turnosLoteria.indexOf(turno),
    ];
    final filas = filasDibujo < 1 ? 1 : filasDibujo;
    // Semanas del dibujo contando las filas de la lotería completa: la
    // rejilla de referencia muestra las semanas que abarca el dibujo.
    final semanas = (filas + turnosLoteria.length - 1) ~/ turnosLoteria.length;

    return _RejillaSemanas(
      turnos: turnos,
      desplazes: desplazes,
      filasPorSemana: turnosLoteria.length,
      filas: semanas < 1 ? 1 : semanas,
      domingoInicial: _domingoDelDibujo(turnosLoteria),
      celdasPatron: patronDibujo.toSet(),
      celdaAncla: patronDibujo.isEmpty ? null : patronDibujo.first,
      valores: const <String, String>{},
      colorDe: null,
      soloDibujo: true,
    );
  }

  /// Domingo de la primera semana del dibujo: el ancla cae sobre el sorteo
  /// activo y las demás semanas se cuentan desde ahí.
  DateTime? _domingoDelDibujo(List<String> turnos) {
    final ancla = referencia?.fecha;
    if (ancla == null || patronDibujo.isEmpty) return null;
    final filaAncla = int.parse(patronDibujo.first.substring(1));
    final bloqueAncla = (filaAncla - 1) ~/ turnos.length;
    final domingoAncla = DateTime(
      ancla.year,
      ancla.month,
      ancla.day - ancla.weekday % 7,
    );
    return DateTime(
      domingoAncla.year,
      domingoAncla.month,
      domingoAncla.day - bloqueAncla * 7,
    );
  }

  // --- marcas y cálculos ------------------------------------------------------

  bool _hayConteos() {
    for (final aparicion in coincidencias) {
      if (aparicion.resultado.marcas.isNotEmpty ||
          aparicion.resultado.calculos.isNotEmpty) {
        return true;
      }
    }
    return false;
  }

  Widget _tarjetaConteos() {
    final coincidencias = this.coincidencias;

    // Qué marcas y cálculos dejó la fórmula (los mismos en cada aparición).
    final referenciasMarca = <String>{};
    final clavesCalculo = <String>{};
    for (final aparicion in coincidencias) {
      for (final marca in aparicion.resultado.marcas) {
        referenciasMarca.add(marca.referencia);
      }
      for (final calculo in aparicion.resultado.calculos) {
        clavesCalculo.add(calculo.clave);
      }
    }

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
                  'Marcas y cálculos',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: _tinta,
                  ),
                ),
              ),
              _pastilla('${coincidencias.length} coincidencias'),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            'Lo que salió en las casillas marcadas y los valores que '
            'calculó la fórmula en las coincidencias, de más a '
            'menos repetido.',
            style: const TextStyle(fontSize: 10, height: 1.35, color: _gris),
          ),
          for (final referencia in referenciasMarca) ...<Widget>[
            const SizedBox(height: 8),
            _subtituloConteo('Marcar $referencia'),
            ..._filasConteo(
              coincidencias.map((a) {
                final marca = a.resultado.marcas
                    .where((m) => m.referencia == referencia)
                    .firstOrNull;
                return marca == null ? '' : _textoValor(marca.valor);
              }),
            ),
          ],
          for (final clave in clavesCalculo) ...<Widget>[
            const SizedBox(height: 8),
            _subtituloConteo('Calcular $clave'),
            ..._filasConteo(
              coincidencias.map((a) {
                final calculo = a.resultado.calculos
                    .where((c) => c.clave == clave)
                    .firstOrNull;
                return calculo == null ? '' : _textoValor(calculo.valor);
              }),
            ),
          ],
        ],
      ),
    );
  }

  Widget _subtituloConteo(String titulo) => Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: Text(
          titulo,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: _tinta,
          ),
        ),
      );

  List<Widget> _filasConteo(Iterable<String> valores) {
    final conteos = _conteo(valores.toList(growable: false));
    if (conteos.isEmpty) return const <Widget>[];
    return <Widget>[
      for (var i = 0; i < conteos.length && i < 10; i++)
        _filaConteo(conteos[i], destacado: i == 0),
    ];
  }

  /// Un valor contado como los objetivos del buscador de patrones.
  List<ConteoPatron> _conteo(List<String> valores) {
    if (valores.isEmpty) return const <ConteoPatron>[];
    final conteo = <String, int>{};
    for (final valor in valores) {
      conteo[valor] = (conteo[valor] ?? 0) + 1;
    }
    return <ConteoPatron>[
      for (final entrada in conteo.entries)
        ConteoPatron(fijo: entrada.key, veces: entrada.value, total: valores.length),
    ]..sort((a, b) {
        if (a.vacio != b.vacio) return a.vacio ? 1 : -1;
        final porVeces = b.veces.compareTo(a.veces);
        return porVeces != 0 ? porVeces : a.fijo.compareTo(b.fijo);
      });
  }

  /// Una fila de conteo: el valor, la barra y el porcentaje.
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
                fontSize: conteo.etiqueta.length > 3 ? 9 : 11,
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

  // --- una coincidencia -------------------------------------------------------

  /// La tarjeta de una coincidencia: la rejilla que la fórmula miró, con las
  /// casillas usadas coloreadas como en la ventana de patrones, y debajo lo
  /// que dejaron las variables, las marcas y los cálculos.
  Widget _tarjetaAparicion(AparicionFormula aparicion) {
    final resultado = aparicion.resultado;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.check_circle,
                size: 13,
                color: _verde,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  formatearOrden(
                    aparicion.fecha.year * 10000 +
                        aparicion.fecha.month * 100 +
                        aparicion.fecha.day,
                  ),
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: _tinta,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'Fórmula cumplida',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: _verde,
                ),
              ),
              const SizedBox(width: 6),
              _pastilla(
                '${nombreEstado(aparicion.estado)} · '
                '${nombreTurno(aparicion.turno)}',
              ),
            ],
          ),
          const SizedBox(height: 6),
          _RejillaSemanas(
            turnos: _turnosUsadosDe(aparicion),
            desplazes: _desplazesDe(aparicion),
            filasPorSemana:
                kTurnosPorState[aparicion.estado]!.length,
            filas: _semanasDe(aparicion),
            domingoInicial: aparicion.domingoInicial,
            celdasPatron: aparicion.celdasPatron,
            celdaAncla: aparicion.celdaAncla,
            celdasMarcadas: aparicion.celdasMarcadas,
            valores: aparicion.casillas,
            colorDe: colorDe,
          ),
          for (final variable in resultado.variables)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                '${variable.clave} = ${_textoValor(variable.valor)}',
                style: const TextStyle(fontSize: 10, color: _ambar),
              ),
            ),
          for (final marca in resultado.marcas)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                'Marca ${marca.referencia}: ${_textoValor(marca.valor)}',
                style: const TextStyle(fontSize: 10, color: _tinta),
              ),
            ),
          for (final calculo in resultado.calculos)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                '${calculo.clave}: ${_textoValor(calculo.valor)}',
                style: const TextStyle(fontSize: 10, color: _tinta),
              ),
            ),
        ],
      ),
    );
  }

  /// Turnos que usa la fórmula en esta aparición: los de sus casillas, en el
  /// orden de la lotería — como `PatronTabla.turnos` en patrones, solo los
  /// turnos del dibujo, así la rejilla nunca muestra bandas de más.
  List<String> _turnosUsadosDe(AparicionFormula aparicion) {
    final turnosLoteria =
        kTurnosPorState[aparicion.estado] ?? const <String>['M'];
    final usados = <String>{};
    for (final clave in aparicion.casillas.keys) {
      usados.add(turnosLoteria[(int.parse(clave.substring(1)) - 1) % turnosLoteria.length]);
    }
    if (usados.isEmpty) usados.add(turnosLoteria.first);
    return <String>[
      for (final turno in turnosLoteria)
        if (usados.contains(turno)) turno,
      for (final turno in usados)
        if (!turnosLoteria.contains(turno)) turno,
    ];
  }

  /// Fila dentro de la semana de cada turno usado, alineado con
  /// [_turnosUsadosDe]: Tarde = 1, Noche = 2… según el orden de la lotería.
  List<int> _desplazesDe(AparicionFormula aparicion) {
    final turnosLoteria =
        kTurnosPorState[aparicion.estado] ?? const <String>['M'];
    return <int>[
      for (final turno in _turnosUsadosDe(aparicion))
        turnosLoteria.indexOf(turno),
    ];
  }

  /// Semanas de la rejilla de una aparición: la mayor fila publicada por el
  /// buscador, pasada de filas por turno a semanas completas.
  int _semanasDe(AparicionFormula aparicion) {
    var maxima = 0;
    for (final clave in aparicion.casillas.keys) {
      final fila = int.tryParse(clave.substring(1)) ?? 0;
      if (fila > maxima) maxima = fila;
    }
    if (maxima == 0) return 2;
    return (maxima + _turnosUsadosDe(aparicion).length - 1) ~/
        _turnosUsadosDe(aparicion).length;
  }

  /// Un valor VTP en texto corto, para las líneas de resultados.
  String _textoValor(VtpValor valor) {
    if (valor.tipo == VtpTipoDato.logico) {
      return valor.booleano ? 'verdadero' : 'falso';
    }
    final crudo = valor.valor;
    if (crudo is double && crudo == crudo.roundToDouble()) {
      return crudo.toInt().toString();
    }
    return '$crudo';
  }
}

extension _Primeros<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}

/// La rejilla compartida, como la del buscador de patrones (`RejillaPatron`):
/// cada fila es una semana de siete días y a su lado va un bloque de columnas
/// por cada turno que el dibujo usa —solo esos, no todos los de la lotería,
/// así la rejilla nunca sale «doble» con un dibujo de un solo turno. En el
/// dibujo de la cabecera las casillas del patrón van pintadas sin valores
/// (la rejilla de referencia); en las coincidencias llevan su fijo real, con
/// el color de la fórmula, el ancla con borde fuerte y las marcas en ámbar.
class _RejillaSemanas extends StatelessWidget {
  const _RejillaSemanas({
    required this.turnos,
    required this.desplazes,
    required this.filasPorSemana,
    required this.filas,
    this.domingoInicial,
    this.celdasPatron = const <String>{},
    this.celdaAncla,
    this.celdasMarcadas = const <String>{},
    required this.valores,
    this.mapeo,
    this.colorDe,
    this.soloDibujo = false,
  });

  /// Turnos que usa el dibujo, en el orden de su lotería.
  final List<String> turnos;

  /// Fila dentro de la semana de cada turno usado (Día = 0, Tarde = 1…),
  /// alineado con [turnos]: las coordenadas siguen el orden completo de la
  /// lotería, así una casilla de Tarde es la fila 2 aunque el dibujo no use
  /// la fila 1 del Día.
  final List<int> desplazes;

  /// Filas por semana de la lotería del dibujo: la que separa las semanas
  /// en las coordenadas (2 en Florida, 3 en Georgia).
  final int filasPorSemana;

  /// Semanas de la rejilla: cada fila visual muestra una semana.
  final int filas;

  /// Domingo de la primera semana: para rotular los meses.
  final DateTime? domingoInicial;

  /// Casillas del patrón, como coordenadas de esta rejilla.
  final Set<String> celdasPatron;

  final String? celdaAncla;

  /// Casillas marcadas por las acciones, en ámbar.
  final Set<String> celdasMarcadas;

  /// Fijos de la rejilla: coordenada → fijo.
  final Map<String, String>? valores;

  /// Coordenadas del dibujo → coordenadas de esta rejilla (solo el dibujo).
  final Map<String, String>? mapeo;

  final Color? Function(String fijo)? colorDe;

  /// Dibujo de la cabecera: la rejilla de referencia del laboratorio, con el
  /// patrón pintado y sin fijos, como el «Patrón dibujado» de patrones.
  final bool soloDibujo;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, limites) {
        final disponible =
            limites.maxWidth.isFinite ? limites.maxWidth : 330.0;
        // Como en RejillaPatron: el ancho se reparte entre los turnos que
        // usa el dibujo, un bloque de siete columnas por turno.
        final hueco = 8.0 * (turnos.length - 1);
        final lado = ((disponible - 26 - hueco) / (7 * turnos.length))
            .clamp(9.0, 24.0);
        final alto = lado * 0.95;
        final fuente = lado >= 20
            ? 9.5
            : (lado >= 17 ? 8.5 : (lado >= 13 ? 7.5 : 6.5));

        // La coordenada de una casilla: fila = semana de 1 a `filas`, bloque
        // = turno del dibujo, columna = día de la semana. La fila sigue el
        // orden completo de la lotería (`filasPorSemana`), no solo los turnos
        // usados: así las casillas caen donde el dibujo las puso.
        String coordenada(int semana, int bloqueTurno, int dia) =>
            '${String.fromCharCode(65 + dia)}'
            '${semana * filasPorSemana + desplazes[bloqueTurno] + 1}';

        final encabezado = Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const SizedBox(width: 26),
            for (var t = 0; t < turnos.length; t++) ...<Widget>[
              if (t > 0) const SizedBox(width: 8),
              SizedBox(
                width: lado * 7,
                child: Text(
                  nombreTurno(turnos[t]),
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
        );

        final filas = <Widget>[encabezado, const SizedBox(height: 2)];
        for (var semana = 0; semana < this.filas; semana++) {
          final domingoFila = domingoInicial == null
              ? null
              : DateTime(
                  domingoInicial!.year,
                  domingoInicial!.month,
                  domingoInicial!.day + semana * 7,
                );
          filas.add(
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SizedBox(
                  width: 26,
                  child: Text(
                    domingoFila == null
                        ? 'S${semana + 1}'
                        : nombreMes(domingoFila.month)
                            .substring(0, 3)
                            .toUpperCase(),
                    style: const TextStyle(
                      fontSize: 7.5,
                      fontWeight: FontWeight.w700,
                      color: _gris,
                    ),
                  ),
                ),
                for (var t = 0; t < turnos.length; t++) ...<Widget>[
                  if (t > 0) const SizedBox(width: 8),
                  for (var dia = 0; dia < 7; dia++)
                    _casilla(
                      coordenada(semana, t, dia),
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

  String? _fijoDe(String coordenada) {
    final destino = mapeo?[coordenada] ?? coordenada;
    return valores?[destino];
  }

  Widget _casilla(
    String coordenada,
    double lado,
    double alto,
    double fuente,
  ) {
    final fijo = soloDibujo ? '' : (_fijoDe(coordenada) ?? '');
    // En el dibujo de la cabecera las coordenadas son las del laboratorio y
    // el mapeo las lleva a la rejilla real; en las apariciones ya son las
    // coordenadas de su propia rejilla.
    final esPatron = celdasPatron.contains(coordenada);
    final esAncla = coordenada == celdaAncla;
    final esMarcada = celdasMarcadas.contains(coordenada);
    final colorRegla = colorDe == null || fijo.isEmpty ? null : colorDe!(fijo);

    final fondo = esMarcada
        ? _ambarClaro
        : (esPatron
            ? (colorRegla ?? const Color(0xFFEFF6FF))
            : (esAncla ? const Color(0xFFDBEAFE) : Colors.white));
    final borde = esMarcada
        ? const Border.fromBorderSide(
            BorderSide(color: Color(0xFFF59E0B), width: 1.6),
          )
        : (esAncla
            ? const Border.fromBorderSide(
                BorderSide(color: _acento, width: 1.4),
              )
            : (esPatron
                ? const Border.fromBorderSide(
                    BorderSide(color: _acento, width: 1.3),
                  )
                : const Border.fromBorderSide(
                    BorderSide(color: Color(0xFFEDF2F7), width: 0.6),
                  )));

    Color texto;
    if (esMarcada) {
      texto = _ambar;
    } else if (esPatron) {
      texto = ColorEngine.esClaro(fondo)
          ? const Color(0xFF111111)
          : Colors.white;
    } else if (esAncla) {
      texto = const Color(0xFF1D4ED8);
    } else {
      texto = _gris;
    }

    return Container(
      width: lado,
      height: alto,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: fondo, border: borde),
      child: fijo.isEmpty
          ? null
          : Text(
              fijo,
              style: TextStyle(
                fontSize: fuente,
                fontWeight: esPatron || esMarcada || esAncla
                    ? FontWeight.w800
                    : FontWeight.w500,
                color: texto,
              ),
            ),
    );
  }
}
