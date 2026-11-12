/// Acoes de criacao que podem virar atalho do Acesso rapido. Reusa
/// [AtalhoModulo]: mesma regra de visibilidade (permissao + flag de modulo).
library;

import '../../../core/auth/modulos.dart';
import '../../../core/auth/permissoes.dart';
import 'atalhos_modulos.dart';

const tituloSecaoAcoes = 'AÇÕES RÁPIDAS';

const secaoAcoesRapidas = SecaoAtalhos(tituloSecaoAcoes, [
  AtalhoModulo(
    id: 'acao_municipe',
    titulo: 'Novo munícipe',
    rota: '/home/constituents/new',
    permissoes: [Permissoes.eleitoresCriar],
  ),
  AtalhoModulo(
    id: 'acao_demanda',
    titulo: 'Nova demanda',
    rota: '/home/demands/new',
    permissoes: [Permissoes.demandasCriar],
  ),
  AtalhoModulo(
    id: 'acao_evento',
    titulo: 'Novo evento',
    rota: '/home/agenda/new',
    permissoes: [Permissoes.agendaCriar],
    modulo: Modulos.eventos,
  ),
  AtalhoModulo(
    id: 'acao_despesa',
    titulo: 'Nova despesa',
    rota: '/home/financeiro/lancamentos/novo?tipo=despesa',
    permissoes: [Permissoes.financasCriar],
    modulo: Modulos.financeiro,
  ),
  AtalhoModulo(
    id: 'acao_destinacao',
    titulo: 'Nova destinação de emenda',
    rota: '/home/emendas/destinacoes/nova',
    permissoes: [Permissoes.emendasCriar],
    modulo: Modulos.emendas,
  ),
  AtalhoModulo(
    id: 'acao_documento',
    titulo: 'Novo documento',
    rota: '/home/documentos/novo',
    permissoes: [Permissoes.documentosCriar],
    modulo: Modulos.documentos,
  ),
]);

/// Ações + todos os módulos (a mesma lista do menu "Módulos", sem duplicar).
const catalogoAcessoRapido = <SecaoAtalhos>[
  secaoAcoesRapidas,
  ...catalogoAtalhos,
];
