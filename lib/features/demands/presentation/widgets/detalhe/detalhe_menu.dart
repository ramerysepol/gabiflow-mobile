import 'package:flutter/material.dart';

import '../../../data/models/demanda_model.dart';
import '../demanda_pedido_emenda_sheet.dart';
import '../demanda_sheet_base.dart';
import '../demanda_sheet_editar.dart';

/// Menu ⋮ do detalhe: só o que não é ação do dia a dia (Editar, pedido de
/// emenda e Excluir). "Gerar ofício" está na grade de ações.
class DetalheMenu extends StatelessWidget {
  const DetalheMenu({
    super.key,
    required this.demanda,
    required this.podeEditar,
    required this.podeEmenda,
    required this.podeExcluir,
    required this.aoExcluir,
  });
  final DemandaDetalhe demanda;
  final bool podeEditar, podeEmenda, podeExcluir;
  final VoidCallback aoExcluir;

  @override
  Widget build(BuildContext context) {
    if (!(podeEditar || podeEmenda || podeExcluir)) {
      return const SizedBox.shrink();
    }
    return PopupMenuButton<String>(
      tooltip: 'Mais opções',
      onSelected: (v) {
        switch (v) {
          case 'editar':
            abrirSheetDemanda<bool>(
              context,
              (_) => DemandaSheetEditar(demanda: demanda),
            );
          case 'emenda':
            abrirPedidoEmenda(context, demanda);
          default:
            aoExcluir();
        }
      },
      itemBuilder: (_) => [
        if (podeEditar)
          const PopupMenuItem(value: 'editar', child: Text('Editar')),
        if (podeEmenda)
          const PopupMenuItem(
            value: 'emenda',
            child: Text('Gerar pedido de emenda'),
          ),
        if (podeExcluir)
          const PopupMenuItem(value: 'excluir', child: Text('Excluir')),
      ],
    );
  }
}
