import 'dart:io';

import 'package:flutter/material.dart';

import '../data/charadas.dart';
import '../data/extras_service.dart';

class AdivinanzasPage extends StatefulWidget {
  const AdivinanzasPage({super.key});

  @override
  State<AdivinanzasPage> createState() => _AdivinanzasPageState();
}

class _AdivinanzasPageState extends State<AdivinanzasPage> {
  final ExtrasService _service = ExtrasService();

  List<SeccionExtra> _secciones = <SeccionExtra>[];
  bool _cargando = true;
  bool _actualizandoTodas = false;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _service.cerrar();
    super.dispose();
  }

  Future<void> _cargar() async {
    final lista = await _service.cargar();
    if (!mounted) return;
    setState(() {
      _secciones = lista;
      _cargando = false;
    });
  }

  Future<void> _actualizarTodas() async {
    setState(() => _actualizandoTodas = true);
    final errores = await _service.actualizarTodas();
    await _cargar();
    if (!mounted) return;
    setState(() => _actualizandoTodas = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      duration: const Duration(seconds: 3),
        content: Text(
          errores.isEmpty
              ? 'Todas las secciones se actualizaron.'
              : 'Con avisos: ${errores.join(' | ')}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Adivinanzas y especiales'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Actualizar todas',
            onPressed: _actualizandoTodas ? null : _actualizarTodas,
            icon: _actualizandoTodas
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.cloud_download_outlined),
          ),
        ],
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                mainAxisExtent: 176,
              ),
              itemCount: _secciones.length,
              itemBuilder: (context, indice) =>
                  _tarjetaSeccion(_secciones[indice]),
            ),
    );
  }

  Widget _tarjetaSeccion(SeccionExtra seccion) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _abrirDetalle(seccion),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              height: 62,
              width: double.infinity,
              child: seccion.imagen == null
                  ? Container(
                      color: const Color(0xFFEFF6FF),
                      child: Icon(
                        _icono(seccion.clave),
                        color: const Color(0xFF2563EB),
                        size: 28,
                      ),
                    )
                  : _vistaImagen(seccion.imagen!, alto: 62, ajuste: BoxFit.cover),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    seccion.titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _resumenTexto(seccion.texto),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      height: 1.3,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _abrirDetalle(SeccionExtra seccion) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DetalleAdivinanzaPage(seccion: seccion),
      ),
    );
  }

  static String _resumenTexto(String texto) {
    final lineas = texto
        .split('\n')
        .map((linea) => linea.trim())
        .where((linea) => linea.isNotEmpty)
        .toList();
    if (lineas.length > 1 && RegExp(r'^\(.*\)$').hasMatch(lineas.first)) {
      return lineas.skip(1).join(' ');
    }
    return lineas.join(' ');
  }

  static IconData _icono(String clave) {
    switch (clave) {
      case 'pronostico':
        return Icons.insights;
      case 'numeros_suerte':
        return Icons.casino_outlined;
      case 'coti_chiquita':
        return Icons.pets;
      case 'los_pasos':
        return Icons.directions_walk;
      case 'miami_fla':
        return Icons.beach_access_outlined;
      case 'otras_adivinanzas':
        return Icons.help_outline;
      default:
        return Icons.lightbulb_outline;
    }
  }

  Widget _vistaImagen(String ruta, {required double alto, BoxFit ajuste = BoxFit.contain}) {
    final esUrl = ruta.startsWith('http');
    final imagen = esUrl
        ? Image.network(
            ruta,
            height: alto,
            width: double.infinity,
            fit: ajuste,
            errorBuilder: (_, __, ___) => _sinImagen(alto),
          )
        : Image.file(
            File(ruta),
            height: alto,
            width: double.infinity,
            fit: ajuste,
            errorBuilder: (_, __, ___) => _sinImagen(alto),
          );
    return imagen;
  }

  Widget _sinImagen(double alto) {
    return Container(
      height: alto,
      alignment: Alignment.center,
      color: const Color(0xFFF1F5F9),
      child: const Icon(Icons.image_not_supported_outlined, size: 22),
    );
  }
}

class DetalleAdivinanzaPage extends StatefulWidget {
  const DetalleAdivinanzaPage({super.key, required this.seccion});

  final SeccionExtra seccion;

  @override
  State<DetalleAdivinanzaPage> createState() => _DetalleAdivinanzaPageState();
}

class _DetalleAdivinanzaPageState extends State<DetalleAdivinanzaPage> {
  late SeccionExtra _seccion = widget.seccion;
  final ExtrasService _service = ExtrasService();
  bool _actualizando = false;

  @override
  void dispose() {
    _service.cerrar();
    super.dispose();
  }

  Future<void> _actualizar() async {
    setState(() => _actualizando = true);
    try {
      final nueva = await _service.actualizar(_seccion.clave);
      if (!mounted) return;
      setState(() => _seccion = nueva);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      duration: const Duration(seconds: 3),content: Text('Sección actualizada.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      duration: const Duration(seconds: 3),content: Text('No se pudo actualizar: $error')),
      );
    } finally {
      if (mounted) setState(() => _actualizando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_seccion.titulo),
        actions: <Widget>[
          IconButton(
            tooltip: 'Actualizar',
            onPressed: _actualizando ? null : _actualizar,
            icon: _actualizando
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: <Widget>[
          if (_seccion.imagen != null) ...<Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: _imagen(_seccion.imagen!),
            ),
            const SizedBox(height: 14),
          ],
          Text(
            _seccion.texto,
            style: const TextStyle(fontSize: 14, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _imagen(String ruta) {
    final esUrl = ruta.startsWith('http');
    return esUrl
        ? Image.network(
            ruta,
            fit: BoxFit.contain,
            loadingBuilder: (context, hijo, progreso) =>
                progreso == null ? hijo : const _CargandoImagen(),
            errorBuilder: (_, __, ___) => const _SinImagen(),
          )
        : Image.file(
            File(ruta),
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const _SinImagen(),
          );
  }
}

class _CargandoImagen extends StatelessWidget {
  const _CargandoImagen();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 180,
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _SinImagen extends StatelessWidget {
  const _SinImagen();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 120,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Text(
        'Imagen no disponible',
        style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
      ),
    );
  }
}
