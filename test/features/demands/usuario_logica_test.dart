import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/demands/domain/usuario_logica.dart';

void main() {
  Map<String, String> v({
    String nome = 'Maria Silva',
    String email = 'maria@x.com',
    String senha = 'abc123',
    String conf = 'abc123',
    String? papel = 'assessor',
  }) => validarCadastroUsuario(
    nome: nome,
    email: email,
    senha: senha,
    confirmacao: conf,
    papel: papel,
  );

  test('cadastro válido não tem erros', () => expect(v(), isEmpty));

  test('cada campo inválido gera seu erro', () {
    expect(v(nome: ' a ').keys, ['nome']);
    expect(v(email: 'maria@x').keys, ['email']);
    expect(v(senha: '123', conf: '123').keys, ['senha']);
    expect(v(conf: 'outra').keys, ['confirmacao']);
    expect(v(papel: null).keys, ['papel']);
  });

  test('montarCorpoUsuario normaliza nome e e-mail', () {
    final c = montarCorpoUsuario(
      nome: ' Maria ',
      email: ' MARIA@X.com ',
      senha: 'abc123',
      papel: 'gestor',
    );
    expect(c, {
      'name': 'Maria',
      'email': 'maria@x.com',
      'password': 'abc123',
      'role': 'gestor',
    });
  });

  test('erroDeCampoUsuario mapeia códigos da API', () {
    expect(erroDeCampoUsuario('EMAIL_IN_USE')!.campo, 'email');
    expect(erroDeCampoUsuario('INVALID_ROLE')!.campo, 'papel');
    expect(erroDeCampoUsuario('OUTRO'), isNull);
  });
}
