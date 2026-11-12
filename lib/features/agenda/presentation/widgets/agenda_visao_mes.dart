import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../domain/ocorrencias.dart';
import 'agenda_cartao_evento.dart';

/// Visao Mes: calendario mensal e, abaixo, a lista do dia selecionado.
class AgendaVisaoMes extends ConsumerWidget {
  const AgendaVisaoMes({
    super.key,
    required this.foco,
    required this.diaSelecionado,
    required this.ocorrenciasDoDia,
    required this.aoSelecionar,
    required this.aoMudarMes,
    required this.aoAbrir,
    required this.aoSegurar,
  });

  final DateTime foco;
  final DateTime diaSelecionado;
  final List<Ocorrencia> Function(DateTime) ocorrenciasDoDia;
  final void Function(DateTime selecionado) aoSelecionar;
  final void Function(DateTime novoFoco) aoMudarMes;
  final void Function(Ocorrencia) aoAbrir;
  final void Function(Ocorrencia) aoSegurar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final doDia = ocorrenciasDoDia(diaSelecionado);
    final podeCriar = ref.watch(temPermissaoProvider(Permissoes.agendaCriar));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TableCalendar<Ocorrencia>(
          firstDay: DateTime(2020),
          lastDay: DateTime(2035),
          focusedDay: foco,
          selectedDayPredicate: (d) => isSameDay(d, diaSelecionado),
          eventLoader: ocorrenciasDoDia,
          startingDayOfWeek: StartingDayOfWeek.sunday,
          calendarFormat: CalendarFormat.month,
          availableCalendarFormats: const {CalendarFormat.month: 'Mês'},
          onDaySelected: (selecionado, _) => aoSelecionar(selecionado),
          onPageChanged: aoMudarMes,
          calendarStyle: CalendarStyle(
            markerDecoration: BoxDecoration(
              color: cs.primary,
              shape: BoxShape.circle,
            ),
            selectedDecoration: BoxDecoration(
              color: cs.primary,
              shape: BoxShape.circle,
            ),
            todayDecoration: BoxDecoration(
              color: cs.primaryContainer,
              shape: BoxShape.circle,
            ),
            todayTextStyle: TextStyle(color: cs.onPrimaryContainer),
          ),
          headerStyle: const HeaderStyle(
            formatButtonVisible: false,
            titleCentered: true,
          ),
          locale: 'pt_BR',
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Text(
            _titulo(diaSelecionado),
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(color: cs.primary),
          ),
        ),
        if (doDia.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Center(
              child: AppEmptyState(
                title: 'Sem compromissos',
                // Quem nao pode criar nao ve o botao "+"; nao mandar tocar nele.
                subtitle: podeCriar
                    ? 'Nenhum compromisso para este dia.\nToque em + para criar.'
                    : 'Nenhum compromisso para este dia.',
              ),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Column(
              children: [
                for (final o in doDia)
                  AgendaCartaoEvento(
                    ocorrencia: o,
                    aoTocar: () => aoAbrir(o),
                    aoSegurar: () => aoSegurar(o),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  String _titulo(DateTime d) {
    final agora = DateTime.now();
    if (isSameDay(d, agora)) return 'Hoje';
    if (isSameDay(d, agora.add(const Duration(days: 1)))) return 'Amanhã';
    return DateFormat("EEEE, d 'de' MMMM", 'pt_BR').format(d);
  }
}
