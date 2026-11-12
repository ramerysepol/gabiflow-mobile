import 'package:flutter/material.dart';

import '../../data/models/resumo_models.dart';
import '../../domain/supervisor_logica.dart';
import '../providers/supervisor_providers.dart';
import 'supervisor_cores.dart';

/// Clientes esperando resposta ha mais de [minutosSemResposta] minutos.
class PendentesLista extends StatelessWidget {
  const PendentesLista({super.key, required this.itens, required this.aoAbrir});
  final List<PendenteResposta> itens;
  final void Function(int id) aoAbrir;

  @override
  Widget build(BuildContext context) {
    if (itens.isEmpty) {
      return Row(
        children: [
          Icon(Icons.check_circle_outline, color: corSucesso(context)),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Ninguém esperando resposta há mais de $minutosSemResposta min.',
            ),
          ),
        ],
      );
    }
    return Column(
      children: [
        for (final p in itens)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            onTap: () => aoAbrir(p.id),
            title: Text(
              p.nome ?? formatarTelefone(p.telefone),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              '${p.departamento ?? 'Sem departamento'} · ${p.atendenteNome ?? 'Sem atendente'}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Etiqueta(
              formatarMinutos(p.esperaMinutos),
              p.esperaMinutos >= 60 ? corPerigo(context) : corAviso(context),
            ),
          ),
      ],
    );
  }
}
