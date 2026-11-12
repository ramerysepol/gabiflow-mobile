// Rotas do modulo Legislativo (/home/legislativo/...).
//
// PADRAO — quem constroi o modulo edita SO este arquivo (nao toca em
// core/router/app_router.dart, que ja inclui [legislativoRotas]):
//  * Declare sub-rotas abaixo com caminho ABSOLUTO (ex.: '/home/legislativo/xyz'),
//    no mesmo nivel da raiz. Nao aninhe: o go_router casa pela ordem da lista.
//  * ORDEM: rotas estaticas ('/nova', '/importar') ANTES da dinamica ('/:id'),
//    senao ':id' engole 'nova'.
//  * Parametros de caminho: state.pathParameters['id'] (texto; use int.tryParse).
//    Query params (?competencia=2026-11): state.uri.queryParameters['competencia'].
//  * Sub-paginas abrem em tela cheia com AppBar proprio; navegue com
//    context.push('/home/legislativo/...') (voltar funciona) e use context.go so para
//    trocar de area.
//  * Proteja a tela com Permissoes.* (SemPermissao / SePodeVer) e
//    moduloHabilitadoProvider; esconder botao nao substitui o servidor.
//
// FASE A (feita): painel, proposicoes (+detalhe), sessoes (+detalhe), alertas.
// FASE B (feita): proposicoes/nova, proposicoes/importar (antes de '/:id'),
// monitorados, monitorados/:id, configuracao — tambem em
// domain/rotas_legislativo.dart (rotaDoApp) para alertas/push abrirem la.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'data/models/filtros.dart';
import 'presentation/pages/alertas_page.dart';
import 'presentation/pages/configuracao_page.dart';
import 'presentation/pages/importar_link_page.dart';
import 'presentation/pages/legislativo_painel_page.dart';
import 'presentation/pages/monitorado_detalhe_page.dart';
import 'presentation/pages/monitorados_page.dart';
import 'presentation/pages/proposicao_nova_page.dart';
import 'presentation/pages/proposicao_detalhe_page.dart';
import 'presentation/pages/proposicoes_lista_page.dart';
import 'presentation/pages/sessao_detalhe_page.dart';
import 'presentation/pages/sessoes_lista_page.dart';

/// Rota de id invalido: nao tem o que mostrar.
Widget _naoEncontrado(String titulo) => Scaffold(
  appBar: AppBar(title: Text(titulo)),
  body: const Center(child: Text('Registro não encontrado.')),
);

final List<RouteBase> legislativoRotas = [
  GoRoute(
    path: '/home/legislativo',
    builder: (_, __) => const LegislativoPainelPage(),
  ),
  GoRoute(
    path: '/home/legislativo/proposicoes',
    builder: (_, state) => ProposicoesListaPage(
      key: ValueKey(state.uri.toString()),
      filtrosIniciais: ProposicaoFiltros.daQuery(state.uri.queryParameters),
    ),
  ),
  GoRoute(
    path: '/home/legislativo/proposicoes/nova',
    builder: (_, __) => const ProposicaoNovaPage(),
  ),
  GoRoute(
    path: '/home/legislativo/proposicoes/importar',
    builder: (_, __) => const ImportarLinkPage(),
  ),
  GoRoute(
    path: '/home/legislativo/proposicoes/:id',
    builder: (_, state) {
      final id = int.tryParse(state.pathParameters['id'] ?? '');
      return id == null
          ? _naoEncontrado('Proposição')
          : ProposicaoDetalhePage(id: id);
    },
  ),
  GoRoute(
    path: '/home/legislativo/sessoes',
    builder: (_, __) => const SessoesListaPage(),
  ),
  GoRoute(
    path: '/home/legislativo/sessoes/:id',
    builder: (_, state) {
      final id = int.tryParse(state.pathParameters['id'] ?? '');
      return id == null ? _naoEncontrado('Sessão') : SessaoDetalhePage(id: id);
    },
  ),
  GoRoute(
    path: '/home/legislativo/monitorados',
    builder: (_, state) => MonitoradosPage(
      key: ValueKey(state.uri.toString()),
      abaEmendas: state.uri.queryParameters['aba'] == 'emendas',
    ),
  ),
  GoRoute(
    path: '/home/legislativo/monitorados/:id',
    builder: (_, state) {
      final id = int.tryParse(state.pathParameters['id'] ?? '');
      return id == null
          ? _naoEncontrado('Monitorado')
          : MonitoradoDetalhePage(id: id);
    },
  ),
  GoRoute(
    path: '/home/legislativo/configuracao',
    builder: (_, __) => const ConfiguracaoPage(),
  ),
  GoRoute(
    path: '/home/legislativo/alertas',
    builder: (_, state) => AlertasPage(
      key: ValueKey(state.uri.toString()),
      filtrosIniciais: AlertaFiltros.daQuery(state.uri.queryParameters),
    ),
  ),
];
