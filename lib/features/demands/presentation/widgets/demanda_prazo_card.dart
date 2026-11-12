import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/design_tokens.dart';

/// Cartão do prazo (SLA) calculado, com ajuste manual.
class DemandaPrazoCard extends StatelessWidget {
  const DemandaPrazoCard({
    super.key,
    required this.prazo,
    required this.dias,
    required this.manual,
    required this.aoAlterar,
    required this.aoRestaurar,
  });

  final DateTime prazo;
  final int dias;
  final bool manual;
  final VoidCallback aoAlterar;
  final VoidCallback aoRestaurar;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final fmt = DateFormat('dd/MM/yyyy').format(prazo);
    final texto = dias <= 0
        ? 'Vence hoje — $fmt'
        : 'Vence em $dias ${dias == 1 ? 'dia' : 'dias'} — $fmt';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Row(
        children: [
          Icon(Icons.event_outlined, color: cs.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Prazo (SLA)', style: tt.labelMedium),
                Text(texto, style: tt.bodyMedium),
                if (manual)
                  Text(
                    'Definido manualmente',
                    style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          TextButton(onPressed: aoAlterar, child: const Text('Alterar')),
          if (manual)
            IconButton(
              tooltip: 'Voltar ao prazo automático',
              icon: const Icon(Icons.restart_alt_rounded),
              onPressed: aoRestaurar,
            ),
        ],
      ),
    );
  }
}
