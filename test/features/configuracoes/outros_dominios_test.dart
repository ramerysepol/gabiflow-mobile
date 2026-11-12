import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/configuracoes/data/config_http.dart';
import 'package:gabiflow_mobile/features/configuracoes/domain/entradas_hub.dart';
import 'package:gabiflow_mobile/features/configuracoes/domain/ia_modelos.dart';
import 'package:gabiflow_mobile/features/configuracoes/domain/qrcode_modelos.dart';
import 'package:gabiflow_mobile/features/configuracoes/domain/regimento_modelos.dart';

Response<dynamic> _r(dynamic data, int status) => Response<dynamic>(
  data: data,
  statusCode: status,
  requestOptions: RequestOptions(path: '/x'),
);

void main() {
  group('corpoOk', () {
    test('sucesso devolve o corpo', () {
      expect(corpoOk(_r({'success': true, 'data': 1}, 200), 'p')['data'], 1);
    });
    test('HTML/307 vira sessão expirada', () {
      expect(
        () => corpoOk(_r('<html>', 307), 'p'),
        throwsA(
          isA<ConfigErro>().having((e) => e.mensagem, 'm', contains('Sessão')),
        ),
      );
    });
    test('401 vira sessão expirada', () {
      expect(
        () => corpoOk(_r({'error': 'x'}, 401), 'p'),
        throwsA(
          isA<ConfigErro>().having((e) => e.mensagem, 'm', contains('Sessão')),
        ),
      );
    });
    test('mostra a mensagem do servidor em 4xx e success=false', () {
      expect(
        () => corpoOk(
          _r({'success': false, 'error': 'Permissão insuficiente'}, 403),
          'p',
        ),
        throwsA(
          isA<ConfigErro>().having(
            (e) => e.mensagem,
            'm',
            'Permissão insuficiente',
          ),
        ),
      );
      expect(
        () => corpoOk(_r({'success': false}, 200), 'padrão'),
        throwsA(isA<ConfigErro>().having((e) => e.mensagem, 'm', 'padrão')),
      );
    });
  });

  group('IA', () {
    final json = {
      'config': {'ideias': 'claude-haiku'},
      'defaults': {'ideias': 'claude-sonnet'},
      'modulos': [
        {
          'value': 'ideias',
          'label': 'Ideias',
          'description': 'd',
          'provedores': ['anthropic', 'openai'],
        },
      ],
      'modelos': [
        {
          'value': 'claude-haiku',
          'label': 'Haiku',
          'description': '',
          'provider': 'anthropic',
        },
        {
          'value': 'gpt-5',
          'label': 'GPT-5',
          'description': '',
          'provider': 'openai',
        },
      ],
      'provedores': {'anthropic': 'Claude', 'openai': 'OpenAI'},
      'chaves': {
        'politica': 'bloquear',
        'provedores': [
          {
            'provider': 'anthropic',
            'label': 'Claude',
            'chaveCliente': true,
            'mascarada': 'sk-ant-****',
            'atualizadoEm': null,
            'chaveGabiflow': false,
            'emUso': 'cliente',
          },
          {
            'provider': 'openai',
            'label': 'OpenAI',
            'chaveCliente': false,
            'mascarada': null,
            'atualizadoEm': null,
            'chaveGabiflow': true,
            'emUso': 'bloqueado',
          },
        ],
      },
    };
    test('parse e utilizável por política', () {
      final c = ConfigIa.fromJson(json);
      expect(c.escolhas['ideias'], 'claude-haiku');
      expect(c.chaves.provedorUtilizavel('anthropic'), isTrue);
      expect(c.chaves.provedorUtilizavel('openai'), isFalse);
      expect(c.modelosDe('openai').single.id, 'gpt-5');
      expect(c.chaves.provedores.last.situacao.tom, 'erro');
    });
    test('o modelo de dados não guarda a chave (nem mascarada)', () {
      final st = ConfigIa.fromJson(json).chaves.provedores.first;
      expect(st.toString().contains('sk-ant'), isFalse);
      expect(st.chaveCliente, isTrue);
    });
    test('chave só é aceita com 20+ caracteres', () {
      expect(chaveIaPareceValida('sk-curta'), isFalse);
      expect(chaveIaPareceValida('sk-${'a' * 30}'), isTrue);
    });
  });

  group('regimentos', () {
    test('validação do envio', () {
      expect(validarEnvioRegimento(nome: '', texto: 'x'), isNotNull);
      expect(validarEnvioRegimento(nome: 'a', texto: ' '), isNotNull);
      expect(
        validarEnvioRegimento(
          nome: 'a',
          texto: 'x' * (maxCaracteresRegimento + 1),
        ),
        contains('grande'),
      );
      expect(validarEnvioRegimento(nome: 'a', texto: 'texto'), isNull);
    });
    test('documento: parse e indexado', () {
      final d = DocumentoRegimento.fromJson({
        'id': 3,
        'nome': 'RI',
        'tipo': 'lei_organica',
        'descricao': ' ',
        'tamanho_chars': '1200',
        'num_chunks': 4,
        'created_at': '2026-01-02T10:00:00Z',
      });
      expect(d.indexado, isTrue);
      expect(d.descricao, isNull);
      expect(d.tamanhoChars, 1200);
      expect(rotuloTipoRegimento(d.tipo), 'Lei Orgânica');
      expect(
        DocumentoRegimento.fromJson({'id': 1, 'num_chunks': 0}).indexado,
        isFalse,
      );
    });
  });

  group('qrcode', () {
    test('tag, validade e limite', () {
      expect(formatarTagEvento('Feira São João_2026!'), 'feirasojoo_2026');
      expect(validarValidadeDias(0), isNull);
      expect(validarValidadeDias(30), isNull);
      expect(validarValidadeDias(31), isNotNull);
      expect(validarValidadeDias(null), isNotNull);
      expect(lerMaxUso('').valor, isNull);
      expect(lerMaxUso('').erro, isNull);
      expect(lerMaxUso('50').valor, 50);
      expect(lerMaxUso('0').erro, isNotNull);
      expect(lerMaxUso('10001').erro, isNotNull);
      expect(validarEvento(nome: 'Feira', tag: '!!!'), isNotNull);
      expect(validarEvento(nome: 'Feira', tag: 'feira'), isNull);
    });
    test('parse do item da lista', () {
      final q = QrcodeEvento.fromJson({
        'id': 'abc',
        'eventName': 'Feira',
        'eventTag': 'feira',
        'expiresAt': '2026-12-01T00:00:00Z',
        'maxUsage': null,
        'usageCount': 3,
        'status': 'esgotado',
        'qrUrl': 'https://x/y?token=1',
      });
      expect(q.usoTexto, '3 / ∞');
      expect(q.ativo, isFalse);
      expect(q.rotuloStatus, 'Esgotado');
    });
  });

  test('hub: cada entrada usa a permissão do hub web', () {
    String p(String rota) =>
        entradasConfiguracoes.firstWhere((e) => e.rota == rota).permissao;
    expect(p('/home/configuracoes/seguranca'), 'users:edit');
    expect(p('/home/configuracoes/etiquetas'), 'settings:templates');
    expect(p('/home/configuracoes/qrcode'), 'settings:qrcode');
    expect(p('/home/configuracoes/ia'), 'settings:identity');
    expect(p('/home/configuracoes/regimentos'), 'settings:identity');
    expect(permissoesDoHubConfiguracoes.toSet().length, 4);
  });
}
