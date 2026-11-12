import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/legislativo/data/models/importacao_model.dart';
import 'package:gabiflow_mobile/features/legislativo/domain/proposicao_form.dart';

void main() {
  group('cadastro manual', () {
    test('valida tipo, numero, ano, ementa e link', () {
      expect(validarTipo('pl'), isNull);
      expect(validarTipo('P'), isNotNull);
      expect(validarTipo('PL1'), isNotNull);
      expect(validarNumero(' '), isNotNull);
      expect(validarAno('1899'), isNotNull);
      expect(validarAno('2026'), isNull);
      expect(validarEmenta('ab'), isNotNull);
      expect(validarUrlOpcional(''), isNull);
      expect(validarUrlOpcional('ftp://x.com'), isNotNull);
      expect(validarUrlOpcional('https://al.ba.gov.br/x'), isNull);
      expect(
        validarCadastroManual(
          tipo: 'PL',
          numero: '1',
          ano: '2026',
          ementa: 'Dispõe sobre',
        ),
        isNull,
      );
    });

    test('identificacao e corpo', () {
      expect(montarIdentificacao(' pl ', '12', '2025'), 'PL 12/2025');
      expect(montarIdentificacao('', '', '2025'), '');
      final c = montarCorpoManual(
        tipo: 'pl',
        numero: ' 12 ',
        ano: '2025',
        ementa: ' Ementa ',
        relacao: 'autor',
        autoria: '  ',
        dataApresentacao: '2025-03-01',
      );
      expect(c['tipo'], 'PL');
      expect(c['numero'], '12');
      expect(c['ano'], 2025);
      expect(c['autoria'], isNull);
      expect(c['situacao'], isNull);
      expect(c['dataApresentacao'], '2025-03-01');
    });
  });

  group('importacao', () {
    const dados = DadosImportacao(
      tipo: 'pl',
      numero: '5',
      ano: 2025,
      ementa: 'Ementa',
      tramitacoes: [
        TramitacaoImportada(data: '2025-01-02', descricao: 'Lida'),
        TramitacaoImportada(descricao: 'Sem data'),
        TramitacaoImportada(data: '2025-01-03', descricao: '  '),
      ],
    );

    test('conta tramitacoes sem data e valida', () {
      expect(tramitacoesSemData(dados.tramitacoes), 1);
      expect(validarDadosImportacao(dados), isNull);
      expect(validarUrlImportacao(''), isNotNull);
      expect(validarUrlImportacao('https://a.b/c'), isNull);
    });

    test('corpo da confirmacao descarta descricao vazia', () {
      final c = montarCorpoConfirmacao(
        url: 'https://a.b/c',
        dados: dados,
        relacao: 'coautor',
      );
      final d = c['dados'] as Map<String, dynamic>;
      expect(d['tipo'], 'PL');
      expect(c['relacao'], 'coautor');
      expect((d['tramitacoes'] as List).length, 2);
    });

    test('previa le jaExiste e dados nulos', () {
      final p = PreviaImportacao.fromJson({
        'url': 'u',
        'dados': null,
        'jaExiste': {'id': 9, 'identificacao': 'PL 1/2025'},
      });
      expect(p.dados, isNull);
      expect(p.jaExiste, isTrue);
      expect(p.jaExisteId, 9);
    });
  });
}
