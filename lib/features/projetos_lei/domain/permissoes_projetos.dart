/// Permissoes do grupo de projetos (lib/permissions.ts: PROJECTS_*). Declaradas
/// aqui porque `core/auth/permissoes.dart` ainda nao as tem.
abstract final class PermissoesProjetos {
  static const listar = 'projects:list';
  static const criar = 'projects:create';
  static const editar = 'projects:edit';
  static const excluir = 'projects:delete';
}
