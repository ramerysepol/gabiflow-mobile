// Rotas da gestao do WhatsApp (/home/whatsapp-gestao/...), no padrao de
// emendas_rotas.dart: caminhos absolutos, estaticas ANTES de ':id'.
import 'package:go_router/go_router.dart';

import 'presentation/pages/aprendizado_page.dart';
import 'presentation/pages/bot_config_page.dart';
import 'presentation/pages/campanha_detalhe_page.dart';
import 'presentation/pages/canais_page.dart';
import 'presentation/pages/numeros_page.dart';
import 'presentation/pages/campanha_nova_page.dart';
import 'presentation/pages/campanhas_lista_page.dart';
import 'presentation/pages/estatisticas_page.dart';
import 'presentation/pages/gastos_page.dart';
import 'presentation/pages/departamentos_page.dart';
import 'presentation/pages/gestao_hub_page.dart';
import 'presentation/pages/integracoes_page.dart';
import 'presentation/pages/templates_page.dart';
import 'presentation/pages/uso_page.dart';

const _base = '/home/whatsapp-gestao';

final List<RouteBase> whatsappGestaoRotas = [
  GoRoute(path: _base, builder: (_, __) => const GestaoHubPage()),
  GoRoute(
    path: '$_base/campanhas',
    builder: (_, __) => const CampanhasListaPage(),
  ),
  GoRoute(
    path: '$_base/campanhas/nova',
    builder: (_, __) => const CampanhaNovaPage(),
  ),
  GoRoute(
    path: '$_base/campanhas/:id',
    builder: (_, state) => CampanhaDetalhePage(
      campanhaId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
    ),
  ),
  GoRoute(
    path: '$_base/estatisticas',
    builder: (_, __) => const EstatisticasPage(),
  ),
  GoRoute(path: '$_base/uso', builder: (_, __) => const UsoPage()),
  GoRoute(path: '$_base/gastos', builder: (_, __) => const GastosPage()),
  GoRoute(
    path: '$_base/departamentos',
    builder: (_, __) => const DepartamentosPage(),
  ),
  GoRoute(path: '$_base/templates', builder: (_, __) => const TemplatesPage()),
  GoRoute(
    path: '$_base/aprendizado',
    builder: (_, __) => const AprendizadoPage(),
  ),
  GoRoute(
    path: '$_base/integracoes',
    builder: (_, __) => const IntegracoesPage(),
  ),
  GoRoute(path: '$_base/bot', builder: (_, __) => const BotConfigPage()),
  GoRoute(path: '$_base/numeros', builder: (_, __) => const NumerosPage()),
  GoRoute(path: '$_base/canais', builder: (_, __) => const CanaisPage()),
];
