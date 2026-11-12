import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../domain/indicadores_agenda.dart';

/// Faixa de indicadores no topo da Agenda (como agenda-kpi-cards.tsx).
class AgendaIndicadores extends StatelessWidget {
  const AgendaIndicadores({super.key, required this.indicadores});

  final IndicadoresAgenda indicadores;

  @override
  Widget build(BuildContext context) {
    final i = indicadores;
    final itens = <_Item>[
      _Item('Hoje', i.hoje, Icons.today_rounded, const Color(0xFF3B82F6)),
      _Item(
        'Esta semana',
        i.semana,
        Icons.date_range_rounded,
        const Color(0xFF8B5CF6),
      ),
      _Item(
        'Este mês',
        i.mes,
        Icons.calendar_month_rounded,
        const Color(0xFFF59E0B),
      ),
      _Item(
        'Recorrentes',
        i.recorrentes,
        Icons.repeat_rounded,
        const Color(0xFFEC4899),
      ),
      _Item(
        'Sinc. Google',
        i.sincronizados,
        Icons.sync_rounded,
        const Color(0xFF10B981),
      ),
    ];
    return SizedBox(
      height: 62,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        itemCount: itens.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (_, k) => _Cartao(item: itens[k]),
      ),
    );
  }
}

class _Item {
  const _Item(this.rotulo, this.valor, this.icone, this.cor);
  final String rotulo;
  final int? valor;
  final IconData icone;
  final Color cor;
}

class _Cartao extends StatelessWidget {
  const _Cartao({required this.item});

  final _Item item;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: 124,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: item.cor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: item.cor.withValues(alpha: 0.30)),
      ),
      child: Row(
        children: [
          Icon(item.icone, size: 20, color: item.cor),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.rotulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10.5, color: cs.onSurfaceVariant),
                ),
                Text(
                  item.valor?.toString() ?? '—',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
