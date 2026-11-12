// Rotas do Painel do Supervisor de atendimento (/home/whatsapp-supervisor/...).
//
// PADRAO (igual a emendas_rotas.dart): caminhos ABSOLUTOS, sem aninhar,
// estaticas antes da dinamica (':id'). app_router.dart so inclui
// [whatsappSupervisorRotas]; novas telas entram aqui.
import 'package:go_router/go_router.dart';

import 'presentation/pages/supervisor_auditoria_page.dart';
import 'presentation/pages/supervisor_conversa_page.dart';
import 'presentation/pages/supervisor_conversas_page.dart';
import 'presentation/pages/supervisor_painel_page.dart';

final List<RouteBase> whatsappSupervisorRotas = [
  GoRoute(
    path: '/home/whatsapp-supervisor',
    builder: (_, __) => const SupervisorPainelPage(),
  ),
  GoRoute(
    path: '/home/whatsapp-supervisor/conversas',
    builder: (_, __) => const SupervisorConversasPage(),
  ),
  GoRoute(
    path: '/home/whatsapp-supervisor/auditoria',
    builder: (_, __) => const SupervisorAuditoriaPage(),
  ),
  GoRoute(
    path: '/home/whatsapp-supervisor/conversas/:id',
    builder: (_, state) => SupervisorConversaPage(
      conversaId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
    ),
  ),
];
