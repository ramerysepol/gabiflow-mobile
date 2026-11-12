import 'package:flutter/material.dart';

import '../../../../core/formatacao/data_hora.dart';
import '../../domain/auditoria_modelo.dart';
import 'auditoria_item.dart';
import 'equipe_comuns.dart';

Future<void> abrirAuditoriaDetalhe(BuildContext context, LogAuditoria log) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _Detalhe(log: log),
  );
}

class _Detalhe extends StatelessWidget {
  const _Detalhe({required this.log});
  final LogAuditoria log;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cor = coresAcao(context, log.acao);
    final detalhes = detalhesLegiveis(log.detalhes);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Registro #${log.id}', style: tt.titleMedium),
          const SizedBox(height: 8),
          Row(
            children: [
              Pilula(rotuloAcao(log.acao), cor: cor.texto, fundo: cor.fundo),
              const SizedBox(width: 8),
              Text(formatarDataHora(log.criadoEm)),
            ],
          ),
          const SizedBox(height: 16),
          LinhaInfo('Usuário', log.usuarioNome),
          LinhaInfo('E-mail', log.usuarioEmail),
          LinhaInfo('ID do usuário', log.usuarioId?.toString()),
          LinhaInfo('Entidade', rotuloEntidade(log.entidade)),
          LinhaInfo('ID da entidade', log.entidadeId?.toString()),
          LinhaInfo('Endereço IP', log.ip, mono: true),
          LinhaInfo('Navegador / aparelho', log.userAgent, mono: true),
          LinhaInfo(
            'Detalhes da ação',
            detalhes.isEmpty ? null : detalhes,
            mono: true,
          ),
        ],
      ),
    );
  }
}
