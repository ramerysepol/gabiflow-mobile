// Usuario do sistema (GET /api/mobile/users) e vocabulario de papeis/pagina
// inicial, espelhando components/users/user-form-modal.tsx do painel.

class UsuarioEquipe {
  final int id;
  final String nome;
  final String email;
  final String papel;
  final bool? ativo;
  final String paginaInicial;
  final DateTime? criadoEm;

  const UsuarioEquipe({
    required this.id,
    required this.nome,
    required this.email,
    required this.papel,
    this.ativo,
    this.paginaInicial = '/dashboard',
    this.criadoEm,
  });

  factory UsuarioEquipe.fromJson(Map<dynamic, dynamic> j) => UsuarioEquipe(
    id: int.tryParse('${j['id']}') ?? 0,
    nome: '${j['name'] ?? ''}',
    email: '${j['email'] ?? ''}',
    papel: '${j['role'] ?? ''}',
    ativo: j['active'] is bool ? j['active'] as bool : null,
    paginaInicial: (j['landing_page'] ?? '/dashboard').toString(),
    criadoEm: DateTime.tryParse('${j['created_at'] ?? ''}'),
  );

  bool get inativo => ativo == false;
}

const _rotulosPapel = {
  'admin': 'Administrador',
  'gestor': 'Gestor/Parlamentar',
  'assessor': 'Assessor',
  'secretaria': 'Secretária',
  'visitante': 'Visitante',
  'user': 'Usuário',
};

String rotuloPapel(String papel) => _rotulosPapel[papel] ?? papel;

/// Abas de papel da pagina web (alem de "Todos").
const papeisFiltro = ['admin', 'gestor', 'assessor', 'secretaria', 'visitante'];

/// Opcoes de "Pagina inicial ao logar" (LANDING_PAGE_OPTIONS do painel).
const paginasIniciais = <String, String>{
  '/dashboard': 'Dashboard Principal',
  '/dashboard/whatsapp/central': 'Central WhatsApp',
  '/dashboard/expresso-saude': 'Ação Social',
  '/dashboard/demands': 'Demandas',
  '/dashboard/constituents': 'Munícipes',
  '/dashboard/agenda': 'Agenda',
  '/dashboard/documents': 'Documentos',
  '/dashboard/dados-eleitorais': 'Dados Eleitorais',
  '/dashboard/financeiro': 'Finanças',
  '/dashboard/projetos-lei': 'Projetos de Lei',
  '/dashboard/ideas': 'Ideias',
  '/dashboard/collaborators': 'Colaboradores',
};

String rotuloPaginaInicial(String caminho) =>
    paginasIniciais[caminho] ?? 'Dashboard Principal';

/// Filtra a lista por papel (null = todos) e texto (nome ou e-mail).
List<UsuarioEquipe> filtrarUsuarios(
  List<UsuarioEquipe> todos, {
  String? papel,
  String busca = '',
}) {
  final q = busca.trim().toLowerCase();
  return [
    for (final u in todos)
      if ((papel == null || u.papel == papel) &&
          (q.isEmpty ||
              u.nome.toLowerCase().contains(q) ||
              u.email.toLowerCase().contains(q)))
        u,
  ];
}
