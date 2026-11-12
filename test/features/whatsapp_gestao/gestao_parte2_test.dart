import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/domain/aprendizado_logica.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/domain/departamento_logica.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/domain/integracoes_logica.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/domain/template_logica.dart';

void main() {
  group('departamentos', () {
    test('palavrasChave limpa vazios', () {
      expect(palavrasChave('a, b ,, c'), ['a', 'b', 'c']);
    });
    test('horarios ida e volta e validacao', () {
      final h = horariosDeJson(<String, dynamic>{
        '1': [
          {'start': '08:00', 'end': '12:00'},
        ],
        '2': <dynamic>[],
      });
      expect(h.keys, ['1']);
      expect(horariosParaJson(h)['1'], [
        {'start': '08:00', 'end': '12:00'},
      ]);
      expect(validarHorarios(h), isNull);
      expect(
        validarHorarios({
          '1': [const Turno('10:00', '09:00')],
        }),
        isNotNull,
      );
    });
    test('corpo tem os campos da web', () {
      final c = corpoDepartamento(
        nome: ' Suporte ',
        descricao: '',
        cor: '#fff',
        autoAtribuir: true,
        padrao: false,
        ia: false,
        noMenuBot: true,
        slaPrimeiraResposta: 15,
        slaResolucao: 60,
        palavras: 'x,y',
        horarios: horariosPadrao(),
      );
      expect(c['name'], 'Suporte');
      expect(c['icon'], isNull);
      expect(c['routing_keywords'], ['x', 'y']);
      expect((c['business_hours'] as Map).length, 5);
    });
    test('fromJson le membros e stats', () {
      final d = Departamento.fromJson({
        'id': 3,
        'name': 'A',
        'active': false,
        'total_agentes': '2',
        'members': [
          {'user_id': 5, 'name': 'Ana', 'is_supervisor': true},
        ],
      });
      expect(d.ativo, isFalse);
      expect(d.totalAgentes, 2);
      expect(d.membros.single.supervisor, isTrue);
      expect(d.membros.single.toJson(), {
        'user_id': 5,
        'is_supervisor': true,
        'is_available': true,
      });
    });
  });

  group('templates', () {
    test('variaveis e proxima variavel', () {
      expect(variaveisDoTexto('Oi {{2}} e {{1}} {{1}}'), ['{{1}}', '{{2}}']);
      expect(proximaVariavel('a {{1}} {{2}}'), '{{3}}');
    });
    test('validacao do rascunho', () {
      expect(const RascunhoTemplate().validarEtapa1(), isNotNull);
      expect(
        const RascunhoTemplate(nome: 'Ab', corpo: 'x').validarEtapa1(),
        isNotNull,
      );
      expect(
        const RascunhoTemplate(nome: 'ab_1', corpo: 'x').validarEtapa1(),
        isNull,
      );
      expect(sugerirNomeTemplate('Confirmação Ágil 2'), 'confirmacao_agil_2');
    });
    test('exemplos obrigatorios e corpo de envio', () {
      var r = const RascunhoTemplate(
        nome: 'n',
        corpo: 'Oi {{1}}',
        rodape: 'Obrigado',
        botoes: [
          BotaoTemplate(tipo: 'URL', texto: 'Ver', valor: 'https://a.com/x'),
        ],
      );
      expect(r.validarExemplos(), isNotNull);
      r = r.copiar(exemplos: {'{{1}}': 'Ana'});
      expect(r.validarExemplos(), isNull);
      final c = r.corpoEnvio();
      final comps = c['components'] as List;
      expect(comps.map((e) => e['type']), ['BODY', 'FOOTER', 'BUTTONS']);
      expect(comps.first['example'], {
        'body_text': [
          ['Ana'],
        ],
      });
    });
    test('limites de botoes', () {
      const u = BotaoTemplate(tipo: 'URL', texto: 'a', valor: 'https://a.com');
      expect(
        const RascunhoTemplate(botoes: [u, u, u]).validarBotoes(),
        isNotNull,
      );
      expect(
        const RascunhoTemplate(botoes: [BotaoTemplate()]).validarBotoes(),
        isNotNull,
      );
    });
    test('mime do cabecalho', () {
      expect(mimeCabecalho('IMAGE', 'a.JPG'), 'image/jpeg');
      expect(mimeCabecalho('IMAGE', 'a.gif'), isNull);
      expect(mimeCabecalho('DOCUMENT', 'x.pdf'), 'application/pdf');
    });
    test('lista e filtro', () {
      final t = TemplateMeta.fromJson({
        'id': 1,
        'nome': 'x',
        'meta_status': 'APPROVED',
        'meta_components': [
          {'type': 'BODY', 'text': 'corpo'},
        ],
      });
      expect(t.textoCorpo, 'corpo');
      expect(filtrarTemplates([t], 'PENDING'), isEmpty);
      expect(filtrarTemplates([t], null), hasLength(1));
    });
    test('analise de risco', () {
      final a = AnaliseRisco.fromJson({
        'requestedCategory': 'UTILITY',
        'predictedCategory': 'MARKETING',
        'riskScore': 72.4,
        'riskLevel': 'high',
        'approvalProbability': 30,
      });
      expect(a.serReclassificado, isTrue);
      expect(a.pontuacao, 72);
    });
  });

  group('aprendizado e integracoes', () {
    test('indicadores e niveis', () {
      final i = IndicadoresIa.fromData({
        'overview': {
          'feedback': {'total': 10, 'accepted': 7, 'acceptanceRate': 0.7},
          'botPerformance': {'transferRate': 0.2},
        },
      });
      expect(fracaoPercentual(i.taxaAceitacao), '70%');
      expect(nivelTaxa(i.taxaAceitacao), NivelQualidade.boa);
      expect(nivelTaxa(0.6, inverso: true), NivelQualidade.ruim);
      expect(nivelQualidade(0.5), NivelQualidade.media);
    });
    test('so lacunas', () {
      final l = [
        MelhoriaSugerida.fromJson({
          'id': 1,
          'type': 'knowledge_gap',
          'question': 'q',
        }),
        MelhoriaSugerida.fromJson({
          'id': 2,
          'type': 'stale',
          'description': 'd',
        }),
      ];
      expect(soLacunas(l).single.texto, 'q');
    });
    test('chave: validacao e normalizacao', () {
      expect(
        montarCorpoChave(
          nome: '',
          descricao: '',
          permissoes: {'a'},
          limitePorMin: 60,
        ).erro,
        isNotNull,
      );
      expect(
        montarCorpoChave(
          nome: 'x',
          descricao: '',
          permissoes: {},
          limitePorMin: 60,
        ).erro,
        isNotNull,
      );
      final ok = montarCorpoChave(
        nome: 'x',
        descricao: '',
        permissoes: {'send_message'},
        limitePorMin: 30,
      );
      expect(ok.corpo!['rateLimit'], 30);
      expect(ok.corpo!['description'], isNull);
      final k = ChaveApi.fromJson({
        'id': 1,
        'name': 'k',
        'apiKeyPrefix': 'sk_',
        'rateLimit': 10,
        'active': false,
      });
      expect(k.prefixo, 'sk_');
      expect(k.ativa, isFalse);
    });
    test('telefone', () {
      expect(formatarTelefoneNumero('5571999998888'), '+55 (71) 99999-8888');
    });
  });
}
