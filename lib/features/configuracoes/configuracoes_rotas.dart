// Rotas de Configurações do gabinete (/home/configuracoes/...).
//
// Mesmo padrão de emendas_rotas.dart: caminhos ABSOLUTOS no mesmo nível da
// raiz, sem aninhar; cada tela confere a própria permissão (SemPermissao) e o
// servidor valida de novo. Sub-páginas abrem em tela cheia com AppBar próprio.
import 'package:go_router/go_router.dart';

import 'presentation/pages/configuracoes_hub_page.dart';
import 'presentation/pages/etiquetas_page.dart';
import 'presentation/pages/ia_page.dart';
import 'presentation/pages/qrcode_page.dart';
import 'presentation/pages/regimentos_page.dart';
import 'presentation/pages/seguranca_page.dart';

final List<RouteBase> configuracoesRotas = [
  GoRoute(
    path: '/home/configuracoes',
    builder: (_, __) => const ConfiguracoesHubPage(),
  ),
  GoRoute(
    path: '/home/configuracoes/seguranca',
    builder: (_, __) => const SegurancaPage(),
  ),
  GoRoute(path: '/home/configuracoes/ia', builder: (_, __) => const IaPage()),
  GoRoute(
    path: '/home/configuracoes/regimentos',
    builder: (_, __) => const RegimentosPage(),
  ),
  GoRoute(
    path: '/home/configuracoes/etiquetas',
    builder: (_, __) => const EtiquetasPage(),
  ),
  GoRoute(
    path: '/home/configuracoes/qrcode',
    builder: (_, __) => const QrcodePage(),
  ),
];
