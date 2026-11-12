// Rotas da area Equipe e Administracao (/home/usuarios, /home/colaboradores,
// /home/auditoria). Mesmo padrao de emendas_rotas.dart: caminhos absolutos,
// incluido em core/router/app_router.dart por `...equipeRotas`. Detalhes e
// edicao abrem em folhas (bottom sheets) dentro das proprias telas.
import 'package:go_router/go_router.dart';

import 'presentation/pages/auditoria_page.dart';
import 'presentation/pages/colaboradores_page.dart';
import 'presentation/pages/usuarios_page.dart';

final List<RouteBase> equipeRotas = [
  GoRoute(path: '/home/usuarios', builder: (_, __) => const UsuariosPage()),
  GoRoute(
    path: '/home/colaboradores',
    builder: (_, __) => const ColaboradoresPage(),
  ),
  GoRoute(path: '/home/auditoria', builder: (_, __) => const AuditoriaPage()),
];
