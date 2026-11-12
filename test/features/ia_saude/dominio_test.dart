import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/ia_saude/domain/adiamento_logica.dart';
import 'package:gabiflow_mobile/features/ia_saude/domain/alerta_ia.dart';
import 'package:gabiflow_mobile/features/ia_saude/domain/modo_alerta.dart';
import 'package:gabiflow_mobile/features/ia_saude/domain/numero_usd.dart';
import 'package:gabiflow_mobile/features/ia_saude/domain/saldo_ia.dart';
import 'package:gabiflow_mobile/features/ia_saude/domain/situacao_ia.dart';
import 'package:gabiflow_mobile/features/ia_saude/domain/textos_saude.dart';

import 'apoio/repo_falso.dart';

void main() {
  group('modelos tolerantes', () {
    test('visão completa ordena do mais grave ao menos e ignora lixo', () {
      final s = SaudeIa.deJson({
        'alertas': [
          {
            'origem': 'hub',
            'provedor': 'anthropic',
            'situacao': 'creditos_baixos',
          },
          {
            'origem': 'bot',
            'provedor': 'openai',
            'situacao': 'sem_creditos',
            'desde': '2026-11-04T10:00:00Z',
          },
          'lixo',
          {'situacao': 'ok'},
        ],
        'pior': 'sem_creditos',
      });
      expect(s.completa, isTrue);
      expect(s.alertas.map((a) => a.chave), ['bot:openai', 'hub:anthropic']);
      expect(s.pior, SituacaoIa.semCreditos);
    });

    test('só pior: não é completa', () {
      final s = SaudeIa.deJson({'pior': 'chave_invalida'});
      expect(s.completa, isFalse);
      expect(s.alertas, isEmpty);
      expect(s.pior, SituacaoIa.chaveInvalida);
    });

    test('campos nulos/ausentes/tipo errado não quebram', () {
      final a = AlertaIa.deJson({
        'origem': null,
        'provedor': 3,
        'situacao': 'algo_novo',
        'desde': 'xx',
        'mensagem': null,
        'modulosAfetados': 'x',
      });
      expect(a.situacao, SituacaoIa.desconhecido);
      expect(a.desde, isNull);
      expect(a.modulosAfetados, isEmpty);
      expect(SaudeIa.deJson({}).pior, SituacaoIa.ok);
    });

    test('saldo: números como texto e nulos', () {
      final c = ChaveSaldoIa.deJson({
        'origem': 'hub',
        'provedor': 'openai',
        'editavel': true,
        'saldoInformadoUsd': 10,
        'restanteEstimadoUsd': '2,5',
        'gastoEstimadoUsd': null,
      });
      expect(c.saldoInformadoUsd, 10);
      expect(c.restanteEstimadoUsd, 2.5);
      expect(c.fracaoRestante, closeTo(0.25, 1e-9));
      expect(ChaveSaldoIa.listaDeData('x'), isEmpty);
      expect(
        ChaveSaldoIa.listaDeData({
          'chaves': [
            {'origem': 'bot'},
          ],
        }).length,
        1,
      );
    });
  });

  group('modo do alerta', () {
    test('completo, simples e nenhum', () {
      expect(
        modoDoAlerta(SaudeIa.deJson({'alertas': <Object>[], 'pior': 'ok'})),
        ModoAlertaIa.nenhum,
      );
      expect(
        modoDoAlerta(
          SaudeIa.deJson({
            'alertas': [
              {
                'origem': 'bot',
                'provedor': 'openai',
                'situacao': 'sem_creditos',
              },
            ],
            'pior': 'sem_creditos',
          }),
        ),
        ModoAlertaIa.completo,
      );
      expect(
        modoDoAlerta(SaudeIa.deJson({'pior': 'sem_creditos'})),
        ModoAlertaIa.simples,
      );
      expect(
        modoDoAlerta(SaudeIa.deJson({'pior': 'chave_invalida'})),
        ModoAlertaIa.simples,
      );
      expect(
        modoDoAlerta(SaudeIa.deJson({'pior': 'creditos_baixos'})),
        ModoAlertaIa.nenhum,
      );
    });
  });

  group('adiamento', () {
    final t0 = DateTime(2026, 11, 11, 10);
    test('duração: 30 min se crítico, 4 h se não', () {
      expect(duracaoDoAdiamento([alertaTeste()]), const Duration(minutes: 30));
      expect(
        duracaoDoAdiamento([alertaTeste(situacao: SituacaoIa.creditosBaixos)]),
        const Duration(hours: 4),
      );
      expect(
        duracaoDoAdiamento([
          alertaTeste(situacao: SituacaoIa.creditosBaixos),
          alertaTeste(origem: 'hub', situacao: SituacaoIa.chaveInvalida),
        ]),
        const Duration(minutes: 30),
      );
    });

    test('esconde até o prazo e volta depois', () {
      final alertas = [alertaTeste()];
      final ad = criarAdiamento(alertas, t0);
      expect(
        faixaAdiada(ad, alertas, t0.add(const Duration(minutes: 29))),
        isTrue,
      );
      expect(
        faixaAdiada(ad, alertas, t0.add(const Duration(minutes: 30))),
        isFalse,
      );
      expect(faixaAdiada(null, alertas, t0), isFalse);
    });

    test('volta na hora com alerta novo ou que piorou', () {
      final base = [alertaTeste(situacao: SituacaoIa.creditosBaixos)];
      final ad = criarAdiamento(base, t0);
      final depois = t0.add(const Duration(minutes: 5));
      expect(faixaAdiada(ad, base, depois), isTrue);
      expect(
        faixaAdiada(ad, [...base, alertaTeste(origem: 'hub')], depois),
        isFalse,
      );
      expect(
        faixaAdiada(ad, [
          alertaTeste(situacao: SituacaoIa.semCreditos),
        ], depois),
        isFalse,
      );
      // melhorar ou sumir um dos alertas não reabre
      final dois = [alertaTeste(), alertaTeste(origem: 'hub')];
      final ad2 = criarAdiamento(dois, t0);
      expect(faixaAdiada(ad2, [alertaTeste()], depois), isTrue);
    });
  });

  group('textos', () {
    test('título e detalhe', () {
      expect(tituloFaixa([alertaTeste()]), 'IA sem créditos');
      expect(
        tituloFaixa([alertaTeste(situacao: SituacaoIa.creditosBaixos)]),
        'Créditos de IA baixos',
      );
      expect(
        tituloFaixa([alertaTeste(), alertaTeste(origem: 'hub')]),
        '2 IAs com problema',
      );
      expect(
        detalheFaixa([alertaTeste()]),
        'Bot do WhatsApp (OpenAI) · desde 04/11',
      );
      expect(
        detalheFaixa([alertaTeste(origem: 'hub', provedor: 'anthropic')]),
        'Inteligência Artificial (Anthropic (Claude)) · desde 04/11',
      );
      expect(tituloSituacao(SituacaoIa.chaveInvalida), 'Chave recusada');
    });

    test('aguarde com Retry-After', () {
      expect(textoAguarde('42'), 'Aguarde 42 s para testar de novo.');
      expect(textoAguarde(null), contains('Aguarde'));
    });
  });

  group('números em dólar', () {
    test('vírgula, ponto e milhar', () {
      expect(lerValorUsd('12,5'), 12.5);
      expect(lerValorUsd('12.5'), 12.5);
      expect(lerValorUsd('1.234,56'), 1234.56);
      expect(lerValorUsd('1.234.567'), 1234567);
      expect(lerValorUsd(r'US$ 3,00'), 3);
      expect(lerValorUsd(''), isNull);
      expect(lerValorUsd('abc'), isNull);
      expect(lerValorUsd('-3'), isNull);
      expect(lerValorUsd('1,2,3'), isNull);
    });

    test('formatação', () {
      expect(formatarUsd(1234.5), r'US$ 1.234,50');
      expect(valorUsdParaCampo(12.5), '12,5');
      expect(valorUsdParaCampo(10), '10');
      expect(valorUsdParaCampo(null), '');
    });

    test('validação do formulário', () {
      expect(validarFormularioSaldo('', '').valido, isFalse);
      expect(validarFormularioSaldo('x', '').valido, isFalse);
      expect(validarFormularioSaldo('200000', '').valido, isFalse);
      expect(validarFormularioSaldo('10', 'x').valido, isFalse);
      expect(validarFormularioSaldo('10', '11').valido, isFalse);
      final ok = validarFormularioSaldo('10,5', '');
      expect(ok.valido, isTrue);
      expect(ok.saldo, 10.5);
      expect(ok.limite, isNull);
      expect(validarFormularioSaldo('10', '2,5').limite, 2.5);
    });
  });
}
