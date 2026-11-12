import 'package:flutter/material.dart';

import '../../domain/filtros_emenda.dart';

/// Anterior / "Página X de Y" / Próxima. Some quando há uma página só.
class PaginacaoEmendas extends StatelessWidget {
  const PaginacaoEmendas({
    super.key,
    required this.pagina,
    required this.limite,
    required this.total,
    required this.aoMudar,
  });

  final int pagina;
  final int limite;
  final int total;
  final ValueChanged<int> aoMudar;

  @override
  Widget build(BuildContext context) {
    final paginas = totalPaginas(total, limite);
    if (paginas <= 1) return const SizedBox.shrink();
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton.outlined(
          tooltip: 'Página anterior',
          onPressed: pagina > 1 ? () => aoMudar(pagina - 1) : null,
          icon: const Icon(Icons.chevron_left),
        ),
        Text('Página $pagina de $paginas'),
        IconButton.outlined(
          tooltip: 'Próxima página',
          onPressed: pagina < paginas ? () => aoMudar(pagina + 1) : null,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}
