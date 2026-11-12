import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/financeiro/data/models/cadastro_models.dart';
import 'package:gabiflow_mobile/features/financeiro/data/models/config_models.dart';
import 'package:gabiflow_mobile/features/financeiro/data/models/fornecedor_models.dart';
import 'package:gabiflow_mobile/features/financeiro/domain/config_logica.dart';
import 'package:gabiflow_mobile/features/financeiro/domain/form_lancamento.dart';
import 'package:gabiflow_mobile/features/financeiro/domain/fornecedor_logica.dart';
import 'package:gabiflow_mobile/features/financeiro/domain/nota_logica.dart';

Fornecedor _f(String nome, double total, {bool ativo = true}) => Fornecedor(
  id: nome.hashCode,
  nome: nome,
  tipo: 'pj',
  ativo: ativo,
  totalLancado12m: total,
);

void main() {
  group('fornecedor_logica', () {
    test('validacao', () {
      expect(validarFornecedor(const RascunhoFornecedor()), isNotNull);
      expect(
        validarFornecedor(const RascunhoFornecedor(nome: 'Posto Alfa')),
        isNull,
      );
      expect(
        validarFornecedor(
          const RascunhoFornecedor(nome: 'Posto', documento: '123'),
        ),
        isNotNull,
      );
      expect(
        validarFornecedor(
          const RascunhoFornecedor(nome: 'Posto', documento: '12345678000199'),
        ),
        isNull,
      );
      expect(
        validarFornecedor(
          const RascunhoFornecedor(nome: 'Posto', email: 'a@b'),
        ),
        isNotNull,
      );
      expect(
        validarFornecedor(
          const RascunhoFornecedor(nome: 'Posto', email: 'a@b.com'),
        ),
        isNull,
      );
      expect(
        validarFornecedor(const RascunhoFornecedor(nome: 'Posto', uf: 'B')),
        isNotNull,
      );
    });

    test('payload limpa vazios e so manda ativo na edicao', () {
      const r = RascunhoFornecedor(
        nome: '  Posto  ',
        uf: 'ba',
        email: '',
        ativo: false,
      );
      final novo = payloadFornecedor(r);
      expect(novo['nome'], 'Posto');
      expect(novo['uf'], 'BA');
      expect(novo['email'], isNull);
      expect(novo['documento'], isNull);
      expect(novo.containsKey('ativo'), isFalse);
      expect(payloadFornecedor(r, edicao: true)['ativo'], isFalse);
    });

    test('ordena por total e depois nome', () {
      final l = ordenarFornecedores([_f('B', 10), _f('A', 10), _f('C', 99)]);
      expect(l.map((e) => e.nome), ['C', 'A', 'B']);
      final porNome = ordenarFornecedores([
        _f('B', 99),
        _f('A', 1),
      ], porTotal: false);
      expect(porNome.first.nome, 'A');
    });

    test('mescla dados do CNPJ so onde esta vazio', () {
      const r = RascunhoFornecedor(nome: 'Meu nome', cidade: '');
      final m = mesclarDadosCnpj(
        r,
        nome: 'Razao',
        cidade: 'Salvador',
        uf: 'BA',
      );
      expect(m.nome, 'Meu nome');
      expect(m.cidade, 'Salvador');
      expect(m.uf, 'BA');
      expect(m.tipo, 'pj');
    });

    test('Fornecedor.fromJson', () {
      final f = Fornecedor.fromJson({
        'id': 1,
        'nome': 'X',
        'tipo': 'pj',
        'ativo': false,
        'totalLancado12m': '250.75',
        'cidade': 'Salvador',
        'uf': 'BA',
      });
      expect(f.ativo, isFalse);
      expect(f.totalLancado12m, 250.75);
      expect(f.local, 'Salvador/BA');
    });
  });

  group('config', () {
    test('card CEAP so para esfera federal', () {
      expect(mostrarCardCeap(null), isFalse);
      expect(
        mostrarCardCeap(const FinanceiroConfig(esfera: 'estadual')),
        isFalse,
      );
      expect(
        mostrarCardCeap(const FinanceiroConfig(esfera: 'federal')),
        isTrue,
      );
    });

    test('payloadConfig limita dia/alerta e anula textos vazios', () {
      final p = payloadConfig(
        const FinanceiroConfig(
          esfera: 'federal',
          ceapIdDeputado: 204,
          diaFechamento: 40,
          alertaPercentual: 0,
          cabecalhoPrestacao: '   ',
          rodapePrestacao: ' ok ',
        ),
      );
      expect(p['diaFechamento'], 28);
      expect(p['alertaPercentual'], 1);
      expect(p['cabecalhoPrestacao'], isNull);
      expect(p['rodapePrestacao'], 'ok');
      expect(p['ceapIdDeputado'], 204);
    });

    test('igualdade ignora texto nulo x vazio', () {
      expect(
        const FinanceiroConfig(cabecalhoPrestacao: null) ==
            const FinanceiroConfig(cabecalhoPrestacao: ''),
        isTrue,
      );
      expect(
        const FinanceiroConfig(diaFechamento: 5) ==
            const FinanceiroConfig(diaFechamento: 6),
        isFalse,
      );
    });

    test('copiar permite limpar a esfera', () {
      final c = const FinanceiroConfig(esfera: 'federal').copiar(esfera: null);
      expect(c.esfera, isNull);
    });

    test('rubrica: validacao e payload', () {
      expect(validarRubrica(const RascunhoRubrica()), isNotNull);
      expect(
        validarRubrica(const RascunhoRubrica(nome: 'Combustível')),
        isNull,
      );
      expect(
        validarRubrica(
          const RascunhoRubrica(nome: 'Comb', tetoPercentual: '120'),
        ),
        isNotNull,
      );
      expect(
        validarRubrica(
          const RascunhoRubrica(nome: 'Comb', tetoPercentual: 'x'),
        ),
        isNotNull,
      );
      final p = payloadRubrica(
        const RascunhoRubrica(
          nome: ' Comb ',
          tetoValor: '1.500,00',
          tetoPercentual: '12,5',
          ordem: '3',
          exigeComprovante: true,
        ),
      );
      expect(p['nome'], 'Comb');
      expect(p['tetoValor'], 1500);
      expect(p['tetoPercentual'], 12.5);
      expect(p['ordem'], 3);
      expect(p['exigeComprovante'], isTrue);
      expect(
        payloadRubrica(const RascunhoRubrica(nome: 'Ab'))['tetoValor'],
        isNull,
      );
    });

    test('RubricaCadastro le tetos e regras', () {
      final r = RubricaCadastro.fromJson({
        'id': 1,
        'verbaId': 2,
        'nome': 'Comb',
        'tipo': 'despesa',
        'tetoValor': '500.00',
        'tetoPercentual': '10',
        'exigeComprovante': true,
        'exigeFornecedor': false,
        'ordem': 2,
      });
      expect(r.tetoValor, 500);
      expect(r.tetoPercentual, 10);
      expect(r.exigeComprovante, isTrue);
      expect(resumoTeto(r, (v) => 'R\$${v.toInt()}'), 'R\$500 · 10% da verba');
      final sem = RubricaCadastro.fromJson({'id': 2, 'nome': 'X'});
      expect(resumoTeto(sem, (v) => '$v'), isNull);
    });

    test('rascunho de nova rubrica herda exigir comprovante da config', () {
      expect(
        RascunhoRubrica.nova(const FinanceiroConfig()).exigeComprovante,
        isTrue,
      );
      expect(
        RascunhoRubrica.nova(
          const FinanceiroConfig(exigirComprovantePadrao: false),
        ).exigeComprovante,
        isFalse,
      );
    });

    test('importacao: resumo e historico', () {
      final r = ResultadoImportacaoCeap.fromJson({
        'id': 1,
        'iniciadoEm': '2026-11-02T10:00:00Z',
        'registrosLidos': 40,
        'criados': 30,
        'conciliados': 8,
        'semRubrica': 2,
        'existentes': 2,
      });
      expect(
        resumoImportacao(r),
        '40 lidos · 30 novos · 8 conciliados · 2 sem rubrica',
      );
    });

    test('busca de deputado le campos', () {
      final d = DeputadoCamara.fromJson({
        'id': 9,
        'nome': 'Maria',
        'siglaPartido': 'XX',
        'siglaUf': 'BA',
      });
      expect(d.partido, 'XX');
      expect(d.uf, 'BA');
      expect(d.urlFoto, isNull);
    });
  });

  group('nota (Preencher com a nota)', () {
    const sugestao = SugestaoNota(
      descricao: 'Combustível',
      valor: 150.5,
      data: '2026-10-28',
      fornecedorNome: 'Posto Alfa',
      documento: '12345678000199',
      numeroDocumento: 'NF 123',
      confianca: 'alta',
    );

    test('aplica nos campos vazios e cria fornecedor novo', () {
      final f = aplicarSugestaoNota(
        const FormLancamento(competencia: '2026-11'),
        sugestao,
      );
      expect(f.descricao, 'Combustível');
      expect(f.valor, 150.5);
      expect(f.vencimento, '2026-10-28');
      expect(f.competencia, '2026-10');
      expect(f.documentoFiscal, 'NF 123');
      expect(f.fornecedorNovo?.nome, 'Posto Alfa');
      expect(f.fornecedorNovo?.tipo, 'pj');
      expect(f.fornecedorNovo?.documento, '12345678000199');
    });

    test('nao sobrescreve o que ja foi digitado', () {
      const base = FormLancamento(
        competencia: '2026-11',
        descricao: 'Minha descrição',
        valor: 99,
        vencimento: '2026-11-10',
        documentoFiscal: 'X',
        fornecedorId: 5,
      );
      final f = aplicarSugestaoNota(base, sugestao);
      expect(f.descricao, 'Minha descrição');
      expect(f.valor, 99);
      expect(f.vencimento, '2026-11-10');
      expect(f.documentoFiscal, 'X');
      expect(f.fornecedorNovo, isNull);
    });

    test('CPF vira fornecedor pessoa fisica', () {
      final f = aplicarSugestaoNota(
        const FormLancamento(competencia: '2026-11'),
        const SugestaoNota(fornecedorNome: 'João', documento: '12345678901'),
      );
      expect(f.fornecedorNovo?.tipo, 'pf');
    });

    test('avisos quando a IA nao le o arquivo', () {
      final naoSuporta = ResultadoLeituraNota.fromJson({
        'suportado': false,
        'motivo': 'O provedor de IA configurado não lê imagens/PDF',
        'sugestao': null,
      });
      expect(avisoSemSugestao(naoSuporta), contains('não lê imagens'));
      expect(
        avisoSemSugestao(const ResultadoLeituraNota(suportado: false)),
        contains('não pode ser lido'),
      );
      expect(
        avisoSemSugestao(const ResultadoLeituraNota(suportado: true)),
        contains('não encontrou'),
      );
      expect(
        avisoSemSugestao(
          const ResultadoLeituraNota(suportado: true, sugestao: sugestao),
        ),
        isNull,
      );
    });

    test('ResultadoLeituraNota.fromJson com sugestao', () {
      final r = ResultadoLeituraNota.fromJson({
        'suportado': true,
        'sugestao': {'descricao': 'X', 'valor': 10, 'confianca': 'baixa'},
      });
      expect(r.sugestao?.valor, 10);
      expect(r.sugestao?.confianca, 'baixa');
    });
  });
}
