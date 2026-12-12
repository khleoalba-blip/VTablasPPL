import 'package:flutter/material.dart';

import '../../core/constants.dart';

/// Iconos del proyecto original (carpeta `icons/`).
class IconoEstado extends StatelessWidget {
  const IconoEstado(this.estado, {super.key, this.tamano = 26});

  final String estado;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: estado,
      child: Image.asset(
        'assets/icons/${estado.toLowerCase()}.png',
        width: tamano,
        height: tamano,
        fit: BoxFit.contain,
      ),
    );
  }
}

class IconoTurno extends StatelessWidget {
  const IconoTurno(this.turno, {super.key, this.tamano = 26});

  final String turno;
  final double tamano;

  static const Map<String, String> _archivos = <String, String>{
    'M': 'md',
    'E': 'ev',
    'N': 'ng',
  };

  @override
  Widget build(BuildContext context) {
    final archivo = _archivos[turno] ?? 'md';
    return Tooltip(
      message: nombreTurno(turno),
      child: Image.asset(
        'assets/icons/$archivo.png',
        width: tamano,
        height: tamano,
        fit: BoxFit.contain,
      ),
    );
  }
}

class IconoDigito extends StatelessWidget {
  const IconoDigito(this.digito, {super.key, this.tamano = 26});

  final String digito;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/icons/$digito.png',
      width: tamano,
      height: tamano,
      fit: BoxFit.contain,
    );
  }
}

/// Fila de iconos para un número tipo `1-2-3` o `123`.
class FilaNumeros extends StatelessWidget {
  const FilaNumeros(this.numeros, {super.key, this.tamano = 26});

  final String numeros;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final digitos = numeros.replaceAll('-', '').split('');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final digito in digitos)
          Padding(
            padding: const EdgeInsets.only(left: 3),
            child: IconoDigito(digito, tamano: tamano),
          ),
      ],
    );
  }
}

class IconoDia extends StatelessWidget {
  const IconoDia(this.dia, {super.key, this.tamano = 30});

  final int dia;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final archivo = dia.toString().padLeft(2, '0');
    return Image.asset(
      'assets/icons/$archivo.png',
      width: tamano,
      height: tamano,
      fit: BoxFit.contain,
    );
  }
}
