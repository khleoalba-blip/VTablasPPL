import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/data/scraper.dart';

const String _html = '''
<section data-history-month="2025-12">
  <ol class="lgh-rows" data-rows="2">
    <li class="lgh-row">
      <time dateTime="2025-12-31" class="lgh-row__date">Wednesday, December 31, 2025</time>
      <div class="lgh-row__nums">
        <ul class="lsp-balls" aria-label="Pick 3 Midday Wednesday, December 31, 2025 winning numbers">
          <li class="lcp-ball lsp-ball" data-ball="standard" aria-label="4"><span>4</span></li>
          <li class="lcp-ball lsp-ball" data-ball="standard" aria-label="0"><span>0</span></li>
          <li class="lcp-ball lsp-ball" data-ball="standard" aria-label="7"><span>7</span></li>
          <li class="lcp-ball lsp-ball" data-ball="fireball" data-special="true" aria-label="Fire Ball 3"><span>3</span></li>
        </ul>
      </div>
    </li>
    <li class="lgh-row">
      <time dateTime="2025-12-30" class="lgh-row__date">Tuesday, December 30, 2025</time>
      <div class="lgh-row__nums">
        <ul class="lsp-balls">
          <li class="lcp-ball lsp-ball" data-ball="standard" aria-label="9"><span>9</span></li>
          <li class="lcp-ball lsp-ball" data-ball="standard" aria-label="9"><span>9</span></li>
          <li class="lcp-ball lsp-ball" data-ball="standard" aria-label="2"><span>2</span></li>
          <li class="lcp-ball lsp-ball" data-ball="fireball" data-special="true" aria-label="Fire Ball 8"><span>8</span></li>
        </ul>
      </div>
    </li>
  </ol>
</section>
''';

void main() {
  group('ScraperLotteryCorner.parsear', () {
    final scraper = ScraperLotteryCorner();

    test('lee las dos filas del HTML', () {
      final sorteos = scraper.parsear(_html, 'FL', 'M');
      expect(sorteos.length, 2);
    });

    test('ignora la Fire Ball y respeta el orden de las bolas', () {
      final sorteos = scraper.parsear(_html, 'FL', 'M');
      expect(sorteos.first.numbers, '4-0-7');
      expect(sorteos.first.fijos, <String>['07', '70']);
      expect(sorteos[1].numbers, '9-9-2');
      expect(sorteos[1].fijos, <String>['92', '29']);
    });

    test('convierte la fecha a dd/MM/aa', () {
      final sorteos = scraper.parsear(_html, 'FL', 'M');
      expect(sorteos.first.date, '31/12/25');
      expect(sorteos[1].date, '30/12/25');
      expect(sorteos.first.fecha, DateTime(2025, 12, 31));
    });

    test('devuelve lista vacía si el HTML no tiene filas', () {
      expect(scraper.parsear('<html><body>sin datos</body></html>', 'FL', 'M'),
          isEmpty);
    });
  });
}
