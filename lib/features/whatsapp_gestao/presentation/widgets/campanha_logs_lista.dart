import 'package:flutter/material.dart';

import '../../../../core/formatacao/data_hora.dart';
import '../../data/models/campanha_models.dart';
import '../../domain/campanha_logica.dart';
import '../../domain/erros_meta.dart';
import 'campanha_chips.dart';

/// Um destinatario da campanha com status e (se houver) o motivo do erro.
class LogEnvioTile extends StatelessWidget {
  const LogEnvioTile({super.key, required this.log});
  final LogEnvio log;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final quando = log.lidoEm ?? log.entregueEm ?? log.enviadoEm;
    final nome = (log.nome ?? '').trim();
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(nome.isEmpty ? telefoneBonito(log.telefone) : nome),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (nome.isNotEmpty) Text(telefoneBonito(log.telefone)),
          if (log.status == 'erro' && (log.erro ?? '').isNotEmpty)
            Text(
              traduzirErroMeta(log.erro),
              style: tt.bodySmall?.copyWith(color: cs.error),
            ),
          if (quando != null)
            Text(
              formatarDataHora(quando),
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
        ],
      ),
      trailing: SeloStatus.envio(log.status, cs),
    );
  }
}
