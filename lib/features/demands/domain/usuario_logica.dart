// Lógica pura do cadastro de usuário: validação por campo (espelha o que a
// API exige em POST /api/mobile/users) e montagem do corpo.

final _reEmail = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

const senhaMinima = 6;

/// Papel retornado por GET /api/mobile/users/roles.
class PapelUsuario {
  final String valor;
  final String nome;
  const PapelUsuario({required this.valor, required this.nome});

  factory PapelUsuario.fromJson(Map<String, dynamic> j) => PapelUsuario(
    valor: '${j['valor'] ?? ''}',
    nome: '${j['nome'] ?? j['valor'] ?? ''}',
  );
}

/// Erros por campo (chaves: nome, email, senha, confirmacao, papel).
/// Mapa vazio = formulário válido.
Map<String, String> validarCadastroUsuario({
  required String nome,
  required String email,
  required String senha,
  required String confirmacao,
  required String? papel,
}) {
  final e = <String, String>{};
  if (nome.trim().length < 2) e['nome'] = 'Informe o nome (mínimo 2 letras)';
  if (!_reEmail.hasMatch(email.trim())) e['email'] = 'E-mail inválido';
  if (senha.length < senhaMinima) {
    e['senha'] = 'A senha deve ter ao menos $senhaMinima caracteres';
  }
  if (confirmacao != senha) e['confirmacao'] = 'As senhas não conferem';
  if (papel == null || papel.isEmpty) e['papel'] = 'Escolha o papel';
  return e;
}

Map<String, dynamic> montarCorpoUsuario({
  required String nome,
  required String email,
  required String senha,
  required String papel,
}) => {
  'name': nome.trim(),
  'email': email.trim().toLowerCase(),
  'password': senha,
  'role': papel,
};

/// Traduz o código de erro da API para o campo que deve exibir a mensagem.
/// Devolve (campo, mensagem) ou null quando o erro não é de campo.
({String campo, String mensagem})? erroDeCampoUsuario(String? codigo) {
  switch (codigo) {
    case 'EMAIL_IN_USE':
      return (campo: 'email', mensagem: 'Já existe um usuário com este e-mail');
    case 'INVALID_ROLE':
      return (campo: 'papel', mensagem: 'Papel inválido');
    case 'MISSING_FIELDS':
      return (campo: 'nome', mensagem: 'Preencha todos os campos');
  }
  return null;
}
