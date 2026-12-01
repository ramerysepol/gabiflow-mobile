import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../agenda/presentation/providers/eventos_vinculados_providers.dart';
import '../../../agenda/presentation/widgets/eventos_vinculados_lista.dart';

/// Cartão "Agenda" da demanda: compromissos ligados a ela.
class DemandaAgendaCard extends ConsumerWidget {
  const DemandaAgendaCard({
    super.key,
    required this.demandaId,
    this.embutido = false,
  });
  final int demandaId;

  /// Dentro de uma seção recolhível: sem título nem espaçamento próprio.
  final bool embutido;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lista = EventosVinculadosLista(
      eventos: ref.watch(eventosDaDemandaProvider(demandaId)),
      aoTentarDeNovo: () => ref.invalidate(eventosDaDemandaProvider(demandaId)),
    );
    if (embutido) return lista;
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Agenda', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          lista,
        ],
      ),
    );
  }
}
