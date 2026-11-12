import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../data/models/agenda_status.dart';
import '../../data/models/agenda_tipos.dart';
import '../../domain/ocorrencias.dart';

/// Cartao de uma ocorrencia na lista (visao Mes e Lista).
class AgendaCartaoEvento extends StatelessWidget {
  const AgendaCartaoEvento({
    super.key,
    required this.ocorrencia,
    required this.aoTocar,
    required this.aoSegurar,
  });

  final Ocorrencia ocorrencia;
  final VoidCallback aoTocar;
  final VoidCallback aoSegurar;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    final evento = ocorrencia.evento;
    final tipo = agendaTipoDe(evento.type);
    final status = agendaStatusDe(evento.status);
    final cancelado = status?.valor == 'canceled';
    final miudo = tema.bodySmall?.copyWith(color: cs.onSurfaceVariant);

    final hora = DateFormat('HH:mm');
    final horario = ocorrencia.diaTodo
        ? 'Dia todo'
        : (ocorrencia.fim.isAfter(ocorrencia.inicio)
              ? '${hora.format(ocorrencia.inicio)} – ${hora.format(ocorrencia.fim)}'
              : hora.format(ocorrencia.inicio));

    return Opacity(
      opacity: cancelado ? 0.6 : 1,
      child: Card(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.card),
          onTap: aoTocar,
          onLongPress: aoSegurar,
          child: IntrinsicHeight(
            child: Row(
              children: [
                Container(
                  width: 4,
                  decoration: BoxDecoration(
                    color: tipo.cor,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(AppRadius.card),
                      bottomLeft: Radius.circular(AppRadius.card),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                evento.titulo,
                                style: tema.titleSmall?.copyWith(
                                  decoration: cancelado
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (ocorrencia.recorrente)
                              _icone(Icons.repeat_rounded, cs),
                            if (evento.privado)
                              _icone(Icons.lock_outline_rounded, cs),
                            if (evento.sincronizadoGoogle)
                              _icone(Icons.event_available_rounded, cs),
                            _Selo(
                              texto: agendaTipoRotuloCurto(evento.type),
                              cor: tipo.cor,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              ocorrencia.diaTodo
                                  ? Icons.today_rounded
                                  : Icons.schedule_rounded,
                              size: 14,
                              color: cs.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            Text(horario, style: miudo),
                            if (status != null &&
                                status.valor != agendaStatusPadrao) ...[
                              const SizedBox(width: 8),
                              _Selo(texto: status.rotulo, cor: status.cor),
                            ],
                          ],
                        ),
                        if (evento.location != null &&
                            evento.location!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                Icons.place_rounded,
                                size: 14,
                                color: cs.onSurfaceVariant,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  evento.location!,
                                  style: miudo,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: cs.onSurfaceVariant,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _icone(IconData i, ColorScheme cs) => Padding(
    padding: const EdgeInsets.only(right: 4),
    child: Icon(i, size: 13, color: cs.onSurfaceVariant),
  );
}

class _Selo extends StatelessWidget {
  const _Selo({required this.texto, required this.cor});

  final String texto;
  final Color cor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: cor.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(AppRadius.full),
    ),
    child: Text(
      texto,
      style: TextStyle(color: cor, fontSize: 10, fontWeight: FontWeight.bold),
    ),
  );
}
