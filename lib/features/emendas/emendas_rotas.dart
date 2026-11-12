// Rotas do modulo Emendas (/home/emendas/...).
//
// PADRAO — quem constroi o modulo edita SO este arquivo (nao toca em
// core/router/app_router.dart, que ja inclui [emendasRotas]):
//  * Declare sub-rotas abaixo com caminho ABSOLUTO (ex.: '/home/emendas/xyz'),
//    no mesmo nivel da raiz. Nao aninhe: o go_router casa pela ordem da lista.
//  * ORDEM: rotas estaticas ('/nova', '/importar') ANTES da dinamica ('/:id'),
//    senao ':id' engole 'nova'.
//  * Parametros de caminho: state.pathParameters['id'] (texto; use int.tryParse).
//    Query params (?competencia=2026-11): state.uri.queryParameters['competencia'].
//  * Sub-paginas abrem em tela cheia com AppBar proprio; navegue com
//    context.push('/home/emendas/...') (voltar funciona) e use context.go so para
//    trocar de area.
//  * Proteja a tela com Permissoes.* (SemPermissao / SePodeVer) e
//    moduloHabilitadoProvider; esconder botao nao substitui o servidor.
//
// Painel, mesa de destinacoes, detalhe e nova destinacao (fase A); emendas
// (envelopes), radar e configuracoes (fase B).
import 'package:go_router/go_router.dart';

import 'presentation/pages/destinacao_detalhe_page.dart';
import 'presentation/pages/destinacao_nova_page.dart';
import 'presentation/pages/destinacoes_mesa_page.dart';
import 'presentation/pages/emenda_detalhe_page.dart';
import 'presentation/pages/emendas_config_page.dart';
import 'presentation/pages/emendas_lista_page.dart';
import 'presentation/pages/emendas_painel_page.dart';
import 'presentation/pages/emendas_radar_page.dart';

int? _id(String? v) => int.tryParse(v ?? '');

final List<RouteBase> emendasRotas = [
  GoRoute(path: '/home/emendas', builder: (_, __) => const EmendasPainelPage()),
  GoRoute(
    path: '/home/emendas/destinacoes',
    builder: (_, state) =>
        DestinacoesMesaPage(consulta: state.uri.queryParameters),
  ),
  // Estatica ANTES de '/:id'.
  GoRoute(
    path: '/home/emendas/destinacoes/nova',
    builder: (_, state) {
      final q = state.uri.queryParameters;
      return DestinacaoNovaPage(
        demandaId: _id(q['demandaId']),
        eleitorId: _id(q['eleitorId']),
        liderancaId: _id(q['liderancaId']),
        emendaId: _id(q['emendaId']),
      );
    },
  ),
  GoRoute(
    path: '/home/emendas/destinacoes/:id',
    builder: (_, state) =>
        DestinacaoDetalhePage(id: _id(state.pathParameters['id']) ?? 0),
  ),
  GoRoute(
    path: '/home/emendas/emendas',
    builder: (_, __) => const EmendasListaPage(),
  ),
  GoRoute(
    path: '/home/emendas/emendas/:id',
    builder: (_, state) =>
        EmendaDetalhePage(id: _id(state.pathParameters['id']) ?? 0),
  ),
  GoRoute(
    path: '/home/emendas/radar',
    builder: (_, __) => const EmendasRadarPage(),
  ),
  GoRoute(
    path: '/home/emendas/configuracoes',
    builder: (_, __) => const EmendasConfigPage(),
  ),
];
