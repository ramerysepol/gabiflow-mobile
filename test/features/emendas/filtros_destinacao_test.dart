import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/emendas/domain/filtros_destinacao.dart';

void main() {
  test('toQuery só leva o que foi preenchido', () {
    final q = const FiltrosDestinacao().toQuery();
    expect(q, {'page': 1, 'limit': 25, 'ordem': '-updatedAt'});
  });

  test('toQuery junta listas por vírgula e converte publica', () {
    final q = const FiltrosDestinacao(
      status: ['paga', 'empenhada'],
      area: ['saude'],
      esfera: 'federal',
      ano: 2026,
      municipioIbge: '2927408',
      responsavel: 'me',
      somentePublicas: true,
      busca: '  ambulância ',
    ).toQuery();
    expect(q['status'], 'paga,empenhada');
    expect(q['area'], 'saude');
    expect(q['esfera'], 'federal');
    expect(q['ano'], 2026);
    expect(q['municipioIbge'], '2927408');
    expect(q['responsavel'], 'me');
    expect(q['publica'], '1');
    expect(q['q'], 'ambulância');
  });

  test('ativos conta filtros do painel, não busca nem ordem', () {
    expect(const FiltrosDestinacao(busca: 'x', ordem: 'valor').ativos, 0);
    expect(
      const FiltrosDestinacao(
        status: ['paga'],
        ano: 2026,
        somentePublicas: true,
      ).ativos,
      3,
    );
  });

  test('alternarStatus liga e desliga e volta à página 1', () {
    var f = const FiltrosDestinacao(pagina: 3);
    f = f.alternarStatus('paga');
    expect(f.status, ['paga']);
    expect(f.pagina, 1);
    f = f.alternarStatus('paga');
    expect(f.status, isEmpty);
  });

  test('copyWith limpa campo anulável e limpos() mantém ordem', () {
    const f = FiltrosDestinacao(esfera: 'federal', ordem: 'valor');
    expect(f.copyWith(esfera: null).esfera, isNull);
    expect(f.copyWith(ano: 2025).esfera, 'federal');
    expect(f.limpos().esfera, isNull);
    expect(f.limpos().ordem, 'valor');
  });

  test('deQuery lê os links do Painel', () {
    final f = FiltrosDestinacao.deQuery({
      'status': 'paga,empenhada',
      'ano': '2026',
      'esfera': 'municipal',
      'municipioIbge': '2927408',
      'publica': '1',
      'q': 'quadra',
    });
    expect(f.status, ['paga', 'empenhada']);
    expect(f.ano, 2026);
    expect(f.esfera, 'municipal');
    expect(f.municipioIbge, '2927408');
    expect(f.somentePublicas, isTrue);
    expect(f.busca, 'quadra');
    expect(FiltrosDestinacao.deQuery(const {}).ativos, 0);
  });
}
