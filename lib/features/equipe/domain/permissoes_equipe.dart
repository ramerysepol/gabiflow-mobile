// Permissoes da area Equipe e Administracao. Sao as MESMAS chaves que o
// servidor exige (lib/permissions.ts do painel) em cada rota usada.
//
// Colaboradores: a pagina web usa PEOPLE_* nas rotas /api/people (as chaves
// COLABORADORES_* existem no painel, mas nenhuma dessas rotas as verifica).
abstract final class PermissoesEquipe {
  static const usuariosListar = 'users:list';
  static const usuariosCriar = 'users:create';
  static const usuariosEditar = 'users:edit';
  static const usuariosExcluir = 'users:delete';

  static const colaboradoresListar = 'people:list';
  static const colaboradoresCriar = 'people:create';
  static const colaboradoresEditar = 'people:edit';
  static const colaboradoresExcluir = 'people:delete';

  static const auditoriaVer = 'audit:view';
}

/// Papeis que a pagina de auditoria do painel deixa abrir.
const papeisComAuditoria = {'admin', 'gestor', 'assessor'};

/// Mesma regra da web: papel admin/gestor/assessor E permissao audit:view.
bool podeVerAuditoria({required String? papel, required bool temPermissao}) =>
    temPermissao && papeisComAuditoria.contains((papel ?? '').toLowerCase());
