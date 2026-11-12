import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/ideias/domain/lista_paginada.dart';

void main() {
  int k(int e) => e;
  test('primeira página menor que o limite já é o fim', () {
    expect(ListaPaginada<int>.primeira([1, 2], 3).fim, isTrue);
    expect(ListaPaginada<int>.primeira([1, 2, 3], 3).fim, isFalse);
  });

  test('anexa a página seguinte e avança o contador', () {
    final l = ListaPaginada<int>.primeira([1, 2, 3], 3).anexar([4, 5, 6], 3, k);
    expect(l.itens, [1, 2, 3, 4, 5, 6]);
    expect(l.proxima, 3);
    expect(l.fim, isFalse);
  });

  test('página repetida (servidor ignora page) encerra sem duplicar', () {
    final l = ListaPaginada<int>.primeira([1, 2, 3], 3).anexar([1, 2, 3], 3, k);
    expect(l.itens, [1, 2, 3]);
    expect(l.fim, isTrue);
  });

  test('última página curta encerra', () {
    final l = ListaPaginada<int>.primeira([1, 2, 3], 3).anexar([4], 3, k);
    expect(l.itens, [1, 2, 3, 4]);
    expect(l.fim, isTrue);
  });
}
