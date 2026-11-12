import 'package:flutter/material.dart';

/// Cabeçalho do modo de seleção da Mesa: contador, selecionar todas, cancelar.
class DemandaSelecaoCabecalho extends StatelessWidget {
  const DemandaSelecaoCabecalho({
    super.key,
    required this.selecionadas,
    required this.aoSelecionarTodas,
    required this.aoCancelar,
  });

  final int selecionadas;
  final VoidCallback aoSelecionarTodas;
  final VoidCallback aoCancelar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Cancelar seleção',
            icon: const Icon(Icons.close_rounded),
            onPressed: aoCancelar,
          ),
          Expanded(
            child: Text(
              '$selecionadas ${selecionadas == 1 ? 'selecionada' : 'selecionadas'}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          TextButton(
            onPressed: aoSelecionarTodas,
            child: const Text('Selecionar todas as carregadas'),
          ),
          TextButton(onPressed: aoCancelar, child: const Text('Cancelar')),
        ],
      ),
    );
  }
}
