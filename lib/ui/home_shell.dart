import 'package:flutter/material.dart';

import '../state/app_state.dart';
import 'ayuda_page.dart';
import 'datos_page.dart';
import 'estadisticas_page.dart';
import 'historial_page.dart';
import 'jugada_page.dart';
import 'laboratorio_page.dart';
import 'prediccion_page.dart';
import 'tabla_page.dart';
import 'widgets/panel_alertas.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.state});

  final AppState state;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  /// Tabla, Análisis, Predicción e Historial. Jugada se abre desde el menú,
  /// como las demás herramientas: la barra de abajo respira y los nombres no
  /// se cortan.
  static const int _cantidadPaginas = 4;

  int _indice = 0;

  /// Pestañas que ya se abrieron al menos una vez. Guardamos el índice, no el
  /// widget: si se reutiliza la misma instancia, Flutter se salta el rebuild
  /// y los cambios de filtros o reglas no se verían hasta reiniciar.
  final Set<int> _visitadas = <int>{};

  Widget _pagina(int indice) {
    switch (indice) {
      case 0:
        return TablaPage(state: widget.state);
      case 1:
        return EstadisticasPage(state: widget.state);
      case 2:
        return PrediccionPage(state: widget.state);
      default:
        return HistorialPage(state: widget.state);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;

    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: <Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    'assets/icon/icono_app.png',
                    width: 30,
                    height: 30,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 10),
                const Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        'VTablasPPL',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Estadísticas de lotería',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, height: 1.1),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: <Widget>[
              // Actualizar base vive en la barra, junto a la campana: es lo
              // que se usa a diario y no merece dos toques.
              IconButton(
                tooltip: 'Actualizar base',
                onPressed: () => _abrir(
                  context,
                  'Actualizar base',
                  (_) => DatosPage(state: widget.state),
                ),
                icon: const Icon(Icons.cloud_download_outlined),
              ),
              CampanaAlertas(state: state),
              // Las herramientas pasan a un menu con su icono; la campana sigue
              // a la vista porque es informacion, no una herramienta.
              PopupMenuButton<String>(
                tooltip: 'Herramientas',
                icon: const Icon(Icons.more_vert),
                onSelected: (valor) {
                  switch (valor) {
                    case 'jugada':
                      _abrir(
                        context,
                        'Jugada',
                        (_) => JugadaPage(state: widget.state),
                      );
                    case 'laboratorio':
                      _abrir(
                        context,
                        'Laboratorio',
                        (_) => LaboratorioPage(state: widget.state),
                      );
                    case 'ayuda':
                      _abrir(
                        context,
                        'Ayuda',
                        (_) => AyudaPage(state: widget.state),
                      );
                  }
                },
                itemBuilder: (context) => <PopupMenuEntry<String>>[
                  _opcion('jugada', Icons.savings_outlined, 'Jugada'),
                  _opcion('laboratorio', Icons.science_outlined, 'Laboratorio'),
                  _opcion('ayuda', Icons.help_outline, 'Ayuda'),
                ],
              ),
],
          ),
          body: _cuerpo(state),
          bottomNavigationBar: state.cargando
              ? null
              : NavigationBar(
                  selectedIndex: _indice,
                  onDestinationSelected: (indice) =>
                      setState(() => _indice = indice),
                  destinations: const <NavigationDestination>[
                    NavigationDestination(
                      icon: Icon(Icons.grid_on_outlined),
                      selectedIcon: Icon(Icons.grid_on),
                      label: 'Tabla',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.insights_outlined),
                      selectedIcon: Icon(Icons.insights),
                      label: 'Análisis',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.auto_awesome_outlined),
                      selectedIcon: Icon(Icons.auto_awesome),
                      label: 'Predicción',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.history_outlined),
                      selectedIcon: Icon(Icons.history),
                      label: 'Historial',
                    ),
                  ],
                ),
        );
      },
    );
  }

  /// Abre una página encima de la principal.
  ///
  /// El constructor se ejecuta dentro de un `AnimatedBuilder`: así la página
  /// sigue viendo los cambios del estado mientras está abierta. Antes se pasaba
  /// el widget ya construido, y al dejar de ser pestaña dejó de refrescarse.
  void _abrir(BuildContext context, String titulo, WidgetBuilder constructor) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          appBar: AppBar(title: Text(titulo)),
          body: AnimatedBuilder(
            animation: widget.state,
            builder: (context, _) => constructor(context),
          ),
        ),
      ),
    );
  }

  Widget _cuerpo(AppState state) {
    if (state.cargando) return _pantallaCarga();

    final error = state.error;
    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.error_outline, size: 40, color: Color(0xFFDC2626)),
              const SizedBox(height: 12),
              Text(error, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => state.init(),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    // Las pestañas se crean al abrirlas: así el predictor no se calcula al
    // arrancar. En cada rebuild se entrega una instancia nueva para que los
    // cambios de estado lleguen a la pantalla.
    _visitadas.add(_indice);
    return IndexedStack(
      index: _indice,
      children: <Widget>[
        for (var i = 0; i < _cantidadPaginas; i++)
          _visitadas.contains(i) ? _pagina(i) : const SizedBox.shrink(),
      ],
    );
  }

  Widget _pantallaCarga() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Image.asset(
              'assets/icon/icono_app.png',
              width: 88,
              height: 88,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 22),
          const SizedBox(
            width: 170,
            child: LinearProgressIndicator(minHeight: 5),
          ),
          const SizedBox(height: 14),
          const Text(
            'Cargando la base local…',
            style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }
}

/// Una entrada del menú de herramientas: icono a la izquierda y texto detrás.
PopupMenuItem<String> _opcion(String valor, IconData icono, String texto) {
  return PopupMenuItem<String>(
    value: valor,
    child: Row(
      children: <Widget>[
        Icon(icono, size: 19, color: Colors.black),
        const SizedBox(width: 12),
        Text(texto),
      ],
    ),
  );
}
