/// Validações do perfil e da senha — as mesmas regras e mensagens do painel
/// web (settings/profile e settings/password). Retornam `null` quando válido.
abstract final class ValidacaoPerfil {
  static final _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static String? nome(String? valor) {
    if ((valor ?? '').trim().length < 3) {
      return 'O nome deve ter pelo menos 3 caracteres';
    }
    return null;
  }

  static String? email(String? valor) {
    if (!_emailRegex.hasMatch((valor ?? '').trim())) return 'Email inválido';
    return null;
  }

  static String? senhaAtual(String? valor) {
    if ((valor ?? '').isEmpty) return 'A senha atual é obrigatória';
    return null;
  }

  static String? novaSenha(String? valor) {
    if ((valor ?? '').length < 8) {
      return 'A nova senha deve ter pelo menos 8 caracteres';
    }
    return null;
  }

  static String? confirmacao(String? nova, String? confirmacao) {
    if ((confirmacao ?? '').length < 8) {
      return 'A confirmação de senha é obrigatória';
    }
    if (nova != confirmacao) return 'As senhas não coincidem';
    return null;
  }
}
