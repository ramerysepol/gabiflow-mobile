import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../data/models/destinacao_modelos.dart';
import 'cartao_destinacao.dart';

/// Lista paginada (rolagem infinita) de destinações.
class MesaLista extends StatelessWidget {
  const MesaLista({
    super.key,
    required this.itens,
    required this.total,
    required this.controlador,
    required this.carregandoMais,
    required this.aoMover,
  });

  final List<DestinacaoResumo> itens;
  final int total;
  final ScrollController controlador;
  final bool carregandoMais;

  /// Nulo quando o usuário não pode editar.
  final void Function(DestinacaoResumo d)? aoMover;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListView.separated(
      controller: controlador,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenH,
        8,
        AppSpacing.screenH,
        96,
      ),
      itemCount: itens.length + 1,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        if (i == itens.length) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Center(
              child: carregandoMais
                  ? const CircularProgressIndicator(strokeWidth: 2)
                  : Text(
                      'Mostrando ${itens.length} de $total',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
            ),
          );
        }
        final d = itens[i];
        return CartaoDestinacao(
          d: d,
          aoTocar: () => context.push('/home/emendas/destinacoes/${d.id}'),
          aoMover: aoMover == null ? null : () => aoMover!(d),
        );
      },
    );
  }
}
