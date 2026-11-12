import 'package:flutter/material.dart';

import '../../data/models/alerta_painel_model.dart';
import '../../domain/formatos.dart';
import '../../domain/vocabulario.dart';
import 'chips_legislativo.dart';

IconData _icone(String tipo) => switch (tipo) {
  'pauta' => Icons.event_available_outlined,
  'votacao' => Icons.how_to_vote_outlined,
  'monitorado_proposicao' => Icons.person_search_outlined,
  'monitorado_emenda' => Icons.paid_outlined,
  'vinculo_pl' => Icons.link_rounded,
  'sync_erro' => Icons.warning_amber_rounded,
  _ => Icons.swap_horiz_rounded,
};

class AlertaTile extends StatelessWidget {
  const AlertaTile({
    super.key,
    required this.alerta,
    required this.onAbrir,
    required this.onMarcar,
  });
  final Alerta alerta;
  final VoidCallback onAbrir;
  final VoidCallback onMarcar;

  @override
  Widget build(BuildContext context) {
    final a = alerta;
    final cs = Theme.of(context).colorScheme;
    final cor = corDoTom(context, tomAlerta(a.tipo));
    final pequeno = Theme.of(
      context,
    ).textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant);
    return Container(
      color: a.lido ? null : cs.surfaceContainerHighest.withValues(alpha: 0.4),
      child: InkWell(
        onTap: onAbrir,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Badge(
                isLabelVisible: !a.lido,
                smallSize: 9,
                backgroundColor: cs.error,
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: cor.withValues(alpha: 0.14),
                  child: Icon(_icone(a.tipo), size: 18, color: cor),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      a.titulo,
                      style: TextStyle(
                        fontWeight: a.lido ? FontWeight.w400 : FontWeight.w700,
                        color: a.lido ? cs.onSurfaceVariant : null,
                      ),
                    ),
                    if (a.mensagem != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          a.mensagem!,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ChipLegislativo(
                          rotuloTipoAlerta(a.tipo),
                          tomAlerta(a.tipo),
                        ),
                        if (a.identificacao != null)
                          Text(
                            a.identificacao!,
                            style: pequeno?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        Text(tempoRelativo(a.criadoEm), style: pequeno),
                      ],
                    ),
                  ],
                ),
              ),
              if (!a.lido)
                IconButton(
                  tooltip: 'Marcar como lido',
                  onPressed: onMarcar,
                  icon: const Icon(Icons.check_rounded),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
