// Rotas do modulo Finanças (/home/financeiro/...).
//
// PADRAO — quem constroi o modulo edita SO este arquivo (nao toca em
// core/router/app_router.dart, que ja inclui [financeiroRotas]):
//  * Declare sub-rotas abaixo com caminho ABSOLUTO (ex.: '/home/financeiro/xyz'),
//    no mesmo nivel da raiz. Nao aninhe: o go_router casa pela ordem da lista.
//  * ORDEM: rotas estaticas ('/nova', '/importar') ANTES da dinamica ('/:id'),
//    senao ':id' engole 'nova'.
//  * Parametros de caminho: state.pathParameters['id'] (texto; use int.tryParse).
//    Query params (?competencia=2026-11): state.uri.queryParameters['competencia'].
//  * Sub-paginas abrem em tela cheia com AppBar proprio; navegue com
//    context.push('/home/financeiro/...') (voltar funciona) e use context.go so para
//    trocar de area.
//  * Proteja a tela com Permissoes.* (SemPermissao / SePodeVer) e
//    moduloHabilitadoProvider; esconder botao nao substitui o servidor.
//
// Fase A: painel, lista, formulario (novo/edicao) e detalhe do lancamento.
// Fase B: /prestacoes, /fornecedores, /orcamento, /configuracoes.
import 'package:go_router/go_router.dart';

import 'domain/rotas_financeiro.dart';
import 'presentation/pages/configuracoes_page.dart';
import 'presentation/pages/financeiro_painel_page.dart';
import 'presentation/pages/fornecedores_page.dart';
import 'presentation/pages/lancamento_detalhe_page.dart';
import 'presentation/pages/lancamento_form_page.dart';
import 'presentation/pages/lancamentos_lista_page.dart';
import 'presentation/pages/orcamento_page.dart';
import 'presentation/pages/prestacoes_page.dart';

final List<RouteBase> financeiroRotas = [
  GoRoute(
    path: '/home/financeiro',
    builder: (_, __) => const FinanceiroPainelPage(),
  ),
  GoRoute(
    path: '/home/financeiro/lancamentos',
    builder: (_, state) => LancamentosListaPage(
      inicial: filtrosDaQuery(state.uri.queryParameters),
    ),
  ),
  // Estaticas antes da dinamica ':id'.
  GoRoute(
    path: '/home/financeiro/lancamentos/novo',
    builder: (_, state) {
      final q = state.uri.queryParameters;
      return LancamentoFormPage(
        tipo: q['tipo'],
        competencia: q['competencia'],
        emendaDestinacaoId: int.tryParse(q['emendaDestinacaoId'] ?? ''),
        demandaId: int.tryParse(q['demandaId'] ?? ''),
      );
    },
  ),
  GoRoute(
    path: '/home/financeiro/lancamentos/:id/editar',
    builder: (_, state) => LancamentoFormPage(
      lancamentoId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
    ),
  ),
  GoRoute(
    path: '/home/financeiro/lancamentos/:id',
    builder: (_, state) => LancamentoDetalhePage(
      id: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
    ),
  ),
  GoRoute(
    path: '/home/financeiro/prestacoes',
    builder: (_, state) =>
        PrestacoesPage(competencia: state.uri.queryParameters['competencia']),
  ),
  GoRoute(
    path: '/home/financeiro/fornecedores',
    builder: (_, __) => const FornecedoresPage(),
  ),
  GoRoute(
    path: '/home/financeiro/orcamento',
    builder: (_, __) => const OrcamentoPage(),
  ),
  GoRoute(
    path: '/home/financeiro/configuracoes',
    builder: (_, __) => const ConfiguracoesPage(),
  ),
];
