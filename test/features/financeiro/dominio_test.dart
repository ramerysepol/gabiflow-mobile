import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/financeiro/data/models/lancamento_models.dart';
import 'package:gabiflow_mobile/features/financeiro/data/models/saldo_models.dart';
import 'package:gabiflow_mobile/features/financeiro/domain/acoes_massa.dart';
import 'package:gabiflow_mobile/features/financeiro/domain/filtros_lancamentos.dart';
import 'package:gabiflow_mobile/features/financeiro/domain/form_lancamento.dart';
import 'package:gabiflow_mobile/features/financeiro/domain/formatos.dart';
import 'package:gabiflow_mobile/features/financeiro/domain/previa_teto.dart';
import 'package:gabiflow_mobile/features/financeiro/domain/rotas_financeiro.dart';
import 'package:gabiflow_mobile/features/financeiro/domain/semaforo.dart';
import 'package:gabiflow_mobile/features/financeiro/domain/status_logica.dart';
import 'package:gabiflow_mobile/features/financeiro/domain/vocabulario.dart';

SaldoRubrica _rubrica({
  double? teto,
  double gasto = 0,
  double previsto = 0,
  bool exigeComprovante = false,
  bool exigeFornecedor = false,
}) => SaldoRubrica(
  rubrica: RubricaInfo(
    id: 5,
    verbaId: 1,
    nome: 'Combustível',
    tipo: 'despesa',
    exigeComprovante: exigeComprovante,
    exigeFornecedor: exigeFornecedor,
  ),
  teto: teto,
  gasto: gasto,
  previsto: previsto,
  saldo: teto == null ? null : teto - gasto - previsto,
  percentual: 0,
  alerta: 'ok',
);

SaldoVerba _verba(
  List<SaldoRubrica> rubricas, {
  double valor = 1000,
  double gasto = 0,
}) => SaldoVerba(
  id: 1,
  nome: 'Verba de gabinete',
  tipo: 'verba_gabinete',
  periodicidade: 'mensal',
  competencia: '2026-11-01',
  valor: valor,
  gasto: gasto,
  previsto: 0,
  saldo: valor - gasto,
  percentual: 0,
  rubricas: rubricas,
);

LancamentoResumo _lanc({
  String tipo = 'despesa',
  String status = 'previsto',
  int id = 1,
}) => LancamentoResumo.fromJson({
  'id': id,
  'tipo': tipo,
  'status': status,
  'descricao': 'Teste',
  'valor': '10.50',
  'competencia': '2026-11-01',
  'rubrica': {'id': 5, 'nome': 'Combustível', 'exigeComprovante': true},
  'verba': {'id': 1, 'nome': 'Verba'},
  'origem': 'manual',
});

void main() {
  group('semáforo', () {
    test('estouro acima de 100, atenção a partir do alerta, ok abaixo', () {
      expect(nivelAlerta(100.1), 'estouro');
      expect(nivelAlerta(100), 'atencao');
      expect(nivelAlerta(80), 'atencao');
      expect(nivelAlerta(79.9), 'ok');
      expect(nivelAlerta(150, temLimite: false), 'ok');
      expect(nivelAlerta(60, alertaPercentual: 50), 'atencao');
    });

    test('barra: fração limitada e base cobre o estouro', () {
      expect(fracaoBarra(50, 100), 0.5);
      expect(fracaoBarra(150, 100), 1);
      expect(fracaoBarra(10, 0), 0);
      expect(baseDaBarra(100, 80, 40), 120);
      expect(baseDaBarra(null, 80, 0), 80);
    });
  });

  group('prévia de teto', () {
    test('cabe no teto: sem aviso', () {
      final r = _rubrica(teto: 500, gasto: 100);
      expect(preverTeto(tipo: 'despesa', valor: 300, saldoRubrica: r), isNull);
    });

    test('excede o teto da rubrica', () {
      final r = _rubrica(teto: 500, gasto: 300, previsto: 100);
      final d = preverTeto(tipo: 'despesa', valor: 200, saldoRubrica: r)!;
      expect(d.nivel, 'rubrica');
      expect(d.excedente, 100);
      expect(d.limite, 500);
      expect(d.acumulado, 400);
      expect(d.texto, contains('teto da rubrica "Combustível"'));
    });

    test('rubrica sem teto cai no valor mensal da verba', () {
      final r = _rubrica(gasto: 900);
      final v = _verba([r], gasto: 900);
      final d = preverTeto(
        tipo: 'despesa',
        valor: 200,
        saldoRubrica: r,
        saldoVerba: v,
      )!;
      expect(d.nivel, 'verba');
      expect(d.excedente, 100);
    });

    test('edição desconta o valor atual do acumulado', () {
      final r = _rubrica(teto: 500, gasto: 450);
      expect(
        preverTeto(tipo: 'despesa', valor: 500, saldoRubrica: r),
        isNotNull,
      );
      expect(
        preverTeto(
          tipo: 'despesa',
          valor: 500,
          saldoRubrica: r,
          valorAtual: 450,
        ),
        isNull,
      );
    });

    test('receita e valor vazio não verificam teto', () {
      final r = _rubrica(teto: 10, gasto: 10);
      expect(preverTeto(tipo: 'receita', valor: 99, saldoRubrica: r), isNull);
      expect(preverTeto(tipo: 'despesa', valor: null, saldoRubrica: r), isNull);
      expect(preverTeto(tipo: 'despesa', valor: 0, saldoRubrica: r), isNull);
    });

    test('DadosTeto.fromDetails lê o details do 409', () {
      final d = DadosTeto.fromDetails({
        'limite': '500.00',
        'acumulado': 400,
        'excedente': 100,
        'nivel': 'verba',
        'nome': 'Verba X',
      });
      expect(d.nivel, 'verba');
      expect(d.limite, 500);
      expect(d.texto, contains('valor mensal da verba "Verba X"'));
    });
  });

  group('status', () {
    test('transições por tipo', () {
      expect(statusAlcancaveis('despesa', 'previsto'), ['pago', 'cancelado']);
      expect(statusAlcancaveis('receita', 'previsto'), [
        'recebido',
        'cancelado',
      ]);
      expect(statusAlcancaveis('despesa', 'pago'), ['previsto', 'cancelado']);
      expect(statusAlcancaveis('despesa', 'cancelado'), ['previsto']);
      expect(statusAlcancaveis('estorno', 'pago'), ['cancelado']);
      expect(statusAlcancaveis('estorno', 'cancelado'), isEmpty);
    });

    test('comprovante pendente só para despesa paga em rubrica que exige', () {
      bool p(String tipo, String alvo, bool exige, int docs) =>
          comprovantePendente(
            tipo: tipo,
            statusAlvo: alvo,
            exigeComprovante: exige,
            qtdDocumentos: docs,
          );
      expect(p('despesa', 'pago', true, 0), isTrue);
      expect(p('despesa', 'pago', true, 1), isFalse);
      expect(p('despesa', 'previsto', true, 0), isFalse);
      expect(p('receita', 'recebido', true, 0), isFalse);
      expect(p('despesa', 'pago', false, 0), isFalse);
    });

    test('mês fechado', () {
      expect(mesFechado('fechada'), isTrue);
      expect(mesFechado('enviada'), isTrue);
      expect(mesFechado('aberta'), isFalse);
      expect(mesFechado(null), isFalse);
    });
  });

  group('filtros da lista', () {
    test('query só com o que está ligado', () {
      const f = FiltrosLancamentos(
        competencia: '2026-11',
        verba: 2,
        status: {'pago', 'previsto'},
        semComprovante: true,
        q: '  posto ',
      );
      final q = f.toQuery();
      expect(q['competencia'], '2026-11');
      expect(q['verba'], 2);
      expect(q['status'], 'pago,previsto');
      expect(q['semComprovante'], 1);
      expect(q['q'], 'posto');
      expect(q['page'], 1);
      expect(q['limit'], 25);
      expect(q.containsKey('rubrica'), isFalse);
      expect(q.containsKey('tipo'), isFalse);
    });

    test('exportação não leva paginação', () {
      final q = const FiltrosLancamentos(
        competencia: '2026-11',
      ).toQuery(paginar: false);
      expect(q.containsKey('page'), isFalse);
      expect(q.containsKey('limit'), isFalse);
    });

    test('mudar filtro volta à página 1; mudar página não', () {
      final f = const FiltrosLancamentos(page: 3).copiar(tipo: 'despesa');
      expect(f.page, 1);
      expect(const FiltrosLancamentos(page: 3).copiar(page: 4).page, 4);
    });

    test('período limpa competência e vice-versa', () {
      final p = const FiltrosLancamentos(
        competencia: '2026-11',
      ).comPeriodo('2026-01', '2026-03');
      expect(p.competencia, isNull);
      expect(p.porPeriodo, isTrue);
      final c = p.comCompetencia('2026-05');
      expect(c.de, isNull);
      expect(c.competencia, '2026-05');
    });

    test('contagem de ativos e igualdade por conteúdo', () {
      const f = FiltrosLancamentos(
        competencia: '2026-11',
        status: {'pago'},
        semComprovante: true,
      );
      expect(f.ativos, 3);
      expect(f.limpos().ativos, 0);
      expect(
        const FiltrosLancamentos(competencia: '2026-11') ==
            const FiltrosLancamentos(competencia: '2026-11'),
        isTrue,
      );
    });

    test('filtrosDaQuery lê a rota e ignora lixo', () {
      final f = filtrosDaQuery({
        'competencia': '2026-10',
        'verba': '3',
        'rubrica': '9',
        'status': 'pago,xx,previsto',
        'tipo': 'receita',
        'origem': 'inexistente',
        'semComprovante': '1',
      });
      expect(f.competencia, '2026-10');
      expect(f.verba, 3);
      expect(f.rubrica, 9);
      expect(f.status, {'pago', 'previsto'});
      expect(f.tipo, 'receita');
      expect(f.origem, isNull);
      expect(f.semComprovante, isTrue);
      expect(filtrosDaQuery({}).competencia, isNotNull);
      expect(filtrosDaQuery({'de': '2026-01'}).competencia, isNull);
    });
  });

  group('formulário', () {
    const base = FormLancamento(
      rubricaId: 5,
      descricao: '  Gasolina ',
      valor: 120.5,
      competencia: '2026-11',
      vencimento: '2026-11-20',
      observacoes: '   ',
    );

    test('payload de criação', () {
      final p = montarPayload(base);
      expect(p['tipo'], 'despesa');
      expect(p['status'], 'previsto');
      expect(p['descricao'], 'Gasolina');
      expect(p['valor'], 120.5);
      expect(p['competencia'], '2026-11');
      expect(p['observacoes'], isNull);
      expect(p['recorrencia'], isNull);
      expect(p.containsKey('forcar'), isFalse);
      expect(montarPayload(base, forcar: true)['forcar'], isTrue);
    });

    test('payload de edição não leva tipo, status nem fornecedorNovo', () {
      final f = base.copiar(
        fornecedorNovo: const FornecedorNovo(
          nome: 'Posto X',
          documento: '12345678000199',
        ),
      );
      final p = montarPayload(f, edicao: true);
      expect(p.containsKey('tipo'), isFalse);
      expect(p.containsKey('status'), isFalse);
      expect(p.containsKey('fornecedorNovo'), isFalse);
      final c = montarPayload(f);
      expect((c['fornecedorNovo'] as Map)['documento'], '12345678000199');
    });

    test('recorrência vira RRULE e só leva data final se repete', () {
      final f = base.copiar(
        recorrencia: 'mensal',
        recorrenciaFim: '2027-01-01',
      );
      final p = montarPayload(f);
      expect(p['recorrencia'], 'FREQ=MONTHLY;INTERVAL=1');
      expect(p['recorrenciaFim'], '2027-01-01');
      expect(
        montarPayload(
          base.copiar(recorrenciaFim: '2027-01-01'),
        )['recorrenciaFim'],
        isNull,
      );
      expect(tipoDeRrule('RRULE:FREQ=WEEKLY;INTERVAL=1'), 'semanal');
      expect(tipoDeRrule(null), 'nenhuma');
    });

    test('derivar: validade, prévia de teto e comprovante pendente', () {
      final r = _rubrica(
        teto: 100,
        gasto: 90,
        exigeComprovante: true,
        exigeFornecedor: true,
      );
      final verbas = [
        _verba([r]),
      ];
      final pago = base.copiar(status: 'pago', valor: 50);
      final d = derivar(form: pago, temArquivo: false, verbas: verbas);
      expect(d.valido, isTrue);
      expect(d.previaTeto, isNotNull);
      expect(d.comprovantePendente, isTrue);
      expect(d.exigeFornecedor, isTrue);
      expect(
        derivar(
          form: pago,
          temArquivo: true,
          verbas: verbas,
        ).comprovantePendente,
        isFalse,
      );
      expect(
        derivar(
          form: base.copiar(descricao: ''),
          temArquivo: false,
          verbas: verbas,
        ).valido,
        isFalse,
      );
      expect(
        derivar(
          form: base.copiar(rubricaId: null),
          temArquivo: false,
          verbas: verbas,
        ).valido,
        isFalse,
      );
    });

    test('temFornecedor considera cadastro novo com nome', () {
      expect(base.temFornecedor, isFalse);
      expect(base.copiar(fornecedorId: 3).temFornecedor, isTrue);
      expect(
        base
            .copiar(fornecedorNovo: const FornecedorNovo(nome: ' '))
            .temFornecedor,
        isFalse,
      );
      expect(
        base
            .copiar(fornecedorNovo: const FornecedorNovo(nome: 'A'))
            .temFornecedor,
        isTrue,
      );
    });
  });

  group('ações em massa', () {
    final lista = [
      _lanc(id: 1),
      _lanc(id: 2, status: 'pago'),
      _lanc(id: 3, status: 'cancelado'),
      _lanc(id: 4, tipo: 'receita'),
    ];

    test('pagar só previstos; cancelar só os não cancelados', () {
      expect(alvosAcaoMassa(AcaoMassa.pagar, lista).map((l) => l.id), [1, 4]);
      expect(alvosAcaoMassa(AcaoMassa.cancelar, lista).map((l) => l.id), [
        1,
        2,
        4,
      ]);
    });

    test('status aplicado respeita o tipo', () {
      expect(statusDaAcaoMassa(AcaoMassa.pagar, lista[0]).status, 'pago');
      expect(statusDaAcaoMassa(AcaoMassa.pagar, lista[3]).status, 'recebido');
      final c = statusDaAcaoMassa(AcaoMassa.cancelar, lista[0]);
      expect(c.status, 'cancelado');
      expect(c.motivo, isNotNull);
    });
  });

  group('formatos', () {
    test('datas em texto', () {
      expect(dataBr('2026-11-05'), '05/11/2026');
      expect(dataBr('2026-11-05T00:00:00.000Z'), '05/11/2026');
      expect(dataBr(null), '-');
      expect(dataCurta('2026-11-05'), '05/11');
    });

    test('dias até o vencimento', () {
      final hoje = DateTime(2026, 11, 10, 15);
      expect(diasAteVencimento('2026-11-10', hoje), 0);
      expect(diasAteVencimento('2026-11-15', hoje), 5);
      expect(diasAteVencimento('2026-11-07', hoje), -3);
      expect(diasAteVencimento(null, hoje), isNull);
      expect(textoDias(-3), 'atrasado 3 d');
      expect(textoDias(0), 'vence hoje');
      expect(textoDias(5), '5 dias');
      expect(textoDias(null), 'sem data');
    });

    test('valor digitado em centavos e documento', () {
      expect(valorDeTexto('R\$ 12345'), 123.45);
      expect(valorDeTexto(''), isNull);
      expect(formatarDocumento('12345678000199'), '12.345.678/0001-99');
      expect(formatarDocumento('12345678901'), '123.456.789-01');
    });
  });

  group('modelos', () {
    test('saldo da verba com prestação fechada', () {
      final v = SaldoVerba.fromJson({
        'verba': {
          'id': 1,
          'nome': 'Cota',
          'tipo': 'cota_parlamentar',
          'periodicidade': 'mensal',
        },
        'competencia': '2026-11-01',
        'valor': 1000,
        'gasto': '300.00',
        'previsto': 100,
        'saldo': 600,
        'percentual': 40,
        'rubricas': [
          {
            'rubrica': {
              'id': 5,
              'verbaId': 1,
              'nome': 'Combustível',
              'tipo': 'despesa',
            },
            'teto': null,
            'gasto': 10,
            'previsto': 0,
            'saldo': null,
            'percentual': 0,
            'alerta': 'ok',
          },
        ],
        'prestacao': {'id': 9, 'status': 'fechada'},
      });
      expect(v.gasto, 300);
      expect(v.fechada, isTrue);
      expect(v.rubricas.single.teto, isNull);
      expect(v.rubricas.single.saldo, isNull);
    });

    test('lançamento do resultado da lista', () {
      final r = ResultadoLancamentos.fromJson({
        'items': [
          {
            'id': 7,
            'tipo': 'despesa',
            'status': 'pago',
            'descricao': 'Posto',
            'valor': '99.90',
            'competencia': '2026-11-01',
            'rubrica': {
              'id': 5,
              'nome': 'Combustível',
              'exigeComprovante': true,
            },
            'verba': {'id': 1, 'nome': 'Cota'},
            'fornecedor': {'id': 3, 'nome': 'Posto X', 'documento': '123'},
            'vinculos': {
              'emenda': {'id': 4, 'objeto': 'Obra'},
              'demanda': null,
            },
            'qtdDocumentos': 0,
            'temComprovante': false,
          },
        ],
        'total': 51,
        'page': 1,
        'limit': 25,
        'totais': {
          'despesas': '99.90',
          'receitas': 0,
          'previsto': 0,
          'pago': '99.90',
        },
      });
      final l = r.items.single;
      expect(l.valor, 99.9);
      expect(l.competenciaMes, '2026-11');
      expect(l.fornecedorNome, 'Posto X');
      expect(l.emendaId, 4);
      expect(l.demandaId, isNull);
      expect(r.totalPaginas, 3);
      expect(r.totais.pago, 99.9);
    });
  });
}
