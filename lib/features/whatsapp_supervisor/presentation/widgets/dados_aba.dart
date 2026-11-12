import 'package:flutter/material.dart';

import '../../../../core/formatacao/data_hora.dart';
import '../../data/models/detalhe_models.dart';
import '../../domain/supervisor_logica.dart';

/// Dados da conversa + historico de transferencias.
class DadosAba extends StatelessWidget {
  const DadosAba({super.key, required this.d});
  final DetalheConversa d;

  @override
  Widget build(BuildContext context) {
    final c = d.conversa;
    final linhas = <(String, String)>[
      ('Contato', c.titulo),
      ('Telefone', formatarTelefone(c.telefone)),
      ('Status', rotuloStatus(c.status)),
      ('Protocolo', c.protocolo ?? '-'),
      ('Atendente', c.atendenteNome ?? 'Sem atendente'),
      ('Departamento', c.departamento ?? '-'),
      ('Prioridade', rotuloPrioridade(c.prioridade)),
      ('Sentimento', rotuloSentimento(c.sentimento)),
      ('Categoria (IA)', c.categoriaIa ?? '-'),
      ('Canal', c.canal ?? '-'),
      (
        'Mensagens',
        '${d.mensagens.length} (${d.mensagensCliente} do cliente, ${d.mensagensAtendente} do atendimento)',
      ),
      ('Tempo de resposta', formatarDuracao(c.tempoRespostaSeg)),
      (
        'Prazo da 1ª resposta',
        c.slaPrazo == null ? '-' : formatarDataHora(c.slaPrazo),
      ),
      ('Nota do cliente', c.nota == null ? '-' : '${c.nota}'),
      ('Atualizada em', formatarDataHora(c.atualizadaEm)),
      if (c.encerrada) ('Encerrada em', formatarDataHora(c.encerradaEm)),
      if (c.motivoEncerramento != null) ('Motivo', c.motivoEncerramento!),
    ];
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        if (c.resumoIa != null)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text('Resumo da IA\n${c.resumoIa}'),
            ),
          ),
        for (final (r, v) in linhas)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 130,
                  child: Text(
                    r,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Expanded(child: Text(v)),
              ],
            ),
          ),
        const Divider(height: 28),
        Text('Transferências', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 6),
        if (d.transferencias.isEmpty)
          const Text('Sem histórico de transferências.'),
        for (final t in d.transferencias)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text('${t.de ?? 'Fila'} → ${t.para ?? 'Fila'}'),
            subtitle: Text(
              [
                formatarDataHora(t.quando),
                if (t.motivo != null) t.motivo!,
              ].join(' · '),
            ),
          ),
      ],
    );
  }
}
