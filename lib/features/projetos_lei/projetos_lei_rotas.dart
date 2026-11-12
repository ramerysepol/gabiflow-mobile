// Rotas do modulo Projetos de Lei (/home/projetos-lei/...).
//
// Mesmo padrao de emendas_rotas.dart: caminhos ABSOLUTOS no mesmo nivel,
// estaticas ('/novo') ANTES da dinamica ('/:id'), sub-paginas em tela cheia
// com AppBar proprio (navegar com context.push). Cada pagina barra sozinha
// quem nao tem a permissao projects:* correspondente.
//
// Rotas: lista, /novo (geracao por IA com acompanhamento ao vivo), /:id
// (detalhe com abas) e /:id/editar. As telas falam com as rotas WEB
// /api/ai/projetos-lei/** e /api/ai/motor-constitucionalidade (aceitam Bearer).
import 'package:go_router/go_router.dart';

import 'presentation/pages/projeto_lei_detalhe_page.dart';
import 'presentation/pages/projeto_lei_editar_page.dart';
import 'presentation/pages/projeto_lei_novo_page.dart';
import 'presentation/pages/projetos_lei_lista_page.dart';

int _id(String? v) => int.tryParse(v ?? '') ?? 0;

final List<RouteBase> projetosLeiRotas = [
  GoRoute(
    path: '/home/projetos-lei',
    builder: (_, __) => const ProjetosLeiListaPage(),
  ),
  // Estatica ANTES de '/:id'.
  GoRoute(
    path: '/home/projetos-lei/novo',
    builder: (_, state) =>
        ProjetoLeiNovoPage(consulta: state.uri.queryParameters),
  ),
  GoRoute(
    path: '/home/projetos-lei/:id',
    builder: (_, state) =>
        ProjetoLeiDetalhePage(id: _id(state.pathParameters['id'])),
  ),
  GoRoute(
    path: '/home/projetos-lei/:id/editar',
    builder: (_, state) =>
        ProjetoLeiEditarPage(id: _id(state.pathParameters['id'])),
  ),
];
