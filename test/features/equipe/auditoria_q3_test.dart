import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/demands/data/datasources/erro_api.dart';
import 'package:gabiflow_mobile/features/equipe/data/equipe_http.dart';
import 'package:gabiflow_mobile/features/equipe/domain/colaborador_modelo.dart';
import 'package:gabiflow_mobile/features/equipe/domain/usuario_form_logica.dart';

Response<dynamic> _resp(Object? data, int status) => Response<dynamic>(
  data: data,
  statusCode: status,
  requestOptions: RequestOptions(path: '/x'),
);

void main() {
  test('corpo de texto/HTML em 2xx nao e sucesso (item 10)', () {
    expect(
      () => corpoOuErro(_resp('<html>login</html>', 200)),
      throwsA(isA<ErroApi>()),
    );
  });
  test('4xx le message e mensagem', () {
    expect(
      () => corpoOuErro(_resp({'mensagem': 'Falhou'}, 400)),
      throwsA(isA<ErroApi>().having((e) => e.mensagem, 'm', 'Falhou')),
    );
  });
  test('data de nascimento de POST/PUT (ISO com hora) nao anda um dia (c)', () {
    final c = Colaborador.fromJson({
      'id': 1,
      'name': 'A',
      'dataNascimento': '1990-05-14T03:00:00.000Z',
    });
    expect(c.dataNascimento, '1990-05-14');
  });
  test('e-mail segue a regra do servidor', () {
    Map<String, String> v(String e) => validarEdicaoUsuario(
      nome: 'Maria',
      email: e,
      senha: '',
      confirmacao: '',
      papel: 'admin',
    );
    expect(v('a@b.com').containsKey('email'), false);
    expect(v('a@b..com').containsKey('email'), true);
    expect(v('a@.com').containsKey('email'), true);
    expect(v('a@b.').containsKey('email'), true);
  });
}
