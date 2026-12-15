import 'patron_tabla.dart';
import 'vtp_language.dart';

/// Construye el contexto VTP de una aparición concreta del patrón.
///
/// [valoresCasillas] contiene los fijos de la rejilla coincidente, indexados
/// por coordenadas de esa rejilla (por ejemplo, D4 → 82).
/// [referenciasRelativas] relaciona las coordenadas del patrón original con
/// las coordenadas equivalentes de ESTA coincidencia (A2 → D4).
///
/// El llamador debe calcular el mapa sobre la rejilla coincidente, no reutilizar
/// las coordenadas físicas del dibujo original. Así cada aparición conserva
/// sus propios datos y metadatos.
class VtpAdaptadorCoincidencia {
  const VtpAdaptadorCoincidencia._();

  static VtpContexto crear({
    required CoincidenciaPatron coincidencia,
    required Map<String, String> valoresCasillas,
    required Map<String, String> referenciasRelativas,
    required int posicion,
  }) {
    final casillas = <String, VtpValor>{};
    for (final entrada in valoresCasillas.entries) {
      final referencia = _normalizarReferencia(entrada.key);
      casillas[referencia] = VtpValor.fijo(entrada.value.trim());
    }

    final relativas = <String, String>{};
    for (final entrada in referenciasRelativas.entries) {
      final origen = _normalizarReferencia(entrada.key);
      final destino = _normalizarReferencia(entrada.value);
      if (!casillas.containsKey(destino)) {
        throw VtpError(
          'La casilla coincidente $destino no tiene un valor disponible.',
        );
      }
      relativas[origen] = destino;
    }

    return VtpContexto(
      casillas: casillas,
      referenciasRelativas: relativas,
      fecha: fechaDeOrden(coincidencia.ordenAncla),
      turno: coincidencia.turno,
      posicion: posicion,
    );
  }

  static String _normalizarReferencia(String referencia) {
    final normalizada = referencia.trim().toUpperCase();
    if (!RegExp(r'^[A-G][1-9][0-9]*$').hasMatch(normalizada)) {
      throw VtpError('Coordenada de rejilla no válida: $referencia.');
    }
    return normalizada;
  }
}
