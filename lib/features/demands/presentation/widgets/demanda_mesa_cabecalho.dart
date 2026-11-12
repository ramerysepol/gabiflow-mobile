import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/demanda_filtros.dart';

/// Título da Mesa com atalhos para Kanban e Painel e menu de ordenação.
class DemandaMesaCabecalho extends StatelessWidget {
  const DemandaMesaCabecalho({
    super.key,
    required this.ordem,
    required this.aoOrdenar,
    required this.aoSalvar,
  });

  final String ordem;
  final ValueChanged<String> aoOrdenar;
  final VoidCallback aoSalvar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Demandas',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          IconButton(
            tooltip: 'Kanban',
            icon: const Icon(Icons.view_kanban_outlined),
            onPressed: () => context.push('/home/demands/kanban'),
          ),
          IconButton(
            tooltip: 'Painel',
            icon: const Icon(Icons.insights_outlined),
            onPressed: () => context.push('/home/demands/painel'),
          ),
          PopupMenuButton<String>(
            tooltip: 'Ordenar e salvar filtro',
            icon: const Icon(Icons.sort_rounded),
            onSelected: (v) => v == '__salvar' ? aoSalvar() : aoOrdenar(v),
            itemBuilder: (_) => [
              for (final e in DemandaFiltros.ordens.entries)
                CheckedPopupMenuItem(
                  value: e.key,
                  checked: ordem == e.key,
                  child: Text(e.value),
                ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: '__salvar',
                child: Text('Salvar filtro atual…'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
