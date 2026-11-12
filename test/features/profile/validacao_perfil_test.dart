import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/profile/domain/validacao_perfil.dart';

void main() {
  test('nome exige 3 caracteres', () {
    expect(
      ValidacaoPerfil.nome('Ab'),
      'O nome deve ter pelo menos 3 caracteres',
    );
    expect(ValidacaoPerfil.nome('  A '), isNotNull);
    expect(ValidacaoPerfil.nome('Ana'), isNull);
  });
  test('email', () {
    expect(ValidacaoPerfil.email('x'), 'Email inválido');
    expect(ValidacaoPerfil.email('a@b'), 'Email inválido');
    expect(ValidacaoPerfil.email(' a@b.com '), isNull);
  });
  test('senhas', () {
    expect(ValidacaoPerfil.senhaAtual(''), 'A senha atual é obrigatória');
    expect(
      ValidacaoPerfil.novaSenha('1234567'),
      'A nova senha deve ter pelo menos 8 caracteres',
    );
    expect(ValidacaoPerfil.novaSenha('12345678'), isNull);
    expect(
      ValidacaoPerfil.confirmacao('12345678', ''),
      'A confirmação de senha é obrigatória',
    );
    expect(
      ValidacaoPerfil.confirmacao('12345678', '12345679'),
      'As senhas não coincidem',
    );
    expect(ValidacaoPerfil.confirmacao('12345678', '12345678'), isNull);
  });
}
