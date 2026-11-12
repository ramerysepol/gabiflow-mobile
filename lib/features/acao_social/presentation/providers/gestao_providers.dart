import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';
import '../../data/datasources/acao_social_gestao_datasource.dart';
import '../../data/models/acao_social_models.dart';
import '../../data/models/gestao_models.dart';
import 'acao_social_providers.dart';

final acaoSocialGestaoDataSourceProvider = Provider<AcaoSocialGestaoDataSource>(
  (ref) {
    return AcaoSocialGestaoDataSource(ref.watch(apiClientProvider));
  },
);

/// TODOS os eventos (ativos, finalizados e cancelados), como a tela de
/// configuracoes do painel (GET /events sem filtro de status).
final eventosGestaoProvider =
    FutureProvider.autoDispose<List<EventoAcaoSocial>>((ref) {
      return ref.watch(acaoSocialDataSourceProvider).listarEventos();
    });

/// Catalogo completo (ativas e inativas) para a tela de especialidades.
final catalogoCompletoProvider =
    FutureProvider.autoDispose<List<EspecialidadeCatalogo>>((ref) {
      return ref.watch(acaoSocialGestaoDataSourceProvider).listarCatalogo();
    });

/// Catalogo so com ativas — base do formulario de evento (vagas).
final catalogoAtivasProvider =
    FutureProvider.autoDispose<List<EspecialidadeCatalogo>>((ref) {
      return ref
          .watch(acaoSocialGestaoDataSourceProvider)
          .listarCatalogo(apenasAtivas: true);
    });

final qrConfigEventoProvider = FutureProvider.autoDispose
    .family<EventoQrConfig, String>((ref, id) {
      return ref.watch(acaoSocialGestaoDataSourceProvider).obterQrConfig(id);
    });

final templatesMetaProvider = FutureProvider.autoDispose<List<TemplateMeta>>((
  ref,
) {
  return ref.watch(acaoSocialGestaoDataSourceProvider).listarTemplatesMeta();
});

/// Recarrega tudo que depende do conjunto/estado dos eventos.
void invalidarEventos(Ref ref, [String? eventoId]) =>
    _invalidar(ref.invalidate, eventoId);

void invalidarEventosWidget(WidgetRef ref, [String? eventoId]) =>
    _invalidar(ref.invalidate, eventoId);

void _invalidar(void Function(ProviderOrFamily) inv, String? eventoId) {
  inv(eventosGestaoProvider);
  inv(eventosAcaoSocialProvider);
  if (eventoId != null) {
    inv(eventoAcaoSocialProvider(eventoId));
    inv(especialidadesEventoProvider(eventoId));
    inv(qrConfigEventoProvider(eventoId));
  }
}
