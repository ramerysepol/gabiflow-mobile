import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/projetos_lei/data/projetos_lei_datasource.dart';
import 'package:gabiflow_mobile/features/projetos_lei/domain/edicao_projeto.dart';
import 'package:gabiflow_mobile/features/projetos_lei/domain/erro_servidor.dart';

DioException _bad(int status, Object? data) {
  final req = RequestOptions(path: '/x');
  return DioException(
    requestOptions: req,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: req, statusCode: status, data: data),
  );
}

void main() {
  group('mensagem do servidor em 5xx', () {
    test('503 com {error} mantém o texto do servidor', () {
      final e = ProjetosLeiDataSource.erroDe(
        _bad(503, {'error': 'IA sem chave'}),
      );
      expect(e.mensagem, 'IA sem chave');
      expect(e.status, 503);
      expect(e.continuaNoServidor, isFalse);
    });

    test('500 com {details} usa details', () {
      expect(
        mensagemDoServidor({'details': 'Falha no motor'}),
        'Falha no motor',
      );
    });

    test(
      'HTML de proxy cai na frase amigável e marca 524 como em andamento',
      () {
        final e = ProjetosLeiDataSource.erroDe(
          _bad(524, '<html>timeout</html>'),
        );
        expect(e.mensagem, contains('indisponível'));
        expect(e.continuaNoServidor, isTrue);
      },
    );

    test('timeout de recebimento marca em andamento', () {
      final req = RequestOptions(path: '/x');
      final e = ProjetosLeiDataSource.erroDe(
        DioException(
          requestOptions: req,
          type: DioExceptionType.receiveTimeout,
        ),
      );
      expect(e.continuaNoServidor, isTrue);
    });
  });

  group('corpoAtualizacao só com o que mudou', () {
    const json = {'ementa': 'x'};
    test('nada mudou = corpo vazio', () {
      expect(
        corpoAtualizacao(
          tema: ' Tema ',
          numero: '',
          projetoJson: json,
          temaOriginal: 'Tema',
          numeroOriginal: null,
          projetoJsonAlterado: false,
        ),
        isEmpty,
      );
    });
    test('só o número mudou: sem projeto_json', () {
      final c = corpoAtualizacao(
        tema: 'Tema',
        numero: '12/2026',
        projetoJson: json,
        temaOriginal: 'Tema',
        numeroOriginal: null,
        projetoJsonAlterado: false,
        motivo: 'x',
      );
      expect(c, {'numero': '12/2026'});
    });
    test('texto mudou: envia projeto_json e motivo', () {
      final c = corpoAtualizacao(
        tema: 'Tema',
        numero: '',
        projetoJson: json,
        motivo: ' Ajuste ',
        temaOriginal: 'Tema',
      );
      expect(c, {'projeto_json': json, 'motivo': 'Ajuste'});
    });
    test('limpar o número envia null', () {
      final c = corpoAtualizacao(
        tema: 'T',
        numero: ' ',
        projetoJson: json,
        temaOriginal: 'T',
        numeroOriginal: '5/2026',
        projetoJsonAlterado: false,
      );
      expect(c, {'numero': null});
    });
  });
}
