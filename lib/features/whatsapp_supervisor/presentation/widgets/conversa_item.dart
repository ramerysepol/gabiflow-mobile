import 'package:flutter/material.dart';

import '../../../../core/formatacao/data_hora.dart';
import '../../data/models/conversa_models.dart';
import '../../domain/supervisor_logica.dart';
import 'supervisor_cores.dart';

/// Linha da lista de conversas do supervisor. Suporta modo de selecao.
class ConversaItem extends StatelessWidget {
  const ConversaItem({
    super.key,
    required this.c,
    required this.selecionando,
    required this.selecionada,
    required this.aoTocar,
    required this.aoSegurar,
  });
  final ConversaSupervisor c;
  final bool selecionando;
  final bool selecionada;
  final VoidCallback aoTocar;
  final VoidCallback aoSegurar;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final previa = c.ultima?.previa ?? '';
    return Material(
      color: selecionada ? cs.primaryContainer.withValues(alpha: 0.45) : null,
      child: InkWell(
        onTap: aoTocar,
        onLongPress: aoSegurar,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (selecionando)
                Padding(
                  padding: const EdgeInsets.only(right: 10, top: 6),
                  child: Icon(
                    selecionada ? Icons.check_circle : Icons.circle_outlined,
                    color: selecionada ? cs.primary : cs.outline,
                  ),
                )
              else
                CircleAvatar(
                  radius: 20,
                  backgroundColor: cs.primaryContainer,
                  child: Text(
                    c.titulo.characters.first.toUpperCase(),
                    style: TextStyle(color: cs.onPrimaryContainer),
                  ),
                ),
              if (!selecionando) const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            c.titulo,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          _quando(c),
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                    if (previa.isNotEmpty)
                      Text(
                        '${c.ultima?.direcao == 'outbound' ? 'Atendente: ' : ''}$previa',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: cs.onSurfaceVariant),
                      ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Etiqueta(
                          rotuloStatus(c.status),
                          corStatus(context, c.status),
                        ),
                        if (c.prioridade >= 2)
                          Etiqueta(
                            rotuloPrioridade(c.prioridade),
                            corPerigo(context),
                          ),
                        if (c.slaViolado)
                          Etiqueta('SLA violado', corPerigo(context)),
                        if (c.sentimento != null && c.sentimento != 'unknown')
                          Etiqueta(
                            rotuloSentimento(c.sentimento),
                            corDoTom(context, tomSentimento(c.sentimento)),
                          ),
                        if (c.botEstado != null) Etiqueta('Bot', cs.tertiary),
                        if (c.naoLidas > 0)
                          Etiqueta('${c.naoLidas} não lidas', cs.primary),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        c.atendenteNome ?? 'Sem atendente',
                        if (c.departamento != null) c.departamento!,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _quando(ConversaSupervisor c) {
    final d = c.atualizadaEm;
    if (d == null) return '';
    final agora = DateTime.now();
    if (d.year == agora.year && d.month == agora.month && d.day == agora.day) {
      return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    }
    return formatarData(d).substring(0, 5);
  }
}
