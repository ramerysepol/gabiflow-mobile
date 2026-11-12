import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../domain/ocorrencias.dart';
import '../../domain/visao_agenda.dart';
import 'agenda_cartao_evento.dart';

/// Visao Lista: agenda corrida da semana, agrupada por dia (listWeek).
class AgendaListaCorrida extends StatelessWidget {
  const AgendaListaCorrida({
    super.key,
    required this.dias,
    required this.porDia,
    required this.aoAbrir,
    required this.aoSegurar,
  });

  final List<DateTime> dias;
  final Map<DateTime, List<Ocorrencia>> porDia;
  final void Function(Ocorrencia) aoAbrir;
  final void Function(Ocorrencia) aoSegurar;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final comEventos = dias.where(
      (d) => (porDia[apenasDia(d)] ?? const []).isNotEmpty,
    );
    if (comEventos.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(top: AppSpacing.lg),
        child: AppEmptyState(
          title: 'Sem compromissos',
          subtitle: 'Nada agendado nesta semana.',
        ),
      );
    }
    final hoje = apenasDia(DateTime.now());
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final d in comEventos) ...[
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md, bottom: 6),
              child: Text(
                (apenasDia(d) == hoje ? 'Hoje, ' : '') +
                    DateFormat("EEEE, d 'de' MMMM", 'pt_BR').format(d),
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(color: cs.primary),
              ),
            ),
            for (final o in porDia[apenasDia(d)]!)
              AgendaCartaoEvento(
                ocorrencia: o,
                aoTocar: () => aoAbrir(o),
                aoSegurar: () => aoSegurar(o),
              ),
          ],
        ],
      ),
    );
  }
}
