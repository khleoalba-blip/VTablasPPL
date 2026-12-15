import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/data/extras_parser.dart';

const String _paginaSummary = '''
<html><body>
<div class="entry-content is-layout-flow">
  <p>14/11/25</p>
  <details><summary>La coty chiquita<br>Clave 70<br>Bomba: nadie lo quiere</summary></details>
</div>
</body></html>
''';

const String _paginaAdivinanza = '''
<html><body>
<div class="entry-content is-layout-flow">
  <p>Probabilidad y Adivinanzas 04 de Junio de 2025</p>
  <p>Probabilidad: 91, 34, 35, 77</p>
  <p>Palabras claves: cucaracha, ca&ntilde;&oacute;n, sellos</p>
  <p>Su sangre no es roja, es calendario. En cada gota hay un cumplea&ntilde;os.</p>
  <p>Otra adivinanza para la noche.</p>
</div>
</body></html>
''';

const String _paginaPronostico = '''
<html><body>
<article class="entry-card"><summary>Un artículo cualquiera</summary></article>
<article class="entry-card"><summary>Pronosticando los Números<br>Día 14-11-2025<br>Fijos: 00.08.12</summary></article>
</body></html>
''';

void main() {
  test('extrae el summary y la fecha dd/mm/aa', () {
    final fuente = fuentesExtra.firstWhere((f) => f.clave == 'coti_chiquita');
    final extra = parsearExtra(fuente, _paginaSummary);

    expect(extra, isNotNull);
    expect(extra!.fecha, '14/11/25');
    expect(extra.texto, contains('La coty chiquita'));
    expect(extra.texto, contains('Clave 70'));
  });

  test('la adivinanza usa párrafos y convierte la fecha larga', () {
    final fuente = fuentesExtra.firstWhere((f) => f.clave == 'adivinanza');
    final extra = parsearExtra(fuente, _paginaAdivinanza);

    expect(extra, isNotNull);
    expect(extra!.fecha, '04/06/25');
    expect(extra.texto, contains('Probabilidad: 91'));
    expect(extra.texto, contains('cucaracha'));
    expect(extra.texto, contains('Su sangre no es roja'));
  });

  test('el pronóstico busca el artículo correcto en la portada', () {
    final fuente = fuentesExtra.firstWhere((f) => f.clave == 'pronostico');
    final extra = parsearExtra(fuente, _paginaPronostico);

    expect(extra, isNotNull);
    expect(extra!.fecha, '14/11/25');
    expect(extra.texto, contains('Pronosticando'));
    expect(extra.texto, isNot(contains('cualquiera')));
  });

  test('si la página no trae el bloque devuelve null', () {
    final fuente = fuentesExtra.firstWhere((f) => f.clave == 'los_pasos');
    expect(parsearExtra(fuente, '<html><body>vacío</body></html>'), isNull);
  });

  test('extrae la imagen del número de la suerte', () {
    const html = '''
<div class="entry-content">
  <p>14/11/25</p>
  <img class="wp-post-image" src="https://bolitadivinanza.com/img/suerte.jpg" />
  <details><summary>Número 45 · la suerte te acompaña</summary></details>
</div>
''';
    final fuente =
        fuentesExtra.firstWhere((f) => f.clave == 'numeros_suerte');
    final extra = parsearExtra(fuente, html);

    expect(extra, isNotNull);
    expect(extra!.fecha, '14/11/25');
    expect(extra.imagenUrl, 'https://bolitadivinanza.com/img/suerte.jpg');
    expect(extra.texto, contains('la suerte'));
  });
}
