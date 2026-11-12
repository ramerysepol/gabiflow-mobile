import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../data/models/demanda_extras.dart';

/// Campo de busca da Mesa com botão de filtros (badge com a contagem ativa).
class DemandaMesaBusca extends StatelessWidget {
  const DemandaMesaBusca({
    super.key,
    required this.controlador,
    required this.filtros,
    required this.aoBuscar,
    required this.aoLimpar,
    required this.aoFiltrar,
  });

  final TextEditingController controlador;
  final DemandaFiltros filtros;
  final ValueChanged<String> aoBuscar;
  final VoidCallback aoLimpar;
  final VoidCallback aoFiltrar;

  @override
  Widget build(BuildContext context) {
    final ativos = filtros.ativos;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controlador,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Buscar por título, protocolo ou munícipe',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.control),
                ),
                suffixIcon: filtros.busca.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        tooltip: 'Limpar busca',
                        onPressed: aoLimpar,
                      ),
              ),
              onChanged: aoBuscar,
            ),
          ),
          IconButton(
            tooltip: 'Filtros',
            onPressed: aoFiltrar,
            icon: Badge(
              isLabelVisible: ativos > 0,
              label: Text('$ativos'),
              child: const Icon(Icons.tune_rounded),
            ),
          ),
        ],
      ),
    );
  }
}
