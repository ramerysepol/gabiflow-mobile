import 'package:flutter/material.dart';

import '../../domain/colaborador_form_logica.dart';
import '../../domain/colaborador_modelo.dart';
import 'equipe_comuns.dart';

class ColaboradorItem extends StatelessWidget {
  const ColaboradorItem({
    super.key,
    required this.colaborador,
    required this.onTap,
  });
  final Colaborador colaborador;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = colaborador;
    final cs = Theme.of(context).colorScheme;
    final apoio = [
      if (c.cargo != null) c.cargo!,
      if (c.telefone != null) c.telefone!,
      if (c.local.isNotEmpty) c.local,
    ].join(' · ');
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: c.ativo ? null : cs.surfaceContainerHighest,
        child: Text(c.nome.isEmpty ? '?' : c.nome[0].toUpperCase()),
      ),
      title: Text(c.nome, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (apoio.isNotEmpty)
            Text(apoio, maxLines: 1, overflow: TextOverflow.ellipsis),
          if (c.diasParaAniversario != null && c.diasParaAniversario! <= 30)
            Text(
              'Aniversário: ${textoAniversario(c.diasParaAniversario)}',
              style: TextStyle(
                color: c.aniversarioHoje ? cs.primary : cs.onSurfaceVariant,
                fontWeight: c.aniversarioHoje ? FontWeight.w700 : null,
              ),
            ),
        ],
      ),
      isThreeLine:
          apoio.isNotEmpty &&
          c.diasParaAniversario != null &&
          c.diasParaAniversario! <= 30,
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (c.funcao.isNotEmpty) Pilula(c.funcao),
          if (!c.ativo) ...[
            const SizedBox(height: 4),
            Pilula(
              'Inativo',
              cor: cs.onErrorContainer,
              fundo: cs.errorContainer,
            ),
          ],
        ],
      ),
    );
  }
}
