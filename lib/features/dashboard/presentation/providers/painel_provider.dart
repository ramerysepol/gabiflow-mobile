import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/painel_modelos.dart';
import '../../domain/periodo_painel.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import 'dashboard_provider.dart';

/// Periodo escolhido no seletor do Inicio.
final periodoPainelProvider = StateProvider<PeriodoPainel>(
  (ref) => PeriodoPainel.mes,
);

/// Pagina da distribuicao geografica (10 cidades por pagina).
final paginaGeograficaProvider = StateProvider<int>((ref) => 1);

/// `data.panel` do periodo/pagina escolhidos. Ao trocar de periodo ou pagina
/// o Riverpod mantem o valor anterior enquanto recarrega (sem piscar).
final painelProvider = FutureProvider<PainelDashboard>((ref) async {
  final periodo = ref.watch(periodoPainelProvider);
  final pagina = ref.watch(paginaGeograficaProvider);
  ref.watch(authProvider.select((s) => s.user?.id));
  // Invalidar o resumo (pull-to-refresh, volta ao app) recarrega o painel.
  ref.watch(dashboardStatsProvider);
  return ref
      .watch(dashboardDataSourceProvider)
      .getPanel(period: periodo.valorApi, geoPage: pagina);
});
