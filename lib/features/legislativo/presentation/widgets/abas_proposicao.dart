import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/detalhe_model.dart';
import '../../data/models/proposicao_model.dart';
import '../../domain/formatos.dart';
import '../../domain/rotas_legislativo.dart';
import '../../domain/sessoes_logica.dart';
import '../../domain/vocabulario.dart';
import 'abrir_link.dart';
import 'chips_legislativo.dart';
import 'estados_legislativo.dart';

/// Aba Tramitacao: linha do tempo (mais recente primeiro) + "Nova tramitacao".
class AbaTramitacao extends StatelessWidget {
  const AbaTramitacao({
    super.key,
    required this.tramitacoes,
    required this.podeAdicionar,
    required this.onNova,
  });
  final List<Tramitacao> tramitacoes;
  final bool podeAdicionar;
  final VoidCallback onNova;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ordenadas = [
      ...tramitacoes,
    ]..sort((a, b) => (b.data ?? DateTime(0)).compareTo(a.data ?? DateTime(0)));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${ordenadas.length} movimentaç${ordenadas.length == 1 ? 'ão' : 'ões'}',
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
            if (podeAdicionar)
              OutlinedButton.icon(
                onPressed: onNova,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Nova tramitação'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (ordenadas.isEmpty)
          const VazioLegislativo(
            icone: Icons.history_rounded,
            titulo: 'Nenhuma tramitação registrada.',
          )
        else
          for (var i = 0; i < ordenadas.length; i++)
            _ItemTramitacao(
              ordenadas[i],
              primeiro: i == 0,
              ultimo: i == ordenadas.length - 1,
              cs: cs,
            ),
      ],
    );
  }
}

class _ItemTramitacao extends StatelessWidget {
  const _ItemTramitacao(
    this.t, {
    required this.primeiro,
    required this.ultimo,
    required this.cs,
  });
  final Tramitacao t;
  final bool primeiro;
  final bool ultimo;
  final ColorScheme cs;

  @override
  Widget build(BuildContext context) {
    final pequeno = Theme.of(
      context,
    ).textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant);
    final cor = primeiro ? cs.primary : cs.outline;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 22,
            child: Column(
              children: [
                const SizedBox(height: 6),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
                ),
                if (!ultimo)
                  Expanded(
                    child: Container(width: 1.5, color: cs.outlineVariant),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        if (t.orgao != null)
                          TextSpan(
                            text: '${t.orgao} · ',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        TextSpan(
                          text: t.descricao.isNotEmpty
                              ? t.descricao
                              : (t.situacao ?? 'Movimentação'),
                        ),
                      ],
                    ),
                  ),
                  if (t.despacho != null && t.despacho != t.descricao)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHighest.withValues(
                          alpha: 0.5,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        t.despacho!,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  const SizedBox(height: 2),
                  Text(
                    '${dataLegivel(t.data)} · ${tempoRelativo(t.data)}'
                    '${t.situacao != null && t.situacao != t.descricao ? ' · ${t.situacao}' : ''}',
                    style: pequeno,
                  ),
                  if (t.url != null)
                    InkWell(
                      onTap: () => abrirLink(context, t.url),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          'documento',
                          style: pequeno?.copyWith(
                            color: cs.primary,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Aba Votacoes: resultado, placar e voto do parlamentar.
class AbaVotacoes extends StatelessWidget {
  const AbaVotacoes({super.key, required this.votacoes});
  final List<Votacao> votacoes;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (votacoes.isEmpty) {
      return const VazioLegislativo(
        icone: Icons.how_to_vote_outlined,
        titulo: 'Nenhuma votação registrada para esta proposição.',
      );
    }
    final ordenadas = [
      ...votacoes,
    ]..sort((a, b) => (b.data ?? DateTime(0)).compareTo(a.data ?? DateTime(0)));
    return Column(
      children: [
        for (final v in ordenadas)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${dataLegivel(v.data)}${v.orgao != null ? ' · ${v.orgao}' : ''}',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  if (v.descricao.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(v.descricao),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ChipLegislativo(
                        rotuloResultadoVotacao(v.resultado),
                        tomResultadoVotacao(v.resultado),
                      ),
                      Text(
                        'Placar: ${v.placar}',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        'Voto do parlamentar: ',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      ChipLegislativo(
                        rotuloVoto(v.votoParlamentar),
                        tomVoto(v.votoParlamentar),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Aba Pauta: sessoes em que a proposicao apareceu (toque abre a sessao).
class AbaPauta extends StatelessWidget {
  const AbaPauta({super.key, required this.pautas});
  final List<PautaDaProposicao> pautas;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (pautas.isEmpty) {
      return const VazioLegislativo(
        icone: Icons.event_outlined,
        titulo:
            'Esta proposição ainda não apareceu na pauta de nenhuma sessão importada.',
      );
    }
    final hoje = paraDataApi(DateTime.now());
    return Column(
      children: [
        for (final p in pautas)
          ListTile(
            contentPadding: EdgeInsets.zero,
            onTap: () => context.push(rotaSessao(p.sessaoId)),
            title: Wrap(
              spacing: 6,
              runSpacing: 2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  dataSessaoLegivel(p.data, p.hora),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                ChipTipoSessao(p.tipo),
                if (p.data.compareTo(hoje) >= 0)
                  const ChipLegislativo('Próxima', Tom.aviso),
              ],
            ),
            subtitle: Text(
              '${p.titulo ?? '—'}${p.orgao != null ? ' · ${p.orgao}' : ''}'
              '${p.ordem > 0 ? ' · item ${p.ordem}' : ''}'
              '${p.regime != null ? ' · ${p.regime}' : ''}'
              '${p.resultado != null ? ' · ${p.resultado}' : ''}',
              style: TextStyle(color: cs.onSurfaceVariant),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
          ),
      ],
    );
  }
}

/// Aba Projeto do GabiFlow: projeto de lei redigido no sistema, quando vinculado.
class AbaProjeto extends StatelessWidget {
  const AbaProjeto({super.key, required this.detalhe});
  final ProposicaoDetalhe detalhe;

  @override
  Widget build(BuildContext context) {
    final id = detalhe.projetoId;
    if (id == null) {
      return const VazioLegislativo(
        icone: Icons.article_outlined,
        titulo: 'Sem projeto vinculado',
        descricao:
            'Esta proposição não está vinculada a um projeto de lei redigido no GabiFlow. O vínculo é criado sozinho quando um projeto é protocolado com número.',
      );
    }
    final pr = detalhe.projeto;
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: Icon(Icons.article_outlined, color: cs.primary),
        title: Text(pr?.titulo ?? 'Projeto de lei #$id'),
        subtitle: Text(
          [
            if (pr?.numero != null) 'nº ${pr!.numero}',
            if (pr != null && pr.status.isNotEmpty) pr.status,
          ].join(' · '),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => context.push(rotaProjetoLei(id)),
      ),
    );
  }
}
