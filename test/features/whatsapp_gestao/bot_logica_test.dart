import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/whatsapp_gestao/domain/bot_logica.dart';

Map<String, dynamic> _botCru() => {
  'id': 1,
  'ativo': true,
  'nome_bot': 'Gabi',
  'horario_inicio': '08:00:00',
  'horario_fim': '18:00:00',
  'dias_semana': '[1,2,3,4,5]',
  'responder_fora_horario': true,
  'auto_close_inactive_minutes': null,
  'campo_futuro': 'x',
};

Map<String, dynamic> _iaCru() => {
  'id': 7,
  'provider': 'openai',
  'model': 'gpt-5',
  'temperature': '0.70',
  'max_tokens': 1000,
  'contexto_mensagens': 5,
  'transfer_keywords': '["atendente","humano"]',
  'transfer_after_failures': 3,
  'transfer_message': 'Vou transferir',
  'system_prompt': 'Seja gentil',
  'apiKeyConfigured': true,
  'apiKeyMasked': 'sk-...',
  'novo_campo_ia': 1,
};

void main() {
  group('leitura', () {
    test('normaliza tipos do servidor', () {
      final v = lerValoresBot(_botCru(), _iaCru());
      expect(v['horario_inicio'], '08:00');
      expect(v['dias_semana'], [1, 2, 3, 4, 5]);
      expect(v['temperature'], 0.7);
      expect(v['transfer_keywords'], ['atendente', 'humano']);
      expect(v['auto_close_inactive_minutes'], isNull);
    });

    test('campos desconhecidos sao identificados e preservados', () {
      expect(camposDesconhecidosBot(_botCru()), ['campo_futuro']);
      expect(camposDesconhecidosBot(_iaCru()), ['novo_campo_ia']);
    });
  });

  group('diff', () {
    test('sem alteracao: nenhuma mudanca', () {
      final o = lerValoresBot(_botCru(), _iaCru());
      expect(calcularMudancasBot(o, {...o}), isEmpty);
    });

    test('envia somente o campo alterado, em cada rota', () {
      final o = lerValoresBot(_botCru(), _iaCru());
      final e = {...o, 'nome_bot': 'Nova', 'temperature': 0.3};
      final m = calcularMudancasBot(o, e);
      expect(m.map((x) => x.campo.id), ['nome_bot', 'temperature']);
      expect(corpoDoGrupoBot(m, GrupoBot.bot), {'nome_bot': 'Nova'});
      expect(corpoDoGrupoBot(m, GrupoBot.ia), {'temperature': 0.3});
    });

    test('lista alterada usa o nome camelCase da rota de IA', () {
      final o = lerValoresBot(_botCru(), _iaCru());
      final m = calcularMudancasBot(o, {
        ...o,
        'transfer_keywords': ['atendente', 'humano', 'pessoa'],
      });
      expect(corpoDoGrupoBot(m, GrupoBot.ia), {
        'transferKeywords': ['atendente', 'humano', 'pessoa'],
      });
      expect(corpoDoGrupoBot(m, GrupoBot.bot), isEmpty);
    });

    test('nunca inclui ativo, id, desconhecidos nem a chave sem digitar', () {
      final o = lerValoresBot(_botCru(), _iaCru());
      final m = calcularMudancasBot(o, {...o, 'model': 'gpt-5-mini'});
      final c = corpoDoGrupoBot(m, GrupoBot.ia);
      expect(c.keys, ['model']);
      expect(c.containsKey('apiKey'), isFalse);
      expect(corpoDoGrupoBot(m, GrupoBot.bot), isEmpty);
    });

    test('chave de API so entra quando digitada e fica so no grupo IA', () {
      final c = corpoDoGrupoBot(
        const [],
        GrupoBot.ia,
        chaveApiNova: 'sk-1234567890123456789012',
      );
      expect(c, {'apiKey': 'sk-1234567890123456789012'});
      expect(
        corpoDoGrupoBot(const [], GrupoBot.bot, chaveApiNova: 'sk-x'),
        isEmpty,
      );
    });

    test('desligar encerramento automatico envia null explicito', () {
      final o = {
        ...lerValoresBot(_botCru(), _iaCru()),
        'auto_close_inactive_minutes': 30,
      };
      final m = calcularMudancasBot(o, {
        ...o,
        'auto_close_inactive_minutes': null,
      });
      expect(corpoDoGrupoBot(m, GrupoBot.bot), {
        'auto_close_inactive_minutes': null,
      });
      expect(validarMudancasBot(m), isNull);
    });
  });

  group('validacao', () {
    MudancaBot mud(String id, dynamic v) =>
        MudancaBot(campoBotPorId(id)!, null, v);
    test('limites', () {
      expect(validarMudancasBot([mud('temperature', 1.5)]), isNotNull);
      expect(validarMudancasBot([mud('max_tokens', 50)]), isNotNull);
      expect(validarMudancasBot([mud('max_tokens', 800)]), isNull);
      expect(validarMudancasBot([mud('dias_semana', <int>[])]), isNotNull);
      expect(validarMudancasBot([mud('nome_bot', '  ')]), isNotNull);
      expect(validarMudancasBot([mud('max_tokens', null)]), isNotNull);
    });
    test('chave de API', () {
      expect(chaveApiValida('sk-123'), isFalse);
      expect(chaveApiValida('sk-123456789012345678901'), isTrue);
      expect(chaveApiValida('abc123456789012345678901'), isFalse);
    });
  });

  group('artigos', () {
    final a = ArtigoConhecimento.fromJson({
      'id': 3,
      'categoria': 'faq',
      'titulo': 'Horário',
      'conteudo': 'Das 8 às 18',
      'tags': '["a","b"]',
      'prioridade': 50,
      'ativo': true,
    });
    test('edicao envia id e somente o que mudou', () {
      final c = corpoEdicaoArtigo(
        a,
        categoria: 'faq',
        titulo: 'Horário',
        conteudo: 'Das 9 às 18',
        tags: ['a', 'b'],
        prioridade: 50,
        ativo: true,
      );
      expect(c, {'id': 3, 'conteudo': 'Das 9 às 18'});
    });
    test('sem mudanca devolve null', () {
      expect(
        corpoEdicaoArtigo(
          a,
          categoria: 'faq',
          titulo: 'Horário',
          conteudo: 'Das 8 às 18',
          tags: ['a', 'b'],
          prioridade: 50,
          ativo: true,
        ),
        isNull,
      );
    });
    test('tags de texto', () => expect(tagsDeTexto('x, ,y'), ['x', 'y']));
  });
}
