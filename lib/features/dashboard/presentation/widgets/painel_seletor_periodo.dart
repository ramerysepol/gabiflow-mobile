import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/periodo_painel.dart';
import '../providers/painel_provider.dart';

/// Seletor de periodo (semana, mes, trimestre, ano).
class PainelSeletorPeriodo extends ConsumerWidget {
  const PainelSeletorPeriodo({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final atual = ref.watch(periodoPainelProvider);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final p in PeriodoPainel.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(p.rotulo),
                selected: p == atual,
                visualDensity: VisualDensity.compact,
                onSelected: (_) {
                  ref.read(periodoPainelProvider.notifier).state = p;
                },
              ),
            ),
        ],
      ),
    );
  }
}
