import 'package:flutter/material.dart';

import '../../data/models/resumo_models.dart';
import 'supervisor_cores.dart';

/// Grade de KPIs do dia. Os tres primeiros abrem a lista ja filtrada.
class KpisSupervisor extends StatelessWidget {
  const KpisSupervisor({super.key, required this.m, required this.aoFiltrar});
  final MetricasResumo m;
  final void Function(String status) aoFiltrar;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final itens = <(String, int, IconData, Color, String?)>[
      (
        'Aguardando',
        m.aguardando,
        Icons.schedule_rounded,
        corAviso(context),
        'waiting',
      ),
      (
        'Ativas',
        m.ativas,
        Icons.chat_bubble_outline_rounded,
        cs.primary,
        'active',
      ),
      (
        'Finalizadas hoje',
        m.fechadasHoje,
        Icons.check_circle_outline_rounded,
        corSucesso(context),
        'closed',
      ),
      (
        'Atendentes',
        m.atendentesAtivos,
        Icons.groups_outlined,
        cs.tertiary,
        null,
      ),
      (
        'Recebidas hoje',
        m.recebidasHoje,
        Icons.south_west_rounded,
        cs.secondary,
        null,
      ),
      (
        'Enviadas hoje',
        m.enviadasHoje,
        Icons.north_east_rounded,
        cs.secondary,
        null,
      ),
      (
        'Finalizadas na semana',
        m.fechadasSemana,
        Icons.done_all_rounded,
        cs.onSurfaceVariant,
        null,
      ),
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 2.1,
      children: [
        for (final (rotulo, valor, icone, cor, status) in itens)
          Card(
            margin: EdgeInsets.zero,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: status == null ? null : () => aoFiltrar(status),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Icon(icone, color: cor, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$valor',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            rotulo,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: cs.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
