import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../data/models/demanda_model.dart';
import '../../data/models/demanda_vocab.dart';
import '../../domain/lista_logica.dart';
import 'demanda_chips.dart';

/// Card da Mesa: título, munícipe · bairro, uma linha do pedido, status +
/// prazo + responsável e o protocolo pequeno no rodapé.
class DemandaCard extends StatelessWidget {
  const DemandaCard({
    super.key,
    required this.demanda,
    required this.onTap,
    this.onLongPress,
    this.modoSelecao = false,
    this.selecionada = false,
  });

  final DemandaResumo demanda;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  /// Mostra o checkbox de seleção (ações em massa).
  final bool modoSelecao;
  final bool selecionada;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final d = demanda;
    final acento = d.ehSaude ? DemandaVocab.corSaude(context) : null;

    return Semantics(
      button: true,
      label:
          'Demanda ${d.protocolo}, ${d.titulo}, '
          '${DemandaVocab.status(d.status)}',
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(
            color: selecionada
                ? cs.primary
                : acento?.withValues(alpha: 0.45) ?? cs.outlineVariant,
            width: selecionada ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (modoSelecao) ...[
                  Padding(
                    padding: const EdgeInsets.only(right: 10, top: 2),
                    child: Icon(
                      selecionada
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: selecionada ? cs.primary : cs.outline,
                    ),
                  ),
                ],
                Expanded(child: _conteudo(context)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _conteudo(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final d = demanda;
    final municipe = linhaMunicipe(d);
    final pedido = linhaPedido(d);
    final resp = responsavelCurto(d);
    final discreto = tt.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          d.titulo,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        if (municipe != null) ...[
          const SizedBox(height: 2),
          Text(
            municipe,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: discreto,
          ),
        ],
        if (pedido != null) ...[
          const SizedBox(height: 4),
          Text(
            pedido,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tt.bodySmall,
          ),
        ],
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            DemandaStatusChip(d.status),
            if (d.ehSaude) const DemandaSaudeChip(),
            if (prioridadeEmDestaque(d.prioridade))
              DemandaPrioridadeChip(d.prioridade),
            DemandaPrazoLabel(d),
            if (resp != null)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.person_outline_rounded,
                    size: 14,
                    color: cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: 2),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 110),
                    child: Text(
                      resp,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tt.labelSmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              )
            else if (!d.encerrada)
              Text(
                'Sem responsável',
                style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          d.protocolo,
          style: tt.labelSmall?.copyWith(
            color: cs.onSurfaceVariant,
            fontSize: 10.5,
          ),
        ),
      ],
    );
  }
}
