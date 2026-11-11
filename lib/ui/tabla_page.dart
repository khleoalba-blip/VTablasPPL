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
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: _Filtros(state: state),
        ),
        _barraHerramientas(context),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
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

  Widget _barraHerramientas(BuildContext context) {
    final porcentaje = (state.zoom * 100).round();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Row(
        children: <Widget>[
          IconButton.filledTonal(
            onPressed: state.zoom <= 0.6
                ? null
                : () => state.setZoom(state.zoom - 0.1),
            icon: const Icon(Icons.remove, size: 18),
            tooltip: 'Reducir',
          ),
          SizedBox(
            width: 62,
            child: Text(
              '$porcentaje%',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          IconButton.filledTonal(
            onPressed: state.zoom >= 2.0
                ? null
                : () => state.setZoom(state.zoom + 0.1),
            icon: const Icon(Icons.add, size: 18),
            tooltip: 'Ampliar',
          ),
          const Spacer(),
          FilledButton.tonalIcon(
            onPressed: () => _mostrarExportacion(context),
            icon: const Icon(Icons.ios_share, size: 18),
            label: const Text('Exportar'),
          ),
        ],
      ),
    );
  }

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
                subtitle: const Text('La tabla tal como se ve en pantalla'),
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
    mensajero.showSnackBar(
      const SnackBar(content: Text('Generando imagen…')),
    );
    try {
      final bytes = await renderizarTablaPng(tabla);
      final nombre =
          'tabla_${state.estado}_${state.anio}_${state.vista == 0 ? 'cubabingo' : 'turnos'}.png';
      final archivo = await archivoTemporal(nombre, bytes);
      await compartirArchivo(
        archivo,
        texto: 'Tabla ${nombreEstado(state.estado)} ${state.anio}',
      );
    } catch (error) {
      mensajero.showSnackBar(
        SnackBar(content: Text('No se pudo generar la imagen: $error')),
      );
    }
  }

  Future<void> _compartirExcel(BuildContext context) async {
    final tabla = state.construirTabla();
    if (tabla == null) return;
    final mensajero = ScaffoldMessenger.of(context);
    mensajero.showSnackBar(
      const SnackBar(content: Text('Generando Excel…')),
    );
    try {
      final bytes = exportarTablaXlsx(tabla);
      final nombre =
          'tabla_${state.estado}_${state.anio}_${state.vista == 0 ? 'cubabingo' : 'turnos'}.xlsx';
      final archivo = await archivoTemporal(nombre, bytes);
      await compartirArchivo(
        archivo,
        texto: 'Tabla ${nombreEstado(state.estado)} ${state.anio}',
      );
    } catch (error) {
      mensajero.showSnackBar(
        SnackBar(content: Text('No se pudo generar el Excel: $error')),
      );
    }
  }
}

class _Filtros extends StatelessWidget {
  const _Filtros({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final anios = state.anios;
    final anioActual = anios.contains(state.anio) ? state.anio : null;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: <Widget>[
                _desplegable<String>(
                  ancho: 118,
                  valor: anioActual,
                  pista: 'Año',
                  items: <DropdownMenuItem<String>>[
                    for (final anio in anios)
                      DropdownMenuItem<String>(value: anio, child: Text(anio)),
                  ],
                  onChanged: (valor) => state.setAnio(valor),
                ),
                _desplegable<int>(
                  ancho: 148,
                  valor: state.mes ?? 0,
                  items: <DropdownMenuItem<int>>[
                    const DropdownMenuItem<int>(value: 0, child: Text('Todos los meses')),
                    for (var mes = 1; mes <= 12; mes++)
                      DropdownMenuItem<int>(
                        value: mes,
                        child: Text(nombreMes(mes)),
                      ),
                  ],
                  onChanged: (valor) =>
                      state.setMes(valor == null || valor == 0 ? null : valor),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SegmentedButton<String>(
              showSelectedIcon: false,
              segments: <ButtonSegment<String>>[
                for (final estado in kEstados)
                  ButtonSegment<String>(
                    value: estado,
                    label: Text(estado, style: const TextStyle(fontSize: 13)),
                  ),
              ],
              selected: <String>{state.estado},
              onSelectionChanged: (seleccion) =>
                  state.setEstado(seleccion.first),
            ),
            const SizedBox(height: 8),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const <ButtonSegment<int>>[
                ButtonSegment<int>(
                  value: 0,
                  label: Text('Cubabingo', style: TextStyle(fontSize: 13)),
                  icon: Icon(Icons.grid_on, size: 16),
                ),
                ButtonSegment<int>(
                  value: 1,
                  label: Text('Turnos', style: TextStyle(fontSize: 13)),
                  icon: Icon(Icons.calendar_view_week, size: 16),
                ),
              ],
              selected: <int>{state.vista},
              onSelectionChanged: (seleccion) => state.setVista(seleccion.first),
            ),
          ],
        ),
      ),
    );
  }

  Widget _desplegable<T>({
    required double ancho,
    required T? valor,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
    String? pista,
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
}
