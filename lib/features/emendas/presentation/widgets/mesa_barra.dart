import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../domain/emendas_vocabulario.dart';

/// Busca, alternância Kanban/Lista, ordenação e botão de filtros.
class MesaBarra extends StatelessWidget {
  const MesaBarra({
    super.key,
    required this.controlador,
    required this.aoBuscar,
    required this.kanban,
    required this.aoAlterarModo,
    required this.ordem,
    required this.aoOrdenar,
    required this.filtrosAtivos,
    required this.aoFiltrar,
  });

  final TextEditingController controlador;
  final ValueChanged<String> aoBuscar;
  final bool kanban;
  final ValueChanged<bool> aoAlterarModo;
  final String ordem;
  final ValueChanged<String> aoOrdenar;
  final int filtrosAtivos;
  final VoidCallback aoFiltrar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenH),
      child: Column(
        children: [
          TextField(
            controller: controlador,
            onChanged: aoBuscar,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Buscar por objeto, beneficiário, CNPJ, município…',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: controlador.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        controlador.clear();
                        aoBuscar('');
                      },
                    ),
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: true,
                    icon: Icon(Icons.view_kanban_outlined),
                    label: Text('Kanban'),
                  ),
                  ButtonSegment(
                    value: false,
                    icon: Icon(Icons.view_list_outlined),
                    label: Text('Lista'),
                  ),
                ],
                selected: {kanban},
                onSelectionChanged: (s) => aoAlterarModo(s.first),
              ),
              const Spacer(),
              if (!kanban)
                PopupMenuButton<String>(
                  tooltip: 'Ordenar',
                  icon: const Icon(Icons.sort),
                  initialValue: ordem,
                  onSelected: aoOrdenar,
                  itemBuilder: (_) => [
                    for (final e in ordensDestinacao.entries)
                      CheckedPopupMenuItem(
                        value: e.key,
                        checked: e.key == ordem,
                        child: Text(e.value),
                      ),
                  ],
                ),
              Badge(
                isLabelVisible: filtrosAtivos > 0,
                label: Text('$filtrosAtivos'),
                child: IconButton.outlined(
                  tooltip: 'Filtros',
                  onPressed: aoFiltrar,
                  icon: const Icon(Icons.tune),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
