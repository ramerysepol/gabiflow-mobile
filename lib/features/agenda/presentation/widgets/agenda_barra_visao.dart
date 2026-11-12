import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../domain/visao_agenda.dart';

/// Alternador Mes/Semana/Dia/Lista e navegacao (anterior, hoje, proxima).
class AgendaBarraVisao extends StatelessWidget {
  const AgendaBarraVisao({
    super.key,
    required this.visao,
    required this.foco,
    required this.aoMudarVisao,
    required this.aoNavegar,
    required this.aoIrParaHoje,
  });

  final VisaoAgenda visao;
  final DateTime foco;
  final ValueChanged<VisaoAgenda> aoMudarVisao;
  final ValueChanged<int> aoNavegar;
  final VoidCallback aoIrParaHoje;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        0,
      ),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<VisaoAgenda>(
              showSelectedIcon: false,
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
              segments: [
                for (final v in VisaoAgenda.values)
                  ButtonSegment(value: v, label: Text(v.rotulo)),
              ],
              selected: {visao},
              onSelectionChanged: (s) => aoMudarVisao(s.first),
            ),
          ),
          if (visao != VisaoAgenda.mes)
            Row(
              children: [
                IconButton(
                  tooltip: 'Anterior',
                  onPressed: () => aoNavegar(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: Text(
                    tituloDaVisao(visao, foco),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                TextButton(onPressed: aoIrParaHoje, child: const Text('Hoje')),
                IconButton(
                  tooltip: 'Próximo',
                  onPressed: () => aoNavegar(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

String tituloDaVisao(VisaoAgenda v, DateTime foco) {
  switch (v) {
    case VisaoAgenda.dia:
      return DateFormat("EEEE, d 'de' MMMM", 'pt_BR').format(foco);
    case VisaoAgenda.semana:
    case VisaoAgenda.lista:
      final i = inicioDaSemana(foco);
      final f = somarDias(i, 6);
      final mesmoMes = i.month == f.month;
      final ini = DateFormat(mesmoMes ? 'd' : "d 'de' MMM", 'pt_BR').format(i);
      final fim = DateFormat("d 'de' MMM", 'pt_BR').format(f);
      return '$ini – $fim';
    case VisaoAgenda.mes:
      return DateFormat("MMMM 'de' yyyy", 'pt_BR').format(foco);
  }
}
