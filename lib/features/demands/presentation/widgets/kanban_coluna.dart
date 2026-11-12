import 'package:flutter/material.dart';

import '../../data/models/demanda_model.dart';
import '../../data/models/demanda_vocab.dart';
import '../../domain/kanban_logica.dart';
import 'demanda_card.dart';

/// Uma coluna do Kanban: cabeçalho colorido com contador, cartões arrastáveis
/// e alvo de soltura. Mover também é possível pelo menu "Mover para…".
class KanbanColuna extends StatelessWidget {
  const KanbanColuna({
    super.key,
    required this.status,
    required this.itens,
    required this.total,
    required this.onAbrir,
    required this.onMover,
    required this.onAtualizar,
  });

  final String status;
  final List<DemandaResumo> itens;
  final int total;
  final void Function(DemandaResumo) onAbrir;
  final void Function(DemandaResumo, String) onMover;
  final Future<void> Function() onAtualizar;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cor = DemandaVocab.corStatus(context, status);
    final restantes = restantesNaColuna(total, itens.length);

    return DragTarget<DemandaResumo>(
      onWillAcceptWithDetails: (d) => d.data.status != status,
      onAcceptWithDetails: (d) => onMover(d.data, status),
      builder: (context, candidatos, _) {
        final alvo = candidatos.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: alvo ? cor.withValues(alpha: 0.12) : cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: alvo ? cor : cs.outlineVariant,
              width: alvo ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              _Cabecalho(status: status, cor: cor, total: total),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: onAtualizar,
                  child: itens.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(24),
                              child: Center(
                                child: Text(
                                  'Nenhuma demanda',
                                  style: TextStyle(color: cs.onSurfaceVariant),
                                ),
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(8),
                          itemCount: itens.length + (restantes > 0 ? 1 : 0),
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            if (i >= itens.length) {
                              return Padding(
                                padding: const EdgeInsets.all(8),
                                child: Text(
                                  '+ $restantes não exibidas '
                                  '(use a Mesa para ver todas)',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: cs.onSurfaceVariant),
                                ),
                              );
                            }
                            return _Cartao(
                              d: itens[i],
                              onAbrir: onAbrir,
                              onMover: onMover,
                            );
                          },
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Cabecalho extends StatelessWidget {
  const _Cabecalho({
    required this.status,
    required this.cor,
    required this.total,
  });

  final String status;
  final Color cor;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              DemandaVocab.status(status),
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: cor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$total',
              style: TextStyle(color: cor, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _Cartao extends StatelessWidget {
  const _Cartao({
    required this.d,
    required this.onAbrir,
    required this.onMover,
  });

  final DemandaResumo d;
  final void Function(DemandaResumo) onAbrir;
  final void Function(DemandaResumo, String) onMover;

  @override
  Widget build(BuildContext context) {
    final card = DemandaCard(demanda: d, onTap: () => onAbrir(d));
    return LongPressDraggable<DemandaResumo>(
      data: d,
      feedback: Material(
        color: Colors.transparent,
        child: Opacity(
          opacity: 0.9,
          child: SizedBox(
            width: MediaQuery.sizeOf(context).width * 0.7,
            child: card,
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.3, child: card),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          card,
          Align(
            alignment: Alignment.centerRight,
            child: PopupMenuButton<String>(
              tooltip: 'Mover para…',
              onSelected: (s) => onMover(d, s),
              itemBuilder: (_) => [
                for (final s in DemandaVocab.statusLista)
                  if (s != d.status)
                    PopupMenuItem(
                      value: s,
                      child: Text('Mover para ${DemandaVocab.status(s)}'),
                    ),
              ],
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.drive_file_move_outline, size: 16),
                    SizedBox(width: 4),
                    Text('Mover para…', style: TextStyle(fontSize: 12)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
