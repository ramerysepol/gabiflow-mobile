import 'package:flutter/material.dart';

import '../../../../core/formatacao/moeda.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/models/painel_modelos.dart';
import '../../domain/emendas_vocabulario.dart';
import '../../domain/formatacao_emendas.dart';
import 'emendas_comuns.dart';

class _LinhaBarra extends StatelessWidget {
  const _LinhaBarra({
    required this.rotulo,
    required this.detalhe,
    required this.fracao,
    required this.cor,
    required this.aoTocar,
  });

  final String rotulo;
  final String detalhe;
  final double fracao;
  final Color cor;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: aoTocar,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    rotulo,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodySmall,
                  ),
                ),
                Text(
                  detalhe,
                  style: tt.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.full),
              child: LinearProgressIndicator(
                value: fracao.clamp(0, 1),
                minHeight: 8,
                color: cor,
                backgroundColor: cs.surfaceContainerHighest,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

double _fracao(double v, double maior) => maior <= 0 ? 0 : v / maior;

/// Valor destinado em cada área; toque abre a Mesa filtrada pela área.
class GraficoPorArea extends StatelessWidget {
  const GraficoPorArea({super.key, required this.dados, required this.aoTocar});

  final List<ItemArea> dados;
  final ValueChanged<String> aoTocar;

  @override
  Widget build(BuildContext context) {
    final maior = dados.fold<double>(0, (m, d) => d.valor > m ? d.valor : m);
    final total = dados.fold<double>(0, (s, d) => s + d.valor);
    return CartaoSecao(
      titulo: 'Por área',
      subtitulo: 'Valor destinado em cada área',
      child: dados.isEmpty
          ? const VazioCartao('Sem destinações ainda.')
          : Column(
              children: [
                for (final d in dados)
                  _LinhaBarra(
                    rotulo: '${rotulo(rotuloArea, d.area)} · ${d.qtd}',
                    detalhe:
                        '${formatarMoedaCompacta(d.valor)} (${percentual(d.valor, total)}%)',
                    fracao: _fracao(d.valor, maior),
                    cor: Color(corDaArea(d.area)),
                    aoTocar: () => aoTocar(d.area),
                  ),
              ],
            ),
    );
  }
}

/// Funil por status: quantidade e valor em cada fase do ciclo.
class FunilPorStatus extends StatelessWidget {
  const FunilPorStatus({super.key, required this.dados, required this.aoTocar});

  final List<ItemStatus> dados;
  final ValueChanged<String> aoTocar;

  @override
  Widget build(BuildContext context) {
    final mapa = {for (final d in dados) d.status: d};
    final linhas = [
      for (final s in statusKanban.where((s) => s != 'cancelada'))
        ItemStatus(s, mapa[s]?.valor ?? 0, mapa[s]?.qtd ?? 0),
    ];
    final maior = linhas.fold<double>(0, (m, d) => d.valor > m ? d.valor : m);
    final vazio = linhas.every((l) => l.qtd == 0);
    return CartaoSecao(
      titulo: 'Funil por status',
      subtitulo: 'Onde cada real está no ciclo de vida',
      child: vazio
          ? const VazioCartao('Sem destinações ainda.')
          : Column(
              children: [
                for (final l in linhas)
                  _LinhaBarra(
                    rotulo: rotulo(rotuloStatusDestinacao, l.status),
                    detalhe: '${l.qtd} · ${formatarMoedaCompacta(l.valor)}',
                    fracao: _fracao(l.valor, maior),
                    cor: Color(corDoStatus(l.status)),
                    aoTocar: () => aoTocar(l.status),
                  ),
              ],
            ),
    );
  }
}

/// Ranking de municípios (GET /mapa); fica abaixo do mapa e sozinho quando
/// falta a malha da UF.
class RankingMunicipios extends StatelessWidget {
  const RankingMunicipios({
    super.key,
    required this.mapa,
    required this.aoTocar,
  });

  final MapaEmendas mapa;
  final ValueChanged<String> aoTocar;

  @override
  Widget build(BuildContext context) {
    final lista = mapa.municipios.take(10).toList();
    final maior = lista.isEmpty ? 0.0 : lista.first.valor;
    final cor = Theme.of(context).colorScheme.primary;
    return CartaoSecao(
      titulo: 'Por município',
      icone: Icons.place_outlined,
      subtitulo:
          'Valor destinado${mapa.municipios.isEmpty ? '' : ' · ${mapa.municipios.length} município${mapa.municipios.length == 1 ? '' : 's'} · ${formatarMoedaCompacta(mapa.totalValor)}'}',
      child: lista.isEmpty
          ? const VazioCartao('Nenhuma destinação com município informado.')
          : Column(
              children: [
                for (final m in lista)
                  _LinhaBarra(
                    rotulo:
                        '${m.nome.isEmpty ? m.ibge : m.nome}${m.uf != null ? '/${m.uf}' : ''} · ${m.qtd}',
                    detalhe: formatarMoedaCompacta(m.valor),
                    fracao: _fracao(m.valor, maior),
                    cor: cor,
                    aoTocar: () => aoTocar(m.ibge),
                  ),
              ],
            ),
    );
  }
}
