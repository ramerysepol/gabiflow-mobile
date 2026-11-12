import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/insights_logica.dart';
import '../providers/eleitoral_providers.dart';
import 'erro_inline.dart';

const _verde = Color(0xFF059669);

String _pct(double v, [int casas = 1]) =>
    '${v.toStringAsFixed(casas).replaceAll('.', ',')}%';

/// Aba "Insights" do candidato: cobertura, redutos e concentração de votos.
class InsightsCandidatoTab extends ConsumerWidget {
  const InsightsCandidatoTab({super.key, required this.sequencial});

  final String sequencial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(candidatoMapaProvider(sequencial));
    final cfg = ref.watch(ufConfigProvider);

    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErroInline(
        mensagem: 'Não foi possível carregar os insights',
        onRetry: () => ref.invalidate(candidatoMapaProvider(sequencial)),
      ),
      data: (d) {
        if (d.municipios.isEmpty) {
          return const Center(child: Text('Sem votos por município'));
        }
        final cob = calcularCobertura(d.municipios.length, cfg.totalMunicipios);
        final redutos = calcularRedutos(d.municipios, d.totalVotos);
        final conc = calcularConcentracao(d.municipios, d.totalVotos);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            _CoberturaCards(cob: cob, uf: cfg.sigla),
            const SizedBox(height: 12),
            _RedutosCard(r: redutos),
            const SizedBox(height: 12),
            _ConcentracaoCard(c: conc),
          ],
        );
      },
    );
  }
}

class _Cartao extends StatelessWidget {
  const _Cartao({required this.titulo, required this.filhos});
  final String titulo;
  final List<Widget> filhos;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          ...filhos,
        ],
      ),
    );
  }
}

class _CoberturaCards extends StatelessWidget {
  const _CoberturaCards({required this.cob, required this.uf});
  final CoberturaResultado cob;
  final String uf;

  @override
  Widget build(BuildContext context) {
    Widget item(IconData i, String rotulo, String valor, Color cor) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(i, size: 18, color: cor),
            const SizedBox(height: 6),
            Text(
              valor,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: cor,
              ),
            ),
            Text(
              rotulo,
              style: Theme.of(context).textTheme.labelSmall,
              maxLines: 2,
            ),
          ],
        ),
      ),
    );
    return Row(
      children: [
        item(
          Icons.place_outlined,
          'Municípios com votos',
          '${cob.comVotos}',
          const Color(0xFF2563EB),
        ),
        const SizedBox(width: 8),
        item(
          Icons.location_off_outlined,
          'Municípios sem votos',
          '${cob.semVotos}',
          Theme.of(context).colorScheme.outline,
        ),
        const SizedBox(width: 8),
        item(Icons.trending_up, 'Cobertura ($uf)', _pct(cob.pct), _verde),
      ],
    );
  }
}

class _RedutosCard extends StatelessWidget {
  const _RedutosCard({required this.r});
  final RedutosResultado r;

  @override
  Widget build(BuildContext context) {
    if (!r.suficiente) {
      return const _Cartao(
        titulo: 'Redutos eleitorais',
        filhos: [Text('Dados insuficientes para análise')],
      );
    }
    final azul = Theme.of(context).colorScheme.primary;
    return _Cartao(
      titulo: 'Redutos eleitorais',
      filhos: [
        Text(
          'Concentra ${_pct(r.pctVotosRedutos)} dos votos em apenas '
          '${r.totalRedutos} municípios de destaque',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (r.fortes.isNotEmpty)
          _Lista('Redutos fortes (${r.fortes.length})', r.fortes, _verde),
        if (r.moderados.isNotEmpty)
          _Lista(
            'Redutos moderados (${r.moderados.length})',
            r.moderados,
            azul,
          ),
        if (r.totalRedutos == 0)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text('Nenhum reduto identificado com os dados disponíveis'),
          ),
      ],
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista(this.titulo, this.itens, this.cor);
  final String titulo;
  final List<MunicipioReduto> itens;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Text(
          titulo.toUpperCase(),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: cor,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 6),
        for (final x in itens)
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: cor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: cor.withValues(alpha: 0.25)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    x.municipio.nomeMunicipio,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                Text(
                  _pct(x.municipio.percentualMunicipio, 2),
                  style: TextStyle(color: cor, fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: cor.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '+${x.sigma.toStringAsFixed(1)}σ',
                    style: TextStyle(
                      fontSize: 10,
                      color: cor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ConcentracaoCard extends StatelessWidget {
  const _ConcentracaoCard({required this.c});
  final ConcentracaoResultado c;

  @override
  Widget build(BuildContext context) {
    if (!c.suficiente) {
      return const _Cartao(
        titulo: 'Concentração de votos',
        filhos: [Text('Dados insuficientes para análise')],
      );
    }
    final cs = Theme.of(context).colorScheme;
    final segs = [
      ('Top 5', c.segTop5, c.top5, const Color(0xFF1E40AF)),
      ('Top 6–10', c.segTop6a10, c.top10, const Color(0xFF2563EB)),
      ('Top 11–20', c.segTop11a20, c.top20, const Color(0xFF93C5FD)),
      ('Demais', c.segDemais, c.segDemais, cs.outlineVariant),
    ];
    return _Cartao(
      titulo: 'Concentração de votos',
      filhos: [
        Text(
          'Os 10 maiores municípios representam ${_pct(c.top10)} dos votos',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 14,
            child: Row(
              children: [
                for (final s in segs)
                  Expanded(
                    // flex inteiro em milésimos; 0 não é permitido em Expanded
                    flex: (s.$2 * 10).round().clamp(1, 1000),
                    child: ColoredBox(color: s.$4),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 14,
          runSpacing: 6,
          children: [
            for (final s in segs)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 10, height: 10, color: s.$4),
                  const SizedBox(width: 6),
                  Text(
                    '${s.$1} — ${_pct(s.$3)}',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
          ],
        ),
        if (c.concentrada)
          _Alerta(
            'Votação muito concentrada — risco de dependência regional',
            const Color(0xFFB45309),
          )
        else if (c.distribuida)
          _Alerta('Votação bem distribuída geograficamente', _verde),
      ],
    );
  }
}

class _Alerta extends StatelessWidget {
  const _Alerta(this.texto, this.cor);
  final String texto;
  final Color cor;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: cor.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: cor.withValues(alpha: 0.3)),
    ),
    child: Text(texto, style: TextStyle(fontSize: 12, color: cor)),
  );
}
