// Permissoes extras do modulo Acao Social que nao existem em
// lib/core/auth/permissoes.dart (arquivo do core, nao editado aqui).
// Chave exata conferida em lib/permissions.ts do painel
// (SETTINGS_EXPRESSO_SAUDE_CONFIG): a tela de Configuracoes > Acao Social
// do painel exige esta permissao alem de expresso_saude:create/edit.

abstract final class PermissoesAcaoSocialConfig {
  static const configurar = 'settings:expresso_saude_config';
}
