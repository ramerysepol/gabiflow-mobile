import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/formatacao/data_hora.dart';
import '../../domain/operacao_longa.dart';
import '../../data/models/destinacao_detalhe_modelos.dart';
import '../../domain/emendas_vocabulario.dart';
import '../providers/emendas_providers.dart';
import 'emendas_comuns.dart';
import 'prazo_visual_chip.dart';
import 'sheet_novo_prazo.dart';

/// Prazos da destinação: listar, criar, concluir/reabrir e excluir.
class DetalhePrazos extends ConsumerWidget {
  const DetalhePrazos({
    super.key,
    required this.emendaId,
    this.destinacaoId,
    required this.prazos,
    required this.podeEditar,
    required this.aoAlterar,
  });

  final int emendaId;

  /// Nulo quando a lista é a do envelope (prazo sem destinação).
  final int? destinacaoId;
  final List<PrazoEmenda> prazos;
  final bool podeEditar;
  final VoidCallback aoAlterar;

  Future<void> _executar(
    BuildContext context,
    Future<void> Function() acao,
    String ok,
  ) async {
    try {
      await acao();
      aoAlterar();
      if (context.mounted) avisar(context, ok);
    } catch (e) {
      if (context.mounted) avisar(context, mensagemErroEmenda(e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ds = ref.read(emendasDataSourceProvider);
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final lista = [...prazos]
      ..sort((a, b) {
        final c = (a.concluido ? 1 : 0) - (b.concluido ? 1 : 0);
        return c != 0
            ? c
            : (a.data ?? DateTime(2100)).compareTo(b.data ?? DateTime(2100));
      });
    return CartaoSecao(
      titulo: 'Prazos (${lista.length})',
      icone: Icons.event_outlined,
      acao: podeEditar
          ? TextButton.icon(
              onPressed: () async {
                final criou = await mostrarSheetNovoPrazo(
                  context,
                  emendaId: emendaId,
                  destinacaoId: destinacaoId,
                );
                if (criou) {
                  aoAlterar();
                  if (context.mounted) avisar(context, 'Prazo criado');
                }
              },
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Novo prazo'),
            )
          : null,
      child: lista.isEmpty
          ? const VazioCartao('Nenhum prazo cadastrado.')
          : Column(
              children: [
                for (final p in lista)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        PrazoVisualChip(prazo: p),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.descricao,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: tt.bodyMedium?.copyWith(
                                  decoration: p.concluido
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              Text(
                                '${rotulo(rotuloTipoPrazo, p.tipo)} · ${formatarData(p.data)}',
                                style: tt.bodySmall?.copyWith(
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (podeEditar) ...[
                          IconButton(
                            tooltip: p.concluido ? 'Reabrir' : 'Concluir',
                            icon: Icon(
                              p.concluido
                                  ? Icons.undo
                                  : Icons.check_circle_outline,
                            ),
                            onPressed: () => _executar(
                              context,
                              () => ds.atualizarPrazo(emendaId, p.id, {
                                'concluido': !p.concluido,
                              }),
                              p.concluido
                                  ? 'Prazo reaberto'
                                  : 'Prazo concluído',
                            ),
                          ),
                          IconButton(
                            tooltip: 'Excluir prazo',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _executar(
                              context,
                              () => ds.excluirPrazo(emendaId, p.id),
                              'Prazo excluído',
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
