import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../export/compartir.dart';
import '../export/excel_tabla.dart';
import '../export/imagen_tabla.dart';
import '../state/app_state.dart';
import 'widgets/tabla_grid.dart';

class TablaPage extends StatelessWidget {
  const TablaPage({super.key, required this.state});

  final AppState state;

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
                  : TablaGrid(tabla: tabla, zoom: state.zoom),
            ),
          ),
        ),
      ],
    );
  }

  Widget _barraSuperior(BuildContext context) {
    final resumen = <String>[
      nombreEstado(state.estado),
      state.anio ?? '—',
      state.mes == null ? 'Todos los meses' : nombreMes(state.mes!),
      state.vista == 0 ? 'Cubabingo' : 'Turnos',
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  '${resumen[0]} · ${resumen[1]}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
                Text(
                  '${resumen[2]} · ${resumen[3]}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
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
