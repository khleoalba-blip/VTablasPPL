import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../logic/patron_tabla.dart';
import '../logic/vtp_actions.dart';
import '../logic/vtp_formula_search.dart';

const Color _acento = Color(0xFF0E63C4);
const Color _tinta = Color(0xFF0F172A);
const Color _gris = Color(0xFF64748B);
const Color _borde = Color(0xFFE2E8F0);
const Color _verde = Color(0xFF15803D);
const Color _rojo = Color(0xFFB91C1C);
const Color _ambar = Color(0xFFB45309);

/// Ventana de resultados del buscador de fórmulas: arriba el resumen de la
/// ejecución y debajo, de la más nueva a la más vieja, una tarjeta por
/// aparición con la rejilla que la fórmula miró.
///
/// Cada rejilla se dibuja como la del buscador de patrones: filas de semana y
/// columnas por turno, con las casillas de la fórmula coloreadas según el
/// veredicto —verde cuando la fórmula la aceptó— y las marcas y cálculos que
/// dejaron las acciones.
class FormulaResultadosPage extends StatelessWidget {
  const FormulaResultadosPage({
    super.key,
    required this.busqueda,
    required this.nombre,
    required this.filtros,
  });

  final BusquedaFormula busqueda;
  final String nombre;
  final FiltrosFormula filtros;

  @override
  Widget build(BuildContext context) {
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
          if (busqueda.apariciones.isEmpty)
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
                  '${busqueda.apariciones.length} apariciones',
                  style: const TextStyle(fontSize: 11, color: _gris),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final aparicion in busqueda.apariciones) ...<Widget>[
              _tarjetaAparicion(aparicion),
              const SizedBox(height: 10),
            ],
          ],
        ],
      ),
    );
  }

  // --- cabecera ------------------------------------------------------------

  Widget _cabecera(BuildContext context) {
    final aceptadas = busqueda.aceptadas;
    return Container(
      padding: const EdgeInsets.all(12),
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
              Expanded(
                child: Text(
                  'Resultado de la búsqueda',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _tinta,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                '$aceptadas',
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
                    'apariciones aceptadas',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: _tinta),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'De ${busqueda.serie} sorteos con fijo en la serie: '
            '${busqueda.rechazadas} rechazadas y ${busqueda.errores} con '
            'error.',
            style: const TextStyle(fontSize: 11, color: _gris),
          ),
          if (filtros.activo) ...<Widget>[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final estado in filtros.estados)
                  _pastilla(nombreEstado(estado)),
                for (final turno in filtros.turnos)
                  _pastilla(nombreTurno(turno)),
                if (filtros.semana) _pastilla('Mismo día de semana'),
                if (filtros.diaMes) _pastilla('Mismo día del mes'),
              ],
            ),
          ],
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
          'Ningún sorteo pasa el filtro con estos criterios.',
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

  // --- una aparición -------------------------------------------------------

  Widget _tarjetaAparicion(AparicionFormula aparicion) {
    final resultado = aparicion.resultado;
    final aceptada = resultado.estado == VtpEstadoAparicion.aceptada;
    final error = resultado.estado == VtpEstadoAparicion.error;
    final color = aceptada ? _verde : (error ? _rojo : _gris);
    final titulo = aceptada
        ? 'Fórmula aceptada'
        : (error ? 'Error al evaluar' : 'Condición no cumplida');

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: aceptada ? const Color(0xFFBBF7D0) : _borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                aceptada
                    ? Icons.check_circle
                    : (error ? Icons.error : Icons.remove_circle_outline),
                size: 13,
                color: color,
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
                titulo,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: color,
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
          _RejillaAparicion(aparicion: aparicion),
          if (resultado.error != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              resultado.error!,
              style: const TextStyle(fontSize: 10, color: _rojo),
            ),
          ],
          for (final marca in resultado.marcas)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                'Marca ${marca.referencia}: ${marca.valor.valor}',
                style: const TextStyle(fontSize: 10, color: _tinta),
              ),
            ),
          for (final calculo in resultado.calculos)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                '${calculo.clave}: ${calculo.valor.valor}',
                style: const TextStyle(fontSize: 10, color: _tinta),
              ),
            ),
        ],
      ),
    );
  }
}

/// La rejilla que miró la fórmula en esta aparición: filas de semana con un
/// bloque de siete columnas por turno, como la rejilla de referencia del
/// laboratorio. Las casillas con fijo se pintan; el ancla va en azul fuerte.
class _RejillaAparicion extends StatelessWidget {
  const _RejillaAparicion({required this.aparicion});

  final AparicionFormula aparicion;

  @override
  Widget build(BuildContext context) {
    final turnos = kTurnosPorState[aparicion.estado] ?? const <String>['M'];
    final totalFilas = turnos.length * 2; // dos semanas, como el laboratorio
    final columnaAncla = aparicion.fecha.weekday % 7; // domingo = 0
    // El ancla del sorteo cae en la semana de su marco: la primera semana
    // de la rejilla, en la fila de su turno.
    final filaAncla = turnos.indexOf(aparicion.turno) + 1;

    return LayoutBuilder(
      builder: (context, limites) {
        final disponible =
            limites.maxWidth.isFinite ? limites.maxWidth : 330.0;
        final hueco = 6.0 * (turnos.length - 1);
        final lado = ((disponible - 24 - hueco) / (7 * turnos.length))
            .clamp(9.0, 22.0);
        final alto = lado * 0.95;
        final fuente = lado >= 18 ? 8.5 : (lado >= 14 ? 7.5 : 6.5);

        final filas = <Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const SizedBox(width: 22),
              for (var i = 0; i < turnos.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: 6),
                SizedBox(
                  width: lado * 7,
                  child: Text(
                    nombreTurno(turnos[i]),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 8.5,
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

        for (var fila = 1; fila <= totalFilas; fila++) {
          final semana = (fila - 1) ~/ turnos.length;
          filas.add(
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SizedBox(
                  width: 22,
                  child: Text(
                    'S${semana + 1}',
                    style: const TextStyle(
                      fontSize: 7.5,
                      fontWeight: FontWeight.w700,
                      color: _gris,
                    ),
                  ),
                ),
                for (var t = 0; t < turnos.length; t++) ...<Widget>[
                  if (t > 0) const SizedBox(width: 6),
                  for (var dia = 0; dia < 7; dia++)
                    _casilla(
                      '${String.fromCharCode(65 + dia)}$fila',
                      lado,
                      alto,
                      fuente,
                      esAncla:
                          fila == filaAncla &&
                          t == turnos.indexOf(aparicion.turno) &&
                          dia == columnaAncla,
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
    String clave,
    double lado,
    double alto,
    double fuente, {
    bool esAncla = false,
  }) {
    final fijo = aparicion.casillas[clave];
    final esCasillaFormula = fijo != null;
    final fondo = esAncla
        ? const Color(0xFFDBEAFE)
        : (esCasillaFormula ? const Color(0xFFEFF6FF) : Colors.white);
    final borde = esAncla
        ? const Border.fromBorderSide(
            BorderSide(color: _acento, width: 1.4),
          )
        : Border.all(color: const Color(0xFFEDF2F7), width: 0.6);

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
                fontWeight: esAncla ? FontWeight.w800 : FontWeight.w500,
                color: esAncla ? const Color(0xFF1D4ED8) : _gris,
              ),
            ),
    );
  }
}
