import 'package:flutter/material.dart';

import 'data/charadas.dart';
import 'data/repositorio.dart';
import 'state/app_state.dart';
import 'ui/home_shell.dart';
import 'ui/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // La charada del asesor se carga de una vez, mientras arranca la interfaz.
  Charadas.cargar();
  runApp(const VTablasPPLApp());
}

class VTablasPPLApp extends StatefulWidget {
  const VTablasPPLApp({super.key});

  @override
  State<VTablasPPLApp> createState() => _VTablasPPLAppState();
}

class _VTablasPPLAppState extends State<VTablasPPLApp> {
  late final AppState _state = AppState(Repositorio());

  @override
  void initState() {
    super.initState();
    _state.init();
  }

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VTablasPPL',
      debugShowCheckedModeBanner: false,
      theme: construirTema(),
      home: HomeShell(state: _state),
    );
  }
}
