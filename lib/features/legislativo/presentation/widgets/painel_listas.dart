import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/alerta_painel_model.dart';
import '../../data/models/proposicao_model.dart';
import '../../data/models/sessao_model.dart';
import '../../domain/formatos.dart';
import '../../domain/rotas_legislativo.dart';
import '../../domain/sessoes_logica.dart';
import '../../domain/vocabulario.dart';
import 'chips_legislativo.dart';
import 'estados_legislativo.dart';

class UltimasTramitacoesCard extends StatelessWidget {
  const UltimasTramitacoesCard({super.key, required this.itens});
  final List<Tramitacao> itens;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SecaoCartao(
      titulo: 'Últimas tramitações',
      icone: Icons.history_rounded,
      acao: 'Todas',
      onAcao: () => context.push('$rotaRaizLegislativo/proposicoes'),
      child: itens.isEmpty
          ? Text(
              'Nenhuma tramitação registrada ainda. Sincronize para trazer as proposições.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            )
          : Column(
              children: [
                for (final t in itens)
                  InkWell(
                    onTap: () => context.push(rotaProposicao(t.proposicaoId)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ChipLegislativo(
                            t.identificacao ?? '#${t.proposicaoId}',
                            Tom.info,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  resumirTexto(
                                    t.descricao.isNotEmpty
                                        ? t.descricao
                                        : (t.despacho ?? t.situacao),
                                    180,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  '${t.orgao != null ? '${t.orgao} · ' : ''}${tempoRelativo(t.data)}',
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(color: cs.onSurfaceVariant),
                                ),
                              ],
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

/// Resumo de uma sessao (painel e lista): data, tipo, contagens e briefing.
class SessaoTile extends StatelessWidget {
  const SessaoTile({
    super.key,
    required this.sessao,
    this.destaquePassada = false,
  });
  final SessaoResumo sessao;
  final bool destaquePassada;

  @override
  Widget build(BuildContext context) {
    final s = sessao;
    final cs = Theme.of(context).colorScheme;
    final c = s.contagens;
    final estilo = Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    return Opacity(
      opacity: destaquePassada ? 0.75 : 1,
      child: InkWell(
        onTap: () => context.push(rotaSessao(s.id)),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                dataSessaoLegivel(s.data, s.hora),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  ChipTipoSessao(s.tipo),
                  if (s.briefingStatus != null)
                    ChipStatusBriefing(s.briefingStatus!),
                ],
              ),
              if ((s.titulo ?? s.orgao) != null) ...[
                const SizedBox(height: 4),
                Text(
                  [s.titulo, s.orgao].whereType<String>().join(' · '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: estilo,
                ),
              ],
              const SizedBox(height: 2),
              Text(
                '${plural(c.itens, 'item', 'itens')} na pauta'
                '${c.doParlamentar > 0 ? ' · ${c.doParlamentar} do parlamentar' : ''}'
                '${c.deMonitorado > 0 ? ' · ${c.deMonitorado} de monitorados' : ''}'
                '${c.itens == 0 && s.pautaSyncEm == null ? ' · pauta ainda não importada' : ''}',
                style: estilo,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProximasSessoesCard extends StatelessWidget {
  const ProximasSessoesCard({super.key, required this.sessoes});
  final List<SessaoResumo> sessoes;

  @override
  Widget build(BuildContext context) => SecaoCartao(
    titulo: 'Próximas sessões',
    icone: Icons.event_rounded,
    acao: 'Todas',
    onAcao: () => context.push('$rotaRaizLegislativo/sessoes'),
    child: sessoes.isEmpty
        ? Text(
            'Nenhuma sessão nos próximos dias. Sessões e pauta chegam com a sincronização quando a fonte da Casa as publica.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          )
        : Column(
            children: [
              for (final s in sessoes) ...[
                SessaoTile(sessao: s),
                if (s != sessoes.last) const Divider(height: 1),
              ],
            ],
          ),
  );
}

class EmendasTerceirosCard extends StatelessWidget {
  const EmendasTerceirosCard({super.key, required this.emendas});
  final List<EmendaTerceiro> emendas;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final pequeno = Theme.of(
      context,
    ).textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant);
    return SecaoCartao(
      titulo: 'Emendas para a base',
      icone: Icons.paid_outlined,
      acao: 'Ver todas',
      onAcao: () => context.push('$rotaMonitorados?aba=emendas'),
      child: emendas.isEmpty
          ? Text(
              'Nenhuma emenda de outro autor encontrada para a base. Exige a chave do Portal da Transparência (Emendas → Configurações).',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            )
          : Column(
              children: [
                for (final e in emendas)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                nomeProprio(e.autor),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                [
                                  e.funcao,
                                  e.localidade,
                                ].whereType<String>().join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: pequeno,
                              ),
                            ],
                          ),
                        ),
                        Text(
                          reaisCurto(e.valorEmpenhado),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
