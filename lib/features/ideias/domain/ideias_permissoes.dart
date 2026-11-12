// Permissões do módulo Ideias/Proposições, as MESMAS de lib/permissions.ts do
// painel. O menu web usa IDEAS_LIST para os dois itens (Ideias e Proposições).
abstract final class PermissoesIdeias {
  static const listar = 'ideas:list';
  static const criar = 'ideas:create';
  static const editar = 'ideas:edit';
  static const excluir = 'ideas:delete';

  /// Gerar Indicação/Requerimento/Moção (/api/ai/proposicoes) exige esta.
  static const gerarProposicao = 'projects:create';
}
