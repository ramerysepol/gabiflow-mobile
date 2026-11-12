import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/data/envelope_http.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/data/gestao_datasource.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/data/gestao_http.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/data/integracoes_datasource.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/data/models/campanha_models.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/data/models/estatisticas_models.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/data/models/gastos_models.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/domain/aprendizado_logica.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/domain/campanha_logica.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/domain/departamento_logica.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/domain/integracoes_logica.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/domain/logs_campanha_logica.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/domain/numeros_logica.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/domain/template_logica.dart';

class _FakeHttp implements GestaoHttp {
  _FakeHttp({this.aoGet, this.aoPost});
  final Map<String, dynamic> Function(String path)? aoGet;
  final Map<String, dynamic> Function(String path)? aoPost;
  final List<String> chamadas = [];

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? query,
    bool aceitaFalha = false,
  }) async {
    chamadas.add('GET $path');
    return aoGet!(path);
  }

  @override
  Future<Map<String, dynamic>> post(
    String path,
    Object? corpo, {
    bool aceitaFalha = false,
  }) async {
    chamadas.add('POST $path');
    return aoPost!(path);
  }

  @override
  Future<Map<String, dynamic>> patch(
    String path,
    Object corpo, {
    bool aceitaFalha = false,
  }) async {
    chamadas.add('PATCH $path $corpo');
    return {'success': true};
  }

  @override
  Future<Map<String, dynamic>> put(
    String path,
    Object corpo, {
    bool aceitaFalha = false,
  }) async => throw UnimplementedError();

  @override
  Future<Map<String, dynamic>> delete(
    String path, {
    Object? corpo,
    Map<String, dynamic>? query,
    bool aceitaFalha = false,
  }) async => throw UnimplementedError();
}

void main() {
  group('interpretarEnvelope (item 10)', () {
    test('4xx com {error} sem success vira erro com a mensagem', () {
      expect(
        () => interpretarEnvelope({'error': 'Sem permissão X'}, 403),
        throwsA(
          isA<GestaoErro>()
              .having((e) => e.mensagem, 'mensagem', 'Sem permissão X')
              .having((e) => e.status, 'status', 403),
        ),
      );
    });
    test('le message e mensagem', () {
      expect(
        () => interpretarEnvelope({'message': 'M1'}, 400),
        throwsA(isA<GestaoErro>().having((e) => e.mensagem, 'm', 'M1')),
      );
      expect(
        () => interpretarEnvelope({'mensagem': 'M2'}, 409),
        throwsA(isA<GestaoErro>().having((e) => e.mensagem, 'm', 'M2')),
      );
    });
    test('corpo nao JSON (HTML/lista) vira erro tratado', () {
      expect(
        () => interpretarEnvelope('<html>proxy</html>', 502),
        throwsA(isA<GestaoErro>()),
      );
      expect(
        () => interpretarEnvelope('<html>login</html>', 200),
        throwsA(isA<GestaoErro>()),
      );
      expect(() => interpretarEnvelope([1], 200), throwsA(isA<GestaoErro>()));
    });
    test('2xx com success true passa; aceitaFalha devolve success false', () {
      expect(interpretarEnvelope({'success': true}, 200)['success'], true);
      final f = interpretarEnvelope({'error': 'x'}, 400, aceitaFalha: true);
      expect(f['success'], false);
      expect(f['error'], 'x');
    });
  });

  group('aprendizado (itens 1 e 8)', () {
    test('cluster em camelCase', () {
      final c = ClusterPerguntas.fromJson({
        'id': 3,
        'representativeQuestion': 'Como pedir X?',
        'qaCount': 7,
        'avgQuality': 0.8,
      });
      expect(c.pergunta, 'Como pedir X?');
      expect(c.qa, 7);
      expect(c.qualidade, 0.8);
    });
    test('lacuna le evidence.question e evidence.occurrences', () {
      final m = MelhoriaSugerida.fromJson({
        'id': 1,
        'type': 'knowledge_gap',
        'description':
            'Pergunta frequente sem resposta (4x): "Qual o horário?"',
        'evidence': {'question': 'Qual o horário?', 'occurrences': 4},
      });
      expect(m.texto, 'Qual o horário?');
      expect(m.ocorrencias, 4);
    });
    test('evidence como texto JSON e sem evidence usa description', () {
      final a = MelhoriaSugerida.fromJson({
        'id': 2,
        'type': 'knowledge_gap',
        'description': 'd',
        'evidence': '{"question":"q","occurrences":"3"}',
      });
      expect(a.texto, 'q');
      expect(a.ocorrencias, 3);
      final b = MelhoriaSugerida.fromJson({
        'id': 3,
        'type': 'knowledge_gap',
        'description': 'só descrição',
      });
      expect(b.texto, 'só descrição');
      expect(b.ocorrencias, isNull);
    });
  });

  group('template (itens 6 e 7)', () {
    const base = RascunhoTemplate(
      nome: 'teste',
      formatoCabecalho: 'TEXT',
      textoCabecalho: 'Olá {{1}}',
      corpo: 'Seu protocolo {{1}} e {{2}}',
      exemplos: {'{{1}}': 'P1', '{{2}}': 'P2'},
      exemplosCabecalho: {'{{1}}': 'Maria'},
    );
    test('variaveis do cabecalho ficam separadas das do corpo', () {
      expect(base.variaveis, ['{{1}}', '{{2}}']);
      expect(base.variaveisCabecalho, ['{{1}}']);
    });
    test('corpoEnvio manda header_text e body_text separados', () {
      final comps = base.corpoEnvio()['components'] as List;
      final h = comps[0] as Map;
      final b = comps[1] as Map;
      expect(h['example'], {
        'header_text': ['Maria'],
      });
      expect(b['example'], {
        'body_text': [
          ['P1', 'P2'],
        ],
      });
    });
    test('exemplo do cabecalho e'
        'obrigatorio', () {
      final r = base.copiar(exemplosCabecalho: const {});
      expect(r.validarExemplos(), contains('cabeçalho'));
      expect(base.validarExemplos(), isNull);
    });
    test('cabecalho aceita no maximo {{1}}', () {
      final r = base.copiar(textoCabecalho: 'a {{1}} {{2}}');
      expect(r.validarEtapa1(), isNotNull);
    });
    test('URL do botao exige 10+ caracteres', () {
      final r = const RascunhoTemplate(
        nome: 'n',
        corpo: 'c',
        botoes: [BotaoTemplate(tipo: 'URL', texto: 'Abrir', valor: 'a.com.br')],
      );
      expect(r.validarEtapa1(), contains('URL'));
      expect(
        r
            .copiar(
              botoes: const [
                BotaoTemplate(
                  tipo: 'URL',
                  texto: 'Abrir',
                  valor: 'https://a.com',
                ),
              ],
            )
            .validarEtapa1(),
        isNull,
      );
    });
  });

  group('departamento (itens 4 e 12)', () {
    Map<String, dynamic> corpo(bool padrao, {bool? antes}) => corpoDepartamento(
      nome: 'A',
      descricao: '',
      cor: '#fff',
      autoAtribuir: false,
      padrao: padrao,
      padraoAnterior: antes,
      ia: false,
      noMenuBot: true,
      slaPrimeiraResposta: 15,
      slaResolucao: 60,
      palavras: '',
      horarios: const {},
    );
    test('criacao so envia is_default quando true', () {
      expect(corpo(false).containsKey('is_default'), false);
      expect(corpo(true)['is_default'], true);
    });
    test('edicao so envia is_default quando mudou', () {
      expect(corpo(false, antes: false).containsKey('is_default'), false);
      expect(corpo(true, antes: true).containsKey('is_default'), false);
      expect(corpo(true, antes: false)['is_default'], true);
      expect(corpo(false, antes: true)['is_default'], false);
    });
    test('aviso de reativar fala dos membros', () {
      expect(textoReativarDepartamento('Saúde'), contains('SEM os agentes'));
    });
  });

  test('PIN exige exatamente 6 digitos (item da passada propria)', () {
    expect(validarPin('123456'), isNull);
    expect(validarPin('1234567'), isNotNull);
    expect(validarPin('12345a'), isNotNull);
    expect(validarPin('12345'), isNotNull);
  });

  test('chaves so para admin (item 11)', () {
    expect(podeGerenciarChaves('admin'), true);
    expect(podeGerenciarChaves('gestor'), false);
    expect(podeGerenciarChaves(null), false);
  });

  test('gastos: botao habilitar so com needsEnabling', () {
    final sem = GastosMeta.fromEnvelope({
      'success': false,
      'error': 'falhou',
      'data': {'hasMetaCredentials': true},
    });
    expect(sem.podeTentarHabilitar, false);
    final com = GastosMeta.fromEnvelope({
      'success': false,
      'needsEnabling': true,
      'error': 'habilite',
      'data': {'hasMetaCredentials': true, 'analyticsEnabled': false},
    });
    expect(com.podeTentarHabilitar, true);
  });

  group('relatorio de uso', () {
    test('le o formato da pagina web', () {
      final r = RelatorioUso.fromData({
        'periodo': 30,
        'total_mensagens': 10,
        'mensagens_recebidas': 6,
        'mensagens_enviadas': 4,
        'conversas_unicas': 3,
        'contatos_unicos': 2,
        'tempo_resposta_medio_min': 5,
        'volume_diario': [
          {'data': '2026-11-01', 'recebidas': 2, 'enviadas': 1},
        ],
        'pico_por_hora': List.generate(24, (i) => i == 9 ? 5 : 0),
        'top_atendentes': [
          {'nome': 'Ana', 'total_conversas': 3, 'total_mensagens': 8},
        ],
        'sentimentos': {'positivo': 4, 'neutro': 1, 'negativo': 0},
        'status_conversas': [
          {'status': 'closed', 'total': 2},
        ],
      });
      expect(r.recebidas, 6);
      expect(r.tempoRespostaMin, 5);
      expect(r.diario.single.data, '2026-11-01');
      expect(r.horasPico[9], 5);
      expect(r.atendentes.single.nome, 'Ana');
      expect(r.sentimento['positivo'], 4);
    });
    test('tolera ausencia dos campos novos (formato antigo)', () {
      final r = RelatorioUso.fromData({
        'periodo': 7,
        'resumo': {'total_mensagens': 9, 'recebidas': 5, 'enviadas': 4},
        'diario': [
          {'dia': '2026-11-02', 'recebidas': 1, 'enviadas': 1},
        ],
      });
      expect(r.totalMensagens, 9);
      expect(r.recebidas, 5);
      expect(r.diario.length, 1);
      expect(r.horasPico.length, 24);
    });
  });

  group('logs da campanha (item 14)', () {
    LogEnvio log(int i) => LogEnvio(id: i, status: 'enviado', telefone: '$i');
    test('pagina somada e total', () {
      final e = aplicarPaginaLogs(
        atuais: [log(1), log(2)],
        recebidos: [log(3), log(4)],
        limite: 2,
        deslocamento: 2,
        total: 4,
      );
      expect(e.itens.length, 4);
      expect(e.completos, true);
    });
    test('servidor antigo que devolve tudo e ignora o limite', () {
      final e = aplicarPaginaLogs(
        atuais: const [],
        recebidos: [for (var i = 0; i < 250; i++) log(i)],
        limite: 100,
        deslocamento: 0,
      );
      expect(e.itens.length, 250);
      expect(e.completos, true);
    });
    test('pagina cheia sem total ainda tem mais', () {
      final e = aplicarPaginaLogs(
        atuais: const [],
        recebidos: [for (var i = 0; i < 100; i++) log(i)],
        limite: 100,
        deslocamento: 0,
      );
      expect(e.completos, false);
    });
    test('resumo sem logs: parse de logsTotal', () {
      final d = DetalheCampanha.fromData({
        'campaign': {'id': 1},
        'logs': <dynamic>[],
        'logs_total': 321,
        'stats': {'pendente': 1, 'erro': 2},
      });
      expect(d.logsTotal, 321);
      expect(d.contagemTotal, 3);
    });
    test('polling para sem progresso por 10 min', () {
      final t = DateTime(2026, 11, 11, 10);
      expect(
        campanhaSemProgresso(
          ultimaMudanca: t,
          agora: t.add(const Duration(minutes: 9)),
        ),
        false,
      );
      expect(
        campanhaSemProgresso(
          ultimaMudanca: t,
          agora: t.add(const Duration(minutes: 10)),
        ),
        true,
      );
    });
  });

  group('envio imediato (item 5)', () {
    test('se /process falha de forma definitiva, cancela a campanha', () async {
      final http = _FakeHttp(
        aoPost: (_) => throw const GestaoErro('Meta recusou', status: 400),
      );
      final ds = GestaoDataSource(http);
      await expectLater(
        ds.iniciarEnvio(7, const {}),
        throwsA(
          isA<GestaoErro>().having(
            (e) => e.mensagem,
            'mensagem',
            allOf(contains('Meta recusou'), contains('cancelada')),
          ),
        ),
      );
      expect(
        http.chamadas.any(
          (c) => c.startsWith('PATCH') && c.contains('cancelada'),
        ),
        true,
      );
    });
    test('timeout nao cancela (o envio pode ter comecado)', () async {
      final http = _FakeHttp(
        aoPost: (_) => throw DioException(
          requestOptions: RequestOptions(path: '/x'),
          type: DioExceptionType.receiveTimeout,
        ),
      );
      final ds = GestaoDataSource(http);
      await expectLater(
        ds.iniciarEnvio(7, const {}),
        throwsA(isA<DioException>()),
      );
      expect(http.chamadas.any((c) => c.startsWith('PATCH')), false);
    });
  });

  group('numeros Meta sem credencial (item 16)', () {
    test('404 vira lista vazia', () async {
      final ds = IntegracoesDataSource(
        _FakeHttp(
          aoGet: (_) => throw const GestaoErro(
            'Nenhuma credencial Meta ativa',
            status: 404,
          ),
        ),
      );
      expect(await ds.numerosMeta(), isEmpty);
    });
    test('outro erro continua erro', () async {
      final ds = IntegracoesDataSource(
        _FakeHttp(aoGet: (_) => throw const GestaoErro('x', status: 403)),
      );
      expect(ds.numerosMeta(), throwsA(isA<GestaoErro>()));
    });
  });
}
