import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/atrasos.dart';

void main() {
  test('mediana, percentiles y espera restante', () {
    final perfil = calcularPerfilAtraso(<int>[2, 4, 4, 6, 10], 7);

    expect(perfil.mediana, 4);
    expect(perfil.p80, 6);
    expect(perfil.p95, 10);
    expect(perfil.maximo, 10);
    // 4 de 5 saltos son <= 7
    expect(perfil.percentil, 80);
    // Los que superaron 7 tardaron 3 más (10 - 7)
    expect(perfil.restanteMediana, 3);
    expect(perfil.proximaSalida, 3);
    expect(perfil.fulminante, isTrue); // atraso 7 >= P80 (6)
    expect(perfil.vencido, isFalse);
  });

  test('sin historial no marca fulminante', () {
    final perfil = calcularPerfilAtraso(const <int>[], 12);
    expect(perfil.muestras, 0);
    expect(perfil.fulminante, isFalse);
    expect(perfil.proximaSalida, isNull);
    expect(perfil.estado, 'NORMAL');
  });

  test('atraso por encima del P95 queda vencido', () {
    final perfil = calcularPerfilAtraso(<int>[3, 5, 8, 12, 20], 25);
    expect(perfil.percentil, 100);
    expect(perfil.vencido, isTrue);
    expect(perfil.proximaSalida, 1);
    expect(perfil.estado, 'VENCIDO');
  });
}
