import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/financeiro/data/models/lancamento_models.dart';
import 'package:gabiflow_mobile/features/financeiro/data/models/orcamento_models.dart';
import 'package:gabiflow_mobile/features/financeiro/data/models/prestacao_models.dart';
import 'package:gabiflow_mobile/features/financeiro/domain/orcamento_logica.dart';
import 'package:gabiflow_mobile/features/financeiro/domain/prestacao_logica.dart';

LancamentoResumo _lanc({
  String tipo = 'despesa',
  String status = 'pago',
  bool exige = true,
  bool tem = false,
}) => LancamentoResumo.fromJson({
  'id': 1,
  'tipo': tipo,
  'status': status,
  'descricao': 'x',
  'valor': '10.00',
  'competencia': '2026-11-01',
  'rubrica': {'id': 2, 'nome': 'R', 'exigeComprovante': exige},
  'verba': {'id': 1, 'nome': 'V'},
  'temComprovante': tem,
});

void main() {
  group('Prestacao.fromJson', () {
    test('le totais, rubricas e pdf', () {
      final p = Prestacao.fromJson({
        'id': 7,
        'verba': {'id': 3, 'nome': 'Cota'},
        'competencia': '2026-10-01',
        'status': 'fechada',
        'totais': {
          'despesas': '1500.50',
          'receitas': 0,
          'porRubrica': [
            {
              'rubricaId': 1,
              'nome': 'Combustivel',
              'valor': '900',
              'teto': '1000',
            },
            {'rubricaId': 2, 'nome': 'Outros', 'valor': 600, 'teto': null},
          ],
        },
        'qtdLancamentos': 12,
        'qtdSemComprovante': 2,
        'fechadoPor': {'id': 1, 'nome': 'Ana'},
        'fechadoEm': '2026-11-03T10:00:00Z',
        'urlPdf': '/api/x',
      });
      expect(p.competenciaMes, '2026-10');
      expect(p.fechada, isTrue);
      expect(p.despesas, 1500.5);
      expect(p.porRubrica[0].teto, 1000);
      expect(p.porRubrica[1].teto, isNull);
      expect(p.fechadoPorNome, 'Ana');
      expect(p.temPdf, isTrue);
    });

    test('urlPdf nulo = sem pdf; aberta nao e fechada', () {
      final p = Prestacao.fromJson({
        'id': 1,
        'verba': {'id': 1, 'nome': 'V'},
        'competencia': '2026-10-01',
        'status': 'aberta',
        'totais': <String, dynamic>{},
      });
      expect(p.temPdf, isFalse);
      expect(p.fechada, isFalse);
      expect(p.porRubrica, isEmpty);
    });
  });

  group('prestacao_logica', () {
    test('mesesDoAno tem 12 meses', () {
      final m = mesesDoAno(2026);
      expect(m.length, 12);
      expect(m.first, '2026-01');
      expect(m.last, '2026-12');
    });

    test('anosDisponiveis ordena e remove repetidos', () {
      expect(anosDisponiveis(anoAtual: 2026, extras: [2024, 2026, 2025]), [
        2026,
        2025,
        2024,
      ]);
    });

    test('mesFuturo compara competencias', () {
      expect(mesFuturo('2026-12', '2026-11'), isTrue);
      expect(mesFuturo('2026-11', '2026-11'), isFalse);
      expect(mesFuturo('2026-01', '2026-11'), isFalse);
    });

    test('pendencias: so despesa ativa que exige comprovante e nao tem', () {
      final itens = [
        _lanc(), // pendente
        _lanc(tem: true),
        _lanc(exige: false),
        _lanc(tipo: 'receita'),
        _lanc(status: 'cancelado'),
        _lanc(status: 'previsto'), // previsto tambem conta como pendente
      ];
      expect(pendenciasDoFechamento(itens).length, 2);
      expect(qtdPrevistos(itens), 1);
    });

    test('motivo da reabertura exige 5 caracteres', () {
      expect(validarMotivoReabertura('abc'), isNotNull);
      expect(validarMotivoReabertura('   ab  '), isNotNull);
      expect(validarMotivoReabertura('nota atrasada'), isNull);
    });

    test('prestacaoDoMes encontra por verba e mes', () {
      final p = Prestacao.fromJson({
        'id': 1,
        'verba': {'id': 3, 'nome': 'V'},
        'competencia': '2026-10-01',
        'status': 'fechada',
        'totais': <String, dynamic>{},
      });
      expect(prestacaoDoMes([p], 3, '2026-10'), same(p));
      expect(prestacaoDoMes([p], 4, '2026-10'), isNull);
      expect(prestacaoDoMes([p], 3, '2026-09'), isNull);
      expect(mesesFechados([p]), 1);
    });
  });

  group('orcamento_logica', () {
    final linhas = [
      const LinhaOrcamento(
        rubricaId: 1,
        rubricaNome: 'A',
        verbaId: 1,
        verbaNome: 'V1',
        planejado: 1000,
        realizado: 500,
      ),
      const LinhaOrcamento(
        rubricaId: 2,
        rubricaNome: 'B',
        verbaId: 1,
        verbaNome: 'V1',
        planejado: 0,
        realizado: 200,
      ),
      const LinhaOrcamento(
        rubricaId: 3,
        rubricaNome: 'C',
        verbaId: 2,
        verbaNome: 'V2',
        planejado: 300,
        realizado: 400,
      ),
    ];

    test('percentual e nivel', () {
      expect(percentualOrcamento(50, 100), 50);
      expect(percentualOrcamento(50, 0), 0);
      expect(nivelOrcamento(79.9), 'ok');
      expect(nivelOrcamento(80), 'atencao');
      expect(nivelOrcamento(100), 'atencao');
      expect(nivelOrcamento(100.1), 'estouro');
    });

    test('lerValorDigitado entende formatos brasileiros', () {
      expect(lerValorDigitado('1.234,56'), 1234.56);
      expect(lerValorDigitado('R\$ 10'), 10);
      expect(lerValorDigitado('1234.5'), 1234.5);
      expect(lerValorDigitado('1.234'), 1234);
      expect(lerValorDigitado(''), 0);
      expect(lerValorDigitado('abc'), 0);
    });

    test('totais aplicam edicao so ao planejado', () {
      final t = totaisOrcamento(linhas, {2: 100});
      expect(t.planejado, 1400);
      expect(t.realizado, 1100);
    });

    test('agrupa por verba na ordem de chegada', () {
      final g = agruparPorVerba(linhas);
      expect(g.keys.toList(), ['V1', 'V2']);
      expect(g['V1']!.length, 2);
    });

    test('edicoesReais ignora valores iguais ao do servidor', () {
      expect(edicoesReais(linhas, {1: 1000, 2: 50}), {2: 50});
    });

    test('payload leva todas as linhas', () {
      expect(payloadOrcamento(linhas, {2: 80}), {1: 1000, 2: 80, 3: 300});
    });

    test('Orcamento.fromJson', () {
      final o = Orcamento.fromJson({
        'ano': 2026,
        'linhas': [
          {
            'rubrica': {'id': 4, 'nome': 'X', 'verbaId': 1, 'verbaNome': 'V'},
            'planejado': '120.5',
            'realizado': 10,
          },
        ],
      });
      expect(o.ano, 2026);
      expect(o.linhas.single.planejado, 120.5);
      expect(o.linhas.single.verbaNome, 'V');
    });

    test('anosOrcamento', () {
      expect(anosOrcamento(2026), [2027, 2026, 2025, 2024]);
    });
  });
}
