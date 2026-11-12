import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/demands/domain/busca_opcoes.dart';

class _Orgao {
  final int id;
  final String nome;
  final String? sigla;
  const _Orgao(this.id, this.nome, [this.sigla]);
}

const _orgaos = [
  _Orgao(1, 'Secretaria Municipal de Saúde', 'SMS'),
  _Orgao(2, 'Secretaria Municipal de Educação', 'SME'),
  _Orgao(3, 'Saúde da Família - Programa'),
  _Orgao(4, 'Companhia de Saneamento', 'COMPESA'),
  _Orgao(5, 'Defensoria Pública', 'DPE'),
  _Orgao(6, 'Hospital Municipal'),
];

CamposBusca _campos(_Orgao o) => CamposBusca(o.nome, o.sigla);
List<int> _ids(List<ResultadoBusca<_Orgao>> r) =>
    r.map((x) => x.item.id).toList();

void main() {
  group('normalizarTexto', () {
    test('remove acentos, caixa e espaços repetidos', () {
      expect(normalizarTexto('  Saúde   PÚBLICA '), 'saude publica');
      expect(normalizarTexto('Educação'), 'educacao');
    });
  });

  group('buscarOpcoes', () {
    test('termo vazio devolve ordem alfabética limitada', () {
      final r = buscarOpcoes(_orgaos, '', _campos, limite: 3);
      expect(_ids(r), [4, 5, 6]);
      expect(r[0].trechosNome, isEmpty);
    });

    test('ignora acento e caixa', () {
      expect(_ids(buscarOpcoes(_orgaos, 'SAUDE', _campos)), [3, 1]);
      expect(_ids(buscarOpcoes(_orgaos, 'educaçao', _campos)), [2]);
    });

    test('casa pela sigla e a coloca à frente', () {
      final r = buscarOpcoes(_orgaos, 'sms', _campos);
      expect(_ids(r), [1]);
      expect(r[0].pontuacao, 4);
      expect(r[0].trechosSigla, [(0, 3)]);
    });

    test('exige todas as palavras do termo', () {
      expect(_ids(buscarOpcoes(_orgaos, 'secretaria saude', _campos)), [1]);
      expect(
        _ids(buscarOpcoes(_orgaos, 'secretaria banana', _campos)),
        isEmpty,
      );
    });

    test('ranqueia exato > começa com > início de palavra > substring', () {
      const lista = [
        _Orgao(1, 'Xsaude'),
        _Orgao(2, 'Saúde'),
        _Orgao(3, 'Saúde Pública'),
        _Orgao(4, 'Casa da Saúde'),
      ];
      final r = buscarOpcoes(lista, 'saude', _campos);
      expect(_ids(r), [2, 3, 4, 1]);
      expect(r.map((x) => x.pontuacao).toList(), [4, 3, 2, 1]);
    });

    test('sem busca devolve TODOS (sem corte nos 12 primeiros)', () {
      final muitos = List.generate(30, (i) => _Orgao(i, 'Órgão $i'));
      expect(buscarOpcoes(muitos, '', _campos), hasLength(30));
      expect(buscarOpcoes(muitos, '   ', _campos), hasLength(30));
    });

    test('com busca também não esconde resultado por padrão', () {
      final muitos = List.generate(30, (i) => _Orgao(i, 'Órgão $i'));
      expect(buscarOpcoes(muitos, 'orgao', _campos), hasLength(30));
    });

    test('limite explícito ainda corta quando pedido', () {
      final muitos = List.generate(30, (i) => _Orgao(i, 'Órgão $i'));
      expect(buscarOpcoes(muitos, 'orgao', _campos, limite: 5), hasLength(5));
    });

    test('devolve trechos em índices do texto original (com acentos)', () {
      final r = buscarOpcoes(
        _orgaos,
        'saude',
        _campos,
      ).firstWhere((x) => x.item.id == 1);
      expect(r.trechosNome, [(24, 29)]);
      expect(segmentar(r.item.nome, r.trechosNome), const [
        Segmento('Secretaria Municipal de ', false),
        Segmento('Saúde', true),
      ]);
    });
  });

  group('existeExato', () {
    test('encontra por nome ou sigla sem acento/caixa', () {
      expect(
        existeExato(_orgaos, 'secretaria municipal de saude', _campos)?.id,
        1,
      );
      expect(existeExato(_orgaos, 'dpe', _campos)?.id, 5);
      expect(existeExato(_orgaos, 'secretaria', _campos), isNull);
      expect(existeExato(_orgaos, '', _campos), isNull);
    });
  });

  group('segmentar', () {
    test('mescla trechos sobrepostos e ignora vazios', () {
      expect(segmentar('abcdef', [(1, 3), (2, 4)]), const [
        Segmento('a', false),
        Segmento('bcd', true),
        Segmento('ef', false),
      ]);
      expect(segmentar('abc', []), const [Segmento('abc', false)]);
    });
  });

  group('listarComTopo', () {
    final lista = List.generate(
      20,
      (i) => _Orgao(i, 'Item ${i.toString().padLeft(2, '0')}'),
    );

    test('recém-cadastrado vai para o topo e nada some', () {
      final r = listarComTopo<_Orgao>(
        lista,
        _campos,
        topo: [lista[15]],
        chave: (o) => o.id,
      );
      expect(r.qtdTopo, 1);
      expect(r.itens, hasLength(20));
      expect(r.itens.first.id, 15);
      expect(r.itens.where((o) => o.id == 15), hasLength(1));
    });

    test('ignora itens do topo que não existem mais e repetidos', () {
      final r = listarComTopo<_Orgao>(
        lista,
        _campos,
        topo: [const _Orgao(99, 'Fantasma'), lista[3], lista[3]],
        chave: (o) => o.id,
      );
      expect(r.qtdTopo, 1);
      expect(r.itens.first.id, 3);
    });
  });

  group('agruparSemBusca', () {
    final lista = List.generate(
      30,
      (i) => _Orgao(i, 'Org ${i.toString().padLeft(2, '0')}'),
    );
    String chave(_Orgao o) => '${o.id}';

    test('novas, recentes e demais somam todos, sem repetir', () {
      final g = agruparSemBusca<_Orgao>(
        lista,
        _campos,
        chave,
        chavesNovas: ['25', '7'],
        chavesRecentes: ['7', '3', '999'],
      );
      expect(g.novas.map((o) => o.id), [25, 7]);
      expect(g.recentes.map((o) => o.id), [3]);
      expect(g.demais, hasLength(27));
      expect(
        g.novas.length + g.recentes.length + g.demais.length,
        lista.length,
      );
    });

    test('sem recentes nem novas, todos ficam em "demais"', () {
      final g = agruparSemBusca<_Orgao>(lista, _campos, chave);
      expect(g.demais, hasLength(30));
      expect(g.novas, isEmpty);
    });
  });
}
