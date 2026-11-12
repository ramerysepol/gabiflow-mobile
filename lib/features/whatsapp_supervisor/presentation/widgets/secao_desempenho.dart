import 'package:flutter/material.dart';

import '../../data/models/metricas_v2_models.dart';
import '../../domain/supervisor_logica.dart';
import 'supervisor_cores.dart';

String _nota(double? n) =>
    n == null ? '--' : n.toStringAsFixed(1).replaceAll('.', ',');

/// Desempenho por departamento.
class SecaoDepartamentos extends StatelessWidget {
  const SecaoDepartamentos({
    super.key,
    required this.itens,
    required this.aoFiltrar,
  });
  final List<DepartamentoDesempenho> itens;
  final void Function(String departamento) aoFiltrar;

  @override
  Widget build(BuildContext context) {
    if (itens.isEmpty) return const Text('Nenhum departamento ativo.');
    return Column(
      children: [
        for (final d in itens)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            onTap: () => aoFiltrar(d.nome),
            title: Text(
              d.nome,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              '${d.ativas} em andamento · ${d.fechadasHoje} encerradas (24h) · '
              '${plural(d.atendentes, 'atendente', 'atendentes')}',
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'Resp. ${formatarDuracao(d.tempoRespostaSeg)}',
                  style: const TextStyle(fontSize: 12),
                ),
                Text(
                  'Nota ${_nota(d.nota)}',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Desempenho por atendente (SLA 7 dias, nota 30 dias).
class SecaoAgentes extends StatelessWidget {
  const SecaoAgentes({super.key, required this.itens});
  final List<AgenteDesempenho> itens;

  @override
  Widget build(BuildContext context) {
    if (itens.isEmpty) return const Text('Nenhum atendente em departamento.');
    return Column(
      children: [
        for (final a in itens)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: CircleAvatar(
              radius: 5,
              backgroundColor: a.online == 'online'
                  ? corSucesso(context)
                  : Theme.of(context).colorScheme.outline,
            ),
            title: Text(
              a.nome,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              '${a.ativas} em andamento · ${a.fechadasHoje} encerradas (24h) · '
              '${a.mensagensHoje} msgs (24h)',
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'Resp. ${formatarDuracao(a.tempoRespostaSeg)}',
                  style: const TextStyle(fontSize: 12),
                ),
                Text(
                  'SLA ${a.slaPercentual == null ? '--' : '${a.slaPercentual}%'} · ${_nota(a.nota)}★',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Fila inteligente: top 10 por prioridade calculada pelo servidor.
class SecaoFila extends StatelessWidget {
  const SecaoFila({super.key, required this.itens, required this.aoAbrir});
  final List<FilaItem> itens;
  final void Function(int id) aoAbrir;

  @override
  Widget build(BuildContext context) {
    if (itens.isEmpty) return const Text('Fila vazia.');
    return Column(
      children: [
        for (final (i, f) in itens.indexed)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            onTap: () => aoAbrir(f.id),
            leading: Text(
              '${i + 1}º',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            title: Text(
              f.contato ?? formatarTelefone(f.telefone),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              '${f.departamento ?? 'Sem departamento'} · ${f.atendente ?? 'Sem atendente'} · '
              '${rotuloPrioridade(f.prioridade)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Etiqueta(
                  rotuloSentimento(f.sentimento),
                  corDoTom(context, tomSentimento(f.sentimento)),
                ),
                const SizedBox(height: 2),
                Text(
                  formatarMinutos(f.esperaMinutos),
                  style: const TextStyle(fontSize: 11),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
