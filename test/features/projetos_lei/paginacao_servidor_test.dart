import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/ideias/domain/lista_paginada.dart';
import 'package:gabiflow_mobile/features/projetos_lei/domain/paginacao_servidor.dart';

void main() {
  test('lê pagination; servidor antigo (sem bloco) = nulo', () {
    final p = PaginacaoServidor.fromBody({
      'pagination': {'total': 230, 'hasMore': true},
    });
    expect(p!.total, 230);
    expect(p.temMais, isTrue);
    expect(PaginacaoServidor.fromBody({'data': <int>[]}), isNull);
    expect(PaginacaoServidor.fromBody('x'), isNull);
  });

  test('primeira página: hasMore manda mesmo com página curta', () {
    final l = primeiraPaginaProjetos(
      [1, 2],
      const PaginacaoServidor(total: 9, temMais: true),
      100,
    );
    expect(l.fim, isFalse);
    expect(primeiraPaginaProjetos<int>([1, 2], null, 100).fim, isTrue);
  });

  test('anexar: para quando hasMore é falso ou total foi atingido', () {
    const atual = ListaPaginada<int>([1, 2]);
    final a = anexarPaginaProjetos(
      atual,
      [3],
      const PaginacaoServidor(total: 5, temMais: true),
      2,
      (e) => e,
    );
    expect(a.itens, [1, 2, 3]);
    expect(a.fim, isFalse);
    final b = anexarPaginaProjetos(
      a,
      [4, 5],
      const PaginacaoServidor(total: 5, temMais: true),
      2,
      (e) => e,
    );
    expect(b.fim, isTrue);
    final c = anexarPaginaProjetos(
      atual,
      [3],
      const PaginacaoServidor(total: 9, temMais: false),
      2,
      (e) => e,
    );
    expect(c.fim, isTrue);
  });

  test('anexar sem paginação mantém a detecção antiga', () {
    const atual = ListaPaginada<int>([1, 2]);
    expect(anexarPaginaProjetos(atual, [1, 2], null, 2, (e) => e).fim, isTrue);
  });
}
