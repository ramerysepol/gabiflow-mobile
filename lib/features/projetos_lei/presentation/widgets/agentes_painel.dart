import 'package:flutter/material.dart';

import '../../domain/eventos_geracao.dart';
import '../../domain/tipo_proposicao.dart';
import 'comuns.dart';

IconData _icone(AgenteId id) => switch (id) {
  AgenteId.motor => Icons.psychology_outlined,
  AgenteId.researcher => Icons.search_rounded,
  AgenteId.drafter => Icons.edit_note_rounded,
  AgenteId.reviewer => Icons.balance_outlined,
  AgenteId.impact => Icons.bar_chart_rounded,
  AgenteId.editor => Icons.description_outlined,
};

/// Acompanhamento ao vivo dos agentes (um cartao por etapa).
class AgentesPainel extends StatelessWidget {
  const AgentesPainel({super.key, required this.agentes});
  final List<AgenteEstado> agentes;

  @override
  Widget build(BuildContext context) =>
      Column(children: [for (final a in agentes) _Agente(a)]);
}

class _Agente extends StatelessWidget {
  const _Agente(this.a);
  final AgenteEstado a;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tom = switch (a.status) {
      StatusAgente.concluido => TomVisual.sucesso,
      StatusAgente.erro => TomVisual.perigo,
      StatusAgente.executando => TomVisual.info,
      StatusAgente.pendente => TomVisual.neutro,
    };
    final c = coresDoTom(context, tom);
    final executando = a.status == StatusAgente.executando;
    return Opacity(
      opacity: a.status == StatusAgente.pendente ? 0.6 : 1,
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: executando || a.status == StatusAgente.erro
                ? c.fg
                : cs.outlineVariant,
            width: executando ? 1.6 : 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: c.bg, shape: BoxShape.circle),
                child: executando
                    ? Padding(
                        padding: const EdgeInsets.all(9),
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: c.fg,
                        ),
                      )
                    : Icon(
                        a.status == StatusAgente.concluido
                            ? Icons.check_rounded
                            : a.status == StatusAgente.erro
                            ? Icons.error_outline
                            : _icone(a.id),
                        size: 20,
                        color: c.fg,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      a.nome,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      a.mensagem ?? a.descricao,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Log de execucao recolhivel.
class LogGeracao extends StatelessWidget {
  const LogGeracao({super.key, required this.linhas, this.aberto = false});
  final List<String> linhas;
  final bool aberto;

  @override
  Widget build(BuildContext context) {
    if (linhas.isEmpty) return const SizedBox.shrink();
    return ExpansionTile(
      initiallyExpanded: aberto,
      tilePadding: EdgeInsets.zero,
      title: Text('Log de execução (${linhas.length})'),
      children: [
        Container(
          constraints: const BoxConstraints(maxHeight: 180),
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(10),
          ),
          child: ListView(
            reverse: true,
            shrinkWrap: true,
            children: [
              for (final l in linhas.reversed)
                Text(
                  l,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
