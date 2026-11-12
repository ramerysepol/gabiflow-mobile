import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/legislativo/data/models/sessao_model.dart';
import 'package:gabiflow_mobile/features/legislativo/domain/sessoes_logica.dart';

SessaoResumo _s(int id, String data, [String? hora]) =>
    SessaoResumo(id: id, tipo: 'deliberativa', data: data, hora: hora);

ItemBriefing _item({String posicao = 'neutro', String just = 'x'}) =>
    ItemBriefing(
      pautaItemId: 7,
      identificacao: 'PL 1/2026',
      resumo: 'r',
      posicao: posicao,
      justificativa: just,
    );

void main() {
  test(
    'agruparSessoes separa proximas (crescente) e passadas (recentes primeiro)',
    () {
      final g = agruparSessoes([
        _s(1, '2026-11-20'),
        _s(2, '2026-11-01'),
        _s(3, '2026-11-11', '10:00'),
        _s(4, '2026-10-15'),
        _s(5, '2026-11-11', '09:00'),
      ], '2026-11-11');
      expect(g.proximas.map((s) => s.id), [5, 3, 1]);
      expect(g.passadas.map((s) => s.id), [2, 4]);
    },
  );

  test('atalhosPeriodo', () {
    final a = atalhosPeriodo(DateTime(2026, 11, 11));
    expect(a[0].rotulo, 'Próximos 30 dias');
    expect(a[0].de, '2026-11-04');
    expect(a[0].ate, '2026-12-11');
    expect(a[1].de, '2026-11-01');
    expect(a[1].ate, '2026-11-30');
    expect(a[2].de, '2026-10-12');
    expect(a[2].ate, '2026-11-11');
  });

  test('dataSessaoLegivel', () {
    expect(
      dataSessaoLegivel('2026-11-11', '14:00'),
      'qua, 11/11/2026 às 14:00',
    );
    expect(dataSessaoLegivel('2026-11-09', null), 'seg, 09/11/2026');
    expect(dataSessaoLegivel('lixo', null), 'lixo');
  });

  test('filtrarPauta', () {
    const itens = [
      ItemPauta(id: 1, ordem: 1, identificacao: 'a', doParlamentar: true),
      ItemPauta(id: 2, ordem: 2, identificacao: 'b', deMonitorado: true),
      ItemPauta(id: 3, ordem: 3, identificacao: 'c'),
    ];
    expect(filtrarPauta(itens, FiltroPauta.todos), hasLength(3));
    expect(filtrarPauta(itens, FiltroPauta.parlamentar).single.id, 1);
    expect(filtrarPauta(itens, FiltroPauta.monitorados).single.id, 2);
  });

  test('posicoesPorItem so com briefing pronto', () {
    final pronto = Briefing(
      status: 'pronto',
      itens: [_item(posicao: 'favoravel')],
    );
    expect(posicoesPorItem(pronto), {7: 'favoravel'});
    expect(posicoesPorItem(const Briefing(status: 'gerando')), isEmpty);
    expect(posicoesPorItem(null), isEmpty);
  });

  test('diffEdicaoItem manda so o que mudou', () {
    final i = _item(posicao: 'neutro', just: 'x');
    expect(diffEdicaoItem(i, posicao: 'neutro', justificativa: ' x '), isNull);
    expect(diffEdicaoItem(i, posicao: 'contrario', justificativa: 'x'), {
      'pautaItemId': 7,
      'posicao': 'contrario',
    });
    expect(diffEdicaoItem(i, posicao: 'neutro', justificativa: ' novo '), {
      'pautaItemId': 7,
      'justificativa': 'novo',
    });
  });

  test('rotuloBotaoBriefing', () {
    expect(rotuloBotaoBriefing(null, gerando: false), 'Gerar briefing');
    expect(rotuloBotaoBriefing(null, gerando: true), 'Gerando com a IA…');
    expect(
      rotuloBotaoBriefing(const Briefing(status: 'pronto'), gerando: false),
      'Gerar novamente',
    );
    expect(
      rotuloBotaoBriefing(const Briefing(status: 'erro'), gerando: false),
      'Tentar de novo',
    );
  });

  test('resumoSincronizacao', () {
    expect(
      resumoSincronizacao(
        novas: 1,
        atualizadas: 2,
        tramitacoes: 1,
        votacoes: 3,
        alertas: 1,
      ),
      '1 nova · 2 atualizadas · 1 tramitação · 3 votações · 1 alerta',
    );
    expect(
      resumoSincronizacao(novas: 0, atualizadas: 0, tramitacoes: 0),
      '0 novas · 0 atualizadas · 0 tramitações',
    );
  });
}
