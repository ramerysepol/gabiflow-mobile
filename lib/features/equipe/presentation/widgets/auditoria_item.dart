import 'package:flutter/material.dart';

import '../../../../core/formatacao/data_hora.dart';
import '../../domain/auditoria_modelo.dart';
import 'equipe_comuns.dart';

/// Cores da pilula de acao por categoria.
({Color fundo, Color texto}) coresAcao(BuildContext context, String acao) {
  final cs = Theme.of(context).colorScheme;
  return switch (categoriaAcao(acao)) {
    'criacao' => (fundo: Colors.green.shade100, texto: Colors.green.shade900),
    'edicao' => (fundo: Colors.blue.shade100, texto: Colors.blue.shade900),
    'exclusao' => (fundo: cs.errorContainer, texto: cs.onErrorContainer),
    'acesso' => (fundo: Colors.purple.shade100, texto: Colors.purple.shade900),
    'leitura' => (fundo: Colors.amber.shade100, texto: Colors.amber.shade900),
    _ => (fundo: cs.surfaceContainerHighest, texto: cs.onSurface),
  };
}

class AuditoriaItem extends StatelessWidget {
  const AuditoriaItem({super.key, required this.log, required this.onTap});
  final LogAuditoria log;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cor = coresAcao(context, log.acao);
    final quem = log.usuarioNome.isNotEmpty
        ? log.usuarioNome
        : log.usuarioEmail;
    return ListTile(
      onTap: onTap,
      title: Row(
        children: [
          Pilula(rotuloAcao(log.acao), cor: cor.texto, fundo: cor.fundo),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              rotuloEntidade(log.entidade) +
                  (log.entidadeId != null ? ' #${log.entidadeId}' : ''),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      subtitle: Text(
        '${quem.isEmpty ? 'Usuário desconhecido' : quem} · '
        '${formatarDataHora(log.criadoEm)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}
