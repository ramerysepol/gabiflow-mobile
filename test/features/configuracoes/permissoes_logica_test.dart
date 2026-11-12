import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/configuracoes/domain/grupos_permissoes.dart';
import 'package:gabiflow_mobile/features/configuracoes/domain/permissoes_logica.dart';
import 'package:gabiflow_mobile/features/configuracoes/domain/permissoes_tipos.dart';

void main() {
  const demandas = GrupoPermissoes('Demandas', [
    ItemPermissao('demands:list', 'Listar'),
    ItemPermissao('demands:edit', 'Editar'),
  ]);

  test('grupos espelham a web: 23 grupos, 114 permissões sem repetição', () {
    expect(gruposPermissoes.length, 23);
    final ids = [for (final g in gruposPermissoes) ...g.itens.map((i) => i.id)];
    expect(ids.length, 114);
    expect(ids.toSet().length, 114);
    expect(gruposPermissoes.first.nome, 'Dashboard');
    expect(
      rotuloDaPermissao(gruposPermissoes, 'users:edit'),
      'Editar Usuários',
    );
    expect(rotuloDaPermissao(gruposPermissoes, 'x:y'), 'x:y');
  });

  test('resumirGrupos conta ativas e estado', () {
    final r = resumirGrupos([demandas], {'demands:list', 'outra:coisa'});
    expect(r.single.ativas, 1);
    expect(r.single.estado, EstadoGrupo.algumas);
    expect(resumirGrupos([demandas], {}).single.estado, EstadoGrupo.nenhuma);
    expect(
      resumirGrupos([demandas], {'demands:list', 'demands:edit'}).single.estado,
      EstadoGrupo.todas,
    );
  });

  test('alternarGrupo liga/desliga sem perder chaves não exibidas', () {
    final ligado = alternarGrupo({'extra:nova'}, demandas, true);
    expect(ligado, {'extra:nova', 'demands:list', 'demands:edit'});
    final desligado = alternarGrupo(ligado, demandas, false);
    expect(desligado, {'extra:nova'});
  });

  test('diffPermissoes lista só o que mudou', () {
    final d = diffPermissoes({'a', 'b'}, {'b', 'c'});
    expect(d.adicionadas, ['c']);
    expect(d.removidas, ['a']);
    expect(d.total, 2);
    expect(diffPermissoes({'a'}, {'a'}).vazio, isTrue);
  });

  test('travaAutoBloqueio impede perder o acesso à tela de Segurança', () {
    expect(travaAutoBloqueio(novas: {'users:edit'}, doPapel: {}), isNotNull);
    expect(
      travaAutoBloqueio(
        novas: {'users:edit', 'settings:security'},
        doPapel: {},
      ),
      isNull,
    );
    expect(travaAutoBloqueio(novas: {'*'}, doPapel: {}), isNull);
  });

  test('lista vazia de personalizadas volta ao papel', () {
    const papel = {'users:edit', 'settings:security'};
    expect(
      travaAutoBloqueio(novas: {}, doPapel: papel, vazioUsaPapel: true),
      isNull,
    );
    expect(
      travaAutoBloqueio(novas: {}, doPapel: {}, vazioUsaPapel: true),
      isNotNull,
    );
  });

  test('papéis: rótulos da web', () {
    expect(papeisSistema.length, 6);
    expect(rotuloDoPapel('gestor'), 'Gestor/Parlamentar');
    expect(rotuloDoPapel('desconhecido'), 'desconhecido');
  });
}
