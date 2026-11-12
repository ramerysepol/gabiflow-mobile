import 'package:flutter/material.dart';

import '../../data/models/metricas_v2_models.dart';
import '../../domain/supervisor_logica.dart';
import 'supervisor_cores.dart';

/// SLA violado: lista de conversas fora do prazo.
class SecaoSla extends StatelessWidget {
  const SecaoSla({super.key, required this.itens, required this.aoAbrir});
  final List<SlaViolado> itens;
  final void Function(int id) aoAbrir;

  @override
  Widget build(BuildContext context) {
    if (itens.isEmpty) {
      return _Vazio(
        icone: Icons.verified_outlined,
        cor: corSucesso(context),
        texto:
            'SLA em dia: nenhuma conversa passou do prazo de primeira resposta ou resolução.',
      );
    }
    return Column(
      children: [
        for (final s in itens)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            onTap: () => aoAbrir(s.conversaId),
            title: Text(
              s.contato ?? formatarTelefone(s.telefone),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              '${s.protocolo ?? '#${s.conversaId}'} · ${s.departamento} · '
              '${s.responsavel ?? 'Sem responsável'}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Etiqueta(rotuloSla(s.tipo), corPerigo(context)),
                const SizedBox(height: 2),
                Text(
                  '+${formatarMinutos(s.atrasoMinutos)}',
                  style: TextStyle(
                    color: corPerigo(context),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Bot/IA: quantas conversas ativas estao com o bot (mesma fonte da web:
/// conversas com bot_state).
class SecaoBot extends StatelessWidget {
  const SecaoBot({super.key, required this.total, required this.aoVer});
  final int total;
  final VoidCallback aoVer;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(Icons.smart_toy_outlined, size: 30, color: cs.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            total == 0
                ? 'Nenhuma conversa ativa está com o bot agora.'
                : '${plural(total, 'conversa ativa está', 'conversas ativas estão')} com o bot/IA.',
          ),
        ),
        if (total > 0) TextButton(onPressed: aoVer, child: const Text('Ver')),
      ],
    );
  }
}

class _Vazio extends StatelessWidget {
  const _Vazio({required this.icone, required this.cor, required this.texto});
  final IconData icone;
  final Color cor;
  final String texto;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icone, color: cor),
      const SizedBox(width: 10),
      Expanded(child: Text(texto)),
    ],
  );
}
