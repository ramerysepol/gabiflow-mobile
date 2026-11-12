import 'package:flutter/material.dart';

import '../../../../core/formatacao/moeda.dart';
import '../../data/models/lancamento_models.dart';
import '../../domain/formatos.dart';
import 'fin_chip.dart';
import 'fin_cores.dart';
import 'fin_estados.dart';

/// Linha da lista de lancamentos (com modo de selecao).
class LancamentoItem extends StatelessWidget {
  const LancamentoItem({
    super.key,
    required this.l,
    required this.onTap,
    this.onLongPress,
    this.selecionando = false,
    this.selecionado = false,
  });

  final LancamentoResumo l;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool selecionando;
  final bool selecionado;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final sinal = l.tipo == 'receita'
        ? '+'
        : l.tipo == 'estorno'
        ? '−'
        : '';
    final corValor = l.tipo == 'receita'
        ? corOk
        : l.tipo == 'estorno'
        ? corEstorno
        : null;
    final data = l.status == 'previsto'
        ? (l.vencimento != null ? 'vence ${dataBr(l.vencimento)}' : null)
        : (l.pagamento != null ? dataBr(l.pagamento) : null);
    return FinCartao(
      padding: 12,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onLongPress: onLongPress,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (selecionando)
              Padding(
                padding: const EdgeInsets.only(right: 8, top: 2),
                child: Icon(
                  selecionado
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked,
                  color: selecionado ? cs.primary : cs.outline,
                ),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.descricao,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      decoration: l.status == 'cancelado'
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      l.rubricaNome,
                      if (l.fornecedorNome != null) l.fornecedorNome!,
                      'comp. ${l.competenciaMes.substring(5)}/${l.competenciaMes.substring(0, 4)}',
                      ?data,
                    ].join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      ChipTipo(l.tipo),
                      ChipStatus(l.status),
                      if (l.tipo == 'despesa')
                        ChipComprovante(
                          tem: l.temComprovante,
                          exige: l.rubricaExigeComprovante,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$sinal${formatarMoeda(l.valor)}',
              style: tt.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: corValor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
