import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/demands/domain/acoes_massa.dart';

void main() {
  test('executa em sequência, reporta progresso e tolera falhas', () async {
    final chamadas = <int>[];
    final progresso = <String>[];
    final r = await executarEmMassa(
      ids: [1, 2, 3, 4],
      acao: (id) async {
        chamadas.add(id);
        if (id == 2 || id == 4) throw Exception('falhou $id');
      },
      aoProgresso: (f, t) => progresso.add('$f/$t'),
    );
    expect(chamadas, [1, 2, 3, 4]);
    expect(progresso, ['0/4', '1/4', '2/4', '3/4', '4/4']);
    expect(r.total, 4);
    expect(r.sucessos, 2);
    expect(r.falhas.map((f) => f.id), [2, 4]);
    expect(r.mensagem(), '2 concluídas, 2 com erro: #2, #4');
    expect(r.mensagem((id) => 'P$id'), '2 concluídas, 2 com erro: P2, P4');
  });

  test('sem falhas e ids duplicados', () async {
    var n = 0;
    final r = await executarEmMassa(ids: [5, 5, 6], acao: (_) async => n++);
    expect(n, 2);
    expect(r.temFalhas, isFalse);
    expect(r.mensagem(), '2 concluídas');
  });

  test('singular e lista vazia', () async {
    final r = await executarEmMassa(ids: [1], acao: (_) async {});
    expect(r.mensagem(), '1 concluída');
    final v = await executarEmMassa(ids: [], acao: (_) async {});
    expect(v.total, 0);
  });

  test('usa erroTexto injetado', () async {
    final r = await executarEmMassa(
      ids: [9],
      acao: (_) async => throw StateError('x'),
      erroTexto: (_) => 'Sem permissão',
    );
    expect(r.falhas.single.erro, 'Sem permissão');
  });
}
