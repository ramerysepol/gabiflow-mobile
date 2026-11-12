// Validacao e corpo da edicao de usuario (PUT /api/users/:id do painel).
// A senha so entra no corpo quando preenchida; nunca e registrada em log.

/// Mesma regra do servidor (lib/access-rules.ts): dominio sem ponto no inicio,
/// no fim ou duplo, e ate 254 caracteres.
final _reEmail = RegExp(r'^[^\s@]+@[^\s@.]+(\.[^\s@.]+)+$');
const senhaMinimaEdicao = 6;

/// Erros por campo (nome, email, senha, confirmacao, papel). Vazio = valido.
Map<String, String> validarEdicaoUsuario({
  required String nome,
  required String email,
  required String senha,
  required String confirmacao,
  required String? papel,
}) {
  final e = <String, String>{};
  if (nome.trim().length < 2) e['nome'] = 'Informe o nome (mínimo 2 letras)';
  if (email.trim().length > 254 || !_reEmail.hasMatch(email.trim()))
    e['email'] = 'E-mail inválido';
  if (senha.isNotEmpty && senha.length < senhaMinimaEdicao) {
    e['senha'] = 'A senha deve ter ao menos $senhaMinimaEdicao caracteres';
  }
  if (senha.isNotEmpty && confirmacao != senha) {
    e['confirmacao'] = 'As senhas não conferem';
  }
  if (papel == null || papel.isEmpty) e['papel'] = 'Escolha o papel';
  return e;
}

Map<String, dynamic> montarCorpoEdicaoUsuario({
  required String nome,
  required String email,
  required String papel,
  required String paginaInicial,
  String senha = '',
}) => {
  'name': nome.trim(),
  'email': email.trim().toLowerCase(),
  'role': papel,
  'landing_page': paginaInicial,
  if (senha.isNotEmpty) 'password': senha,
};

/// Texto claro para recusas do servidor (status + mensagem original).
String mensagemRecusaUsuario(int? status, String original) {
  final o = original.toLowerCase();
  if (o.contains('própria conta')) {
    return 'Você não pode excluir a sua própria conta.';
  }
  if (o.contains('já existe')) {
    return 'Já existe outro usuário com este e-mail.';
  }
  if (status == 403) return 'Você não tem permissão para esta ação.';
  if (status == 404) return 'Usuário não encontrado. Atualize a lista.';
  return original;
}
