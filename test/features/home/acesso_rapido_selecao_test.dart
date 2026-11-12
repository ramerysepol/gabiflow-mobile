import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/home/domain/acesso_rapido_selecao.dart';
import 'package:gabiflow_mobile/features/home/domain/acoes_rapidas_catalogo.dart';

List<String> _ids(List<String> perms, [Map<String, bool>? f]) =>
    secoesAcessoRapido(
      permissoesDoUsuario: perms,
      features: f,
    ).expand((s) => s.itens).map((a) => a.id).toList();

void main() {
  test('catalogo: acoes primeiro, ids unicos', () {
    expect(catalogoAcessoRapido.first.titulo, tituloSecaoAcoes);
    final todos = catalogoAcessoRapido.expand((s) => s.itens).map((a) => a.id);
    expect(todos.toSet().length, todos.length);
  });

  test('filtra por permissao e por flag de modulo', () {
    expect(_ids(const []), isEmpty);
    expect(_ids(const ['people:create']), ['acao_municipe']);
    expect(_ids(const ['schedule:create']), ['acao_evento']);
    expect(_ids(const ['schedule:create'], const {'events': false}), isEmpty);
    expect(_ids(const ['*']).contains('acao_destinacao'), isTrue);
  });

  test('padrao: so o que o usuario pode ver, ate 6', () {
    final s = secoesAcessoRapido(
      permissoesDoUsuario: const ['people:create', 'demands:create'],
      features: null,
    );
    expect(atalhosEfetivos(null, s).map((a) => a.id), [
      'acao_municipe',
      'acao_demanda',
    ]);
    final todos = secoesAcessoRapido(
      permissoesDoUsuario: const ['*'],
      features: null,
    );
    expect(atalhosEfetivos(null, todos).length, 5);
    final muitos = List.generate(8, (i) => 'x$i');
    expect(atalhosEfetivos(muitos, todos), isEmpty);
    expect(
      atalhosEfetivos([
        'municipes',
        'demandas',
        'agenda',
        'atendimento',
        'eleitoral',
        'emendas',
        'financas',
      ], todos).length,
      limiteAcessoRapido,
    );
  });

  test('item indisponivel some sem contar e e preservado ao salvar', () {
    final s = secoesAcessoRapido(
      permissoesDoUsuario: const ['people:list'],
      features: null,
    );
    const salvos = ['emendas', 'municipes', 'financas'];
    expect(atalhosEfetivos(salvos, s).map((a) => a.id), ['municipes']);
    final ocultos = idsOcultos(salvos, s);
    expect(ocultos, ['emendas', 'financas']);
    expect(comOcultos(['municipes'], ocultos), [
      'municipes',
      'emendas',
      'financas',
    ]);
  });

  test('adicionar respeita limite; remover; reordenar', () {
    var l = <String>[];
    for (final id in ['a', 'b', 'c', 'd', 'e', 'f', 'g']) {
      l = adicionarAtalho(l, id);
    }
    expect(l.length, 6);
    expect(atingiuLimite(l), isTrue);
    expect(adicionarAtalho(l, 'a'), l);
    expect(removerAtalho(l, 'c'), ['a', 'b', 'd', 'e', 'f']);
    expect(reordenarAtalhos(['a', 'b', 'c'], 0, 2), ['b', 'c', 'a']);
    expect(reordenarAtalhos(['a', 'b', 'c'], 2, 0), ['c', 'a', 'b']);
    expect(reordenarAtalhos(['a'], 5, 0), ['a']);
  });

  test('chave por gabinete e usuario', () {
    final a = chaveAcessoRapido(gabinete: 'Robson', usuarioId: 1);
    expect(a, chaveAcessoRapido(gabinete: 'robson', usuarioId: 1));
    expect(a, isNot(chaveAcessoRapido(gabinete: 'robson', usuarioId: 2)));
    expect(a, isNot(chaveAcessoRapido(gabinete: 'samuel', usuarioId: 1)));
  });

  test('leitura tolerante de valor salvo invalido', () {
    expect(lerIdsSalvos(null), isNull);
    expect(lerIdsSalvos('lixo{'), isNull);
    expect(lerIdsSalvos('{"a":1}'), isNull);
    expect(lerIdsSalvos(42), isNull);
    expect(lerIdsSalvos('["a",1,"a","",null,"b"]'), ['a', 'b']);
    expect(lerIdsSalvos('[]'), isEmpty);
    expect(lerIdsSalvos(codificarIds(['x', 'y'])), ['x', 'y']);
  });
}
