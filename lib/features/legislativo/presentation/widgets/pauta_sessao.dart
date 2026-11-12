import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/sessao_model.dart';
import '../../domain/formatos.dart';
import '../../domain/rotas_legislativo.dart';
import '../../domain/sessoes_logica.dart';
import '../../domain/vocabulario.dart';
import 'abrir_link.dart';
import 'chips_legislativo.dart';
import 'estados_legislativo.dart';

/// Pauta da sessao com filtro (todos / do parlamentar / monitorados).
class PautaSessao extends StatefulWidget {
  const PautaSessao({
    super.key,
    required this.itens,
    required this.briefing,
    required this.pautaSyncEm,
    this.onVerNoBriefing,
  });
  final List<ItemPauta> itens;
  final Briefing? briefing;
  final DateTime? pautaSyncEm;

  /// Rola a tela ate o item do briefing (recebe o id do item da pauta).
  final void Function(int itemPautaId)? onVerNoBriefing;

  @override
  State<PautaSessao> createState() => _PautaSessaoState();
}

class _PautaSessaoState extends State<PautaSessao> {
  FiltroPauta _filtro = FiltroPauta.todos;

  @override
  Widget build(BuildContext context) {
    final itens = widget.itens;
    final visiveis = filtrarPauta(itens, _filtro);
    final posicoes = posicoesPorItem(widget.briefing);
    final nPar = itens.where((i) => i.doParlamentar).length;
    final nMon = itens.where((i) => i.deMonitorado).length;
    return SecaoCartao(
      titulo: 'Pauta (${itens.length})',
      icone: Icons.format_list_numbered_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (itens.isEmpty)
            Text(
              widget.pautaSyncEm != null
                  ? 'A fonte não publicou itens para esta sessão.'
                  : 'Pauta ainda não importada. Ela chega na próxima sincronização (ou use "Sincronizar agora" no painel).',
              style: Theme.of(context).textTheme.bodySmall,
            )
          else ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SegmentedButton<FiltroPauta>(
                showSelectedIcon: false,
                selected: {_filtro},
                onSelectionChanged: (s) => setState(() => _filtro = s.first),
                segments: [
                  const ButtonSegment(
                    value: FiltroPauta.todos,
                    label: Text('Todos'),
                  ),
                  ButtonSegment(
                    value: FiltroPauta.parlamentar,
                    label: Text('Do parlamentar ($nPar)'),
                  ),
                  ButtonSegment(
                    value: FiltroPauta.monitorados,
                    label: Text('Monitorados ($nMon)'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            if (visiveis.isEmpty)
              Text(
                'Nenhum item nesse filtro.',
                style: Theme.of(context).textTheme.bodySmall,
              )
            else
              for (final i in visiveis)
                _ItemPautaTile(
                  item: i,
                  posicao: posicoes[i.id],
                  onVerNoBriefing: widget.onVerNoBriefing,
                ),
          ],
        ],
      ),
    );
  }
}

class _ItemPautaTile extends StatelessWidget {
  const _ItemPautaTile({
    required this.item,
    this.posicao,
    this.onVerNoBriefing,
  });
  final ItemPauta item;
  final String? posicao;
  final void Function(int)? onVerNoBriefing;

  @override
  Widget build(BuildContext context) {
    final i = item;
    final cs = Theme.of(context).colorScheme;
    final borda = i.doParlamentar
        ? corDoTom(context, Tom.aviso)
        : i.deMonitorado
        ? corDoTom(context, Tom.violeta)
        : Colors.transparent;
    final detalhes = [
      if (i.regime != null) 'Regime: ${i.regime}',
      if (i.relator != null) 'Relator: ${i.relator}',
      if (i.resultado != null) 'Situação: ${i.resultado}',
    ].join(' · ');
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: borda, width: 4)),
        color: cs.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: const BorderRadius.horizontal(right: Radius.circular(10)),
      ),
      child: InkWell(
        onTap: i.proposicaoId == null
            ? null
            : () => context.push(rotaProposicao(i.proposicaoId!)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    i.ordem > 0 ? '${i.ordem}.' : '—',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  Text(
                    i.identificacao,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: i.proposicaoId != null ? cs.primary : null,
                    ),
                  ),
                  if (i.doParlamentar)
                    const ChipLegislativo('Do parlamentar', Tom.aviso),
                  if (i.deMonitorado)
                    const ChipLegislativo('De monitorado', Tom.violeta),
                  if (!i.doParlamentar && !i.deMonitorado && i.relacao != null)
                    ChipRelacao(i.relacao!),
                  if (i.situacaoGrupo != null) ChipSituacao(i.situacaoGrupo!),
                  if (posicao != null) ChipPosicaoBriefing(posicao!),
                  if (i.urlExterna != null)
                    InkWell(
                      onTap: () => abrirLink(context, i.urlExterna),
                      child: Icon(
                        Icons.open_in_new_rounded,
                        size: 16,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
              if (i.ementa != null) ...[
                const SizedBox(height: 4),
                Text(
                  resumirTexto(i.ementa, 260),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              if (detalhes.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    detalhes,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ),
              if (posicao != null && onVerNoBriefing != null)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => onVerNoBriefing!(i.id),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.auto_awesome, size: 14),
                    label: const Text('Ver no briefing'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
