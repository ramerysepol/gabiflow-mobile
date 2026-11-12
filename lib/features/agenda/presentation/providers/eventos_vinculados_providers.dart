import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/ocorrencias.dart';
import '../../domain/ordenacao_eventos.dart';
import 'event_provider.dart';

/// Eventos ligados a um munícipe (`?eleitor_id=`): próximos e passados recentes.
final eventosDoMunicipeProvider = FutureProvider.autoDispose
    .family<List<Ocorrencia>, int>((ref, eleitorId) async {
      final r = await ref
          .watch(eventDataSourceProvider)
          .getEvents(eleitorId: eleitorId);
      return ordenarOcorrenciasVinculadas(r.items, DateTime.now());
    });

/// Eventos ligados a uma demanda (`?demanda_id=`).
final eventosDaDemandaProvider = FutureProvider.autoDispose
    .family<List<Ocorrencia>, int>((ref, demandaId) async {
      final r = await ref
          .watch(eventDataSourceProvider)
          .getEvents(demandaId: demandaId);
      return ordenarOcorrenciasVinculadas(r.items, DateTime.now());
    });
