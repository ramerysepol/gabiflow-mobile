import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/acao_social/data/datasources/acao_social_http.dart';

void main() {
  test('4xx com {message} sem success vira erro com a mensagem (item 10)', () {
    expect(
      () => dadosDaResposta({'message': 'Vagas esgotadas'}, 409, 'criar'),
      throwsA(predicate((e) => '$e'.contains('Vagas esgotadas'))),
    );
  });
  test('corpo nao JSON vira erro', () {
    expect(
      () => dadosDaResposta('<html>', 200, 'listar'),
      throwsA(isA<Exception>()),
    );
  });
  test('success true devolve data', () {
    expect(
      dadosDaResposta(
        {
          'success': true,
          'data': [1],
        },
        200,
        'listar',
      ),
      [1],
    );
  });
}
