import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../agenda/domain/parametros_novo_evento.dart';
import '../../../agenda/presentation/providers/eventos_vinculados_providers.dart';
import '../../../agenda/presentation/widgets/eventos_vinculados_lista.dart';
import '../../data/models/demanda_model.dart';

/// Ação "Agendar": abre o formulário do compromisso já com a demanda (e o
/// munícipe dela) vinculados.
class DemandaAcaoAgendar extends StatelessWidget {
  const DemandaAcaoAgendar({super.key, required this.demanda});
  final DemandaDetalhe demanda;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () => context.push(
        rotaNovoEvento(
          demandaId: demanda.id,
          demandaTitulo: demanda.titulo,
          eleitorId: demanda.municipe?.id,
          eleitorNome: demanda.municipe?.nome,
          titulo: demanda.titulo,
        ),
      ),
      icon: const Icon(Icons.event_rounded, size: 18),
      label: const Text('Agendar'),
    );
  }
}

/// Cartão "Agenda" da demanda: compromissos ligados a ela.
class DemandaAgendaCard extends ConsumerWidget {
  const DemandaAgendaCard({super.key, required this.demandaId});
  final int demandaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Agenda', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          EventosVinculadosLista(
            eventos: ref.watch(eventosDaDemandaProvider(demandaId)),
            aoTentarDeNovo: () =>
                ref.invalidate(eventosDaDemandaProvider(demandaId)),
          ),
        ],
      ),
    );
  }
}
