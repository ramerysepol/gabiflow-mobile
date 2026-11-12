// Rotas do módulo Documentos (/home/documentos/...). Mesmo padrão de
// features/emendas/emendas_rotas.dart: caminhos absolutos, estática ('/novo')
// antes da dinâmica ('/:id').
//   /home/documentos/novo?constituentId=&demandId=&constituentName=&subject=
import 'package:go_router/go_router.dart';

import 'presentation/pages/documento_detalhe_page.dart';
import 'presentation/pages/documento_novo_page.dart';
import 'presentation/pages/documentos_lista_page.dart';

int? _id(String? v) => int.tryParse(v ?? '');

final List<RouteBase> documentosRotas = [
  GoRoute(
    path: '/home/documentos',
    builder: (_, __) => const DocumentosListaPage(),
  ),
  GoRoute(
    path: '/home/documentos/novo',
    builder: (_, state) {
      final q = state.uri.queryParameters;
      return DocumentoNovoPage(
        eleitorId: _id(q['constituentId']),
        demandaId: _id(q['demandId']),
        nomeMunicipe: q['constituentName'],
        assunto: q['subject'],
      );
    },
  ),
  GoRoute(
    path: '/home/documentos/:id',
    builder: (_, state) =>
        DocumentoDetalhePage(id: _id(state.pathParameters['id']) ?? 0),
  ),
];
