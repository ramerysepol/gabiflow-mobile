// Rotas do módulo Ideias/Proposições (/home/ideias/..., /home/proposicoes).
// Mesmo padrão de emendas_rotas.dart: caminhos absolutos no nível da raiz,
// estáticas ('/nova') ANTES da dinâmica ('/:id'). Ligado ao app_router por
// `...ideiasRotas`.
//
// Não há rotas /api/mobile para este módulo: o app usa as rotas web de
// /api/ai/ideias e /api/ai/proposicoes com o Bearer (ver ideias_datasource.dart).
import 'package:go_router/go_router.dart';

import 'presentation/pages/ideia_detalhe_page.dart';
import 'presentation/pages/ideia_form_page.dart';
import 'presentation/pages/ideias_lista_page.dart';
import 'presentation/pages/proposicoes_page.dart';

int? _id(String? v) => int.tryParse(v ?? '');

final List<RouteBase> ideiasRotas = [
  GoRoute(path: '/home/ideias', builder: (_, __) => const IdeiasListaPage()),
  GoRoute(path: '/home/ideias/nova', builder: (_, __) => const IdeiaFormPage()),
  GoRoute(
    path: '/home/proposicoes',
    builder: (_, __) => const ProposicoesPage(),
  ),
  GoRoute(
    path: '/home/ideias/:id/editar',
    builder: (_, s) => IdeiaFormPage(ideiaId: _id(s.pathParameters['id'])),
  ),
  GoRoute(
    path: '/home/ideias/:id',
    builder: (_, s) =>
        IdeiaDetalhePage(ideiaId: _id(s.pathParameters['id']) ?? 0),
  ),
];
