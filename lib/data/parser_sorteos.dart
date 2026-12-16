import 'dart:convert';

import '../core/constants.dart';
import '../models/sorteo.dart';

/// Convierte el JSON completo de sorteos en una lista ordenada.
///
/// Se ejecuta en un isolate aparte (ver `Repositorio`), por eso es una función
/// de nivel superior: con ~64.000 registros el parseo y el ordenado tardan lo
/// suficiente como para congelar la interfaz si se hicieran en el hilo
/// principal.
List<Sorteo> parsearSorteos(String crudo) {
  final lista = Sorteo.listaDesdeJson(jsonDecode(crudo));
  lista.sort(compararSorteos);
  return lista;
}

/// Orden por fecha y, dentro del mismo día, por prioridad de turno.
int compararSorteos(Sorteo a, Sorteo b) {
  final porFecha = a.orden.compareTo(b.orden);
  if (porFecha != 0) return porFecha;
  final pa = kPrioridad[a.clavePrioridad] ?? 99;
  final pb = kPrioridad[b.clavePrioridad] ?? 99;
  return pa.compareTo(pb);
}

/// Mezcla dos listas por `fecha-estado-turno`. Los elementos de [nuevos]
/// pisan a los de [base], para que la base del usuario gane sobre la semilla.
List<Sorteo> fusionarSorteos(List<Sorteo> base, List<Sorteo> nuevos) {
  final mapa = <String, Sorteo>{
    for (final sorteo in base) sorteo.clave: sorteo,
  };
  for (final sorteo in nuevos) {
    mapa[sorteo.clave] = sorteo;
  }
  final lista = mapa.values.toList()..sort(compararSorteos);
  return lista;
}
