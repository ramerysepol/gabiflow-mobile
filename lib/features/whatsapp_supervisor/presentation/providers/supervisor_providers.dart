import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/datasources/supervisor_datasource.dart';
import '../../data/models/conversa_models.dart';
import '../../data/models/detalhe_models.dart';
import '../../data/models/metricas_v2_models.dart';
import '../../data/models/resumo_models.dart';

final supervisorDataSourceProvider = Provider<SupervisorDataSource>(
  (ref) => SupervisorDataSource(ref.watch(apiClientProvider)),
);

/// Limite de espera (minutos) da lista "sem resposta" — o mesmo da web.
const int minutosSemResposta = 15;

final resumoSupervisorProvider = FutureProvider.autoDispose<ResumoSupervisor>(
  (ref) => ref.watch(supervisorDataSourceProvider).resumo(),
);

final metricasV2Provider = FutureProvider.autoDispose<MetricasV2>(
  (ref) => ref.watch(supervisorDataSourceProvider).metricasV2(),
);

final pendentesRespostaProvider =
    FutureProvider.autoDispose<List<PendenteResposta>>(
      (ref) => ref
          .watch(supervisorDataSourceProvider)
          .pendentes(minutos: minutosSemResposta),
    );

final totalComBotProvider = FutureProvider.autoDispose<int>(
  (ref) => ref.watch(supervisorDataSourceProvider).totalComBot(),
);

final detalheConversaProvider = FutureProvider.autoDispose
    .family<DetalheConversa, int>(
      (ref, id) => ref.watch(supervisorDataSourceProvider).detalhe(id),
    );

/// Recarrega tudo que o painel mostra (puxar para atualizar / timer de 60s).
void atualizarPainel(WidgetRef ref) {
  ref.invalidate(resumoSupervisorProvider);
  ref.invalidate(metricasV2Provider);
  ref.invalidate(pendentesRespostaProvider);
  ref.invalidate(totalComBotProvider);
}

/// Atendentes que podem receber conversas (mesma lista dos dialogos da web,
/// devolvida pela rota de conversas).
final atendentesDisponiveisProvider =
    FutureProvider.autoDispose<List<AtendenteOpcao>>((ref) async {
      final p = await ref.watch(supervisorDataSourceProvider).conversas({
        'limit': 1,
        'offset': 0,
      });
      return p.atendentes;
    });
