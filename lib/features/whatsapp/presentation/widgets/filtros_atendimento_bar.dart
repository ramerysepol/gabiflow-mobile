import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/central_providers.dart';

/// Filtros discretos da lista: Todas / Minhas / Não atribuídas
/// (`assigned=mine|unassigned`) e departamento (`department=`). A web monta
/// esses parametros (central/page.tsx); aqui ficam expostos como chips.
class FiltrosAtendimentoBar extends ConsumerWidget {
  const FiltrosAtendimentoBar({super.key});

  static const _atribuicoes = [
    ('all', 'Todas'),
    ('mine', 'Minhas'),
    ('unassigned', 'Não atribuídas'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(conversasProvider);
    final notifier = ref.read(conversasProvider.notifier);
    final deptos = ref.watch(departamentosProvider).valueOrNull ?? const [];
    final nomes = {for (final d in deptos) d.nome}.toList()..sort();
    final deptoAtual = estado.filtroDepartamento;

    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          for (final (valor, rotulo) in _atribuicoes)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: ChoiceChip(
                label: Text(rotulo),
                selected: estado.filtroAtribuicao == valor,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => notifier.setFiltrosAtendimento(
                  atribuicao: valor,
                  departamento: deptoAtual,
                ),
              ),
            ),
          if (nomes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: PopupMenuButton<String>(
                tooltip: 'Filtrar por departamento',
                onSelected: (v) => notifier.setFiltrosAtendimento(
                  atribuicao: estado.filtroAtribuicao,
                  departamento: v.isEmpty ? null : v,
                ),
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: '',
                    child: Text('Todos os departamentos'),
                  ),
                  for (final n in nomes)
                    PopupMenuItem(value: n, child: Text(n)),
                ],
                child: Chip(
                  avatar: const Icon(Icons.groups_2_outlined, size: 16),
                  label: Text(deptoAtual ?? 'Departamento'),
                  deleteIcon: deptoAtual != null
                      ? const Icon(Icons.close, size: 14)
                      : const Icon(Icons.arrow_drop_down, size: 18),
                  onDeleted: deptoAtual != null
                      ? () => notifier.setFiltrosAtendimento(
                          atribuicao: estado.filtroAtribuicao,
                          departamento: null,
                        )
                      : null,
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
