import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/demands/data/datasources/erro_api.dart';
import 'package:gabiflow_mobile/features/emendas/domain/aviso_status_resultado.dart';
import 'package:gabiflow_mobile/features/emendas/domain/operacao_longa.dart';

DioException _http(int status, Object? corpo) => DioException(
  requestOptions: RequestOptions(path: '/x'),
  type: DioExceptionType.badResponse,
  response: Response(
    requestOptions: RequestOptions(path: '/x'),
    statusCode: status,
    data: corpo,
  ),
);

void main() {
  group('status alterado mas aviso falhou (item 1)', () {
    test('409 FORA_DA_JANELA_24H, SEM_DESTINATARIO e 502 WHATSAPP_FALHA', () {
      expect(
        statusAlteradoMasAvisoFalhou(
          const ErroApi(
            'Fora da janela',
            status: 409,
            codigo: 'FORA_DA_JANELA_24H',
          ),
        ),
        isTrue,
      );
      expect(
        statusAlteradoMasAvisoFalhou(
          const ErroApi(
            'Nenhum solicitante',
            status: 409,
            codigo: 'SEM_DESTINATARIO',
          ),
        ),
        isTrue,
      );
      // 502 chega do Dio como DioException (o ApiClient só aceita < 500).
      expect(
        statusAlteradoMasAvisoFalhou(
          _http(502, {
            'success': false,
            'error': 'Status alterado, mas nenhum aviso foi entregue: falha',
            'code': 'WHATSAPP_FALHA',
          }),
        ),
        isTrue,
      );
    });

    test('mensagem começando com "Status alterado" basta', () {
      expect(
        statusAlteradoMasAvisoFalhou(
          const ErroApi('Status alterado, mas nenhum aviso foi entregue: x'),
        ),
        isTrue,
      );
    });

    test('erros que NÃO gravaram o status continuam sendo erro', () {
      expect(
        statusAlteradoMasAvisoFalhou(
          const ErroApi('Já está neste status', status: 400),
        ),
        isFalse,
      );
      expect(
        statusAlteradoMasAvisoFalhou(_http(502, '<html>Bad Gateway</html>')),
        isFalse,
      );
      expect(statusAlteradoMasAvisoFalhou(Exception('x')), isFalse);
    });
  });

  group('servidor continua trabalhando (item 11)', () {
    test('502, 504 e 524 em HTML e timeout de recebimento', () {
      for (final s in [502, 504, 524]) {
        expect(servidorContinuaTrabalhando(_http(s, '<html></html>')), isTrue);
      }
      expect(
        servidorContinuaTrabalhando(
          DioException(
            requestOptions: RequestOptions(path: '/x'),
            type: DioExceptionType.receiveTimeout,
          ),
        ),
        isTrue,
      );
    });

    test(
      'erro de negócio 5xx com envelope, 400 e queda de rede não contam',
      () {
        expect(
          servidorContinuaTrabalhando(
            _http(502, {'success': false, 'error': 'IA falhou', 'code': 'X'}),
          ),
          isFalse,
        );
        expect(
          servidorContinuaTrabalhando(_http(500, '<html></html>')),
          isFalse,
        );
        expect(
          servidorContinuaTrabalhando(const ErroApi('x', status: 400)),
          isFalse,
        );
        expect(
          servidorContinuaTrabalhando(
            DioException(
              requestOptions: RequestOptions(path: '/x'),
              type: DioExceptionType.connectionError,
            ),
          ),
          isFalse,
        );
      },
    );
  });

  group('mensagem de erro do servidor (item 7)', () {
    test('ErroApi mostra o texto do servidor', () {
      expect(
        mensagemErroEmenda(const ErroApi('Prazo inválido', status: 400)),
        'Prazo inválido',
      );
    });

    test('5xx com envelope também mostra o texto do servidor', () {
      expect(
        mensagemErroEmenda(
          _http(500, {'success': false, 'error': 'Falha ao gravar'}),
        ),
        'Falha ao gravar',
      );
    });

    test('erro sem envelope cai na frase genérica', () {
      expect(
        mensagemErroEmenda(_http(500, '<html></html>')),
        contains('indisponível'),
      );
    });
  });
}
