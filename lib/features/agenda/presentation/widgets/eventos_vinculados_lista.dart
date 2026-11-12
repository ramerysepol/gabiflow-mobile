import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../data/models/agenda_tipos.dart';
import '../../domain/ocorrencias.dart';
import '../../domain/mensagens_erro_agenda.dart';

/// Lista compacta de compromissos (ficha do munícipe e detalhe da demanda).
/// Toque abre `/home/agenda/<id>`.
class EventosVinculadosLista extends StatelessWidget {
  const EventosVinculadosLista({
    super.key,
    required this.eventos,
    required this.aoTentarDeNovo,
    this.vazioTexto = 'Nenhum compromisso agendado',
  });

  final AsyncValue<List<Ocorrencia>> eventos;
  final VoidCallback aoTentarDeNovo;
  final String vazioTexto;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return eventos.when(
      loading: () => ShimmerSkeleton.card(height: 64),
      error: (e, _) => Card(
        child: ListTile(
          dense: true,
          leading: Icon(Icons.cloud_off_rounded, color: cs.error, size: 20),
          title: Text(
            'Não foi possível carregar a agenda',
            style: tt.bodyMedium,
          ),
          subtitle: Text(mensagemErroAgenda(e)),
          trailing: TextButton(
            onPressed: aoTentarDeNovo,
            child: const Text('Tentar'),
          ),
        ),
      ),
      data: (lista) {
        if (lista.isEmpty) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Icon(
                    Icons.event_busy_outlined,
                    size: 20,
                    color: cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    vazioTexto,
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          );
        }
        final agora = DateTime.now();
        return Card(
          child: Column(
            children: [
              for (final (i, e) in lista.indexed) ...[
                _Linha(ocorrencia: e, agora: agora),
                if (i < lista.length - 1) const Divider(height: 1, indent: 48),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _Linha extends StatelessWidget {
  const _Linha({required this.ocorrencia, required this.agora});
  final Ocorrencia ocorrencia;
  final DateTime agora;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final evento = ocorrencia.evento;
    final passado = ocorrencia.fim.isBefore(agora);
    final quando = DateFormat(
      evento.diaTodo ? 'dd/MM/yyyy' : 'dd/MM/yyyy HH:mm',
    ).format(ocorrencia.inicio);
    final tipo = agendaTipoDe(evento.type);
    return ListTile(
      dense: true,
      leading: Icon(
        Icons.event_rounded,
        size: 20,
        color: passado ? cs.onSurfaceVariant : tipo.cor,
      ),
      title: Text(
        evento.titulo,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: tt.bodyMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: passado ? cs.onSurfaceVariant : null,
        ),
      ),
      subtitle: Text(
        [
          quando,
          tipo.rotulo,
          if (ocorrencia.recorrente) 'Recorrente',
          if (passado) 'Realizado',
        ].where((e) => e.isNotEmpty).join(' · '),
        style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
      ),
      trailing: const Icon(Icons.chevron_right_rounded, size: 18),
      onTap: () => context.push('/home/agenda/${evento.id}'),
    );
  }
}
