import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../data/models/alerta_painel_model.dart';
import '../../domain/rotas_legislativo.dart';
import 'chips_legislativo.dart';
import '../../domain/vocabulario.dart';

/// 4 indicadores do painel; cada um abre a lista filtrada correspondente.
class PainelKpis extends StatelessWidget {
  const PainelKpis({super.key, required this.kpis});
  final KpisLegislativo kpis;

  @override
  Widget build(BuildContext context) {
    final ano = DateTime.now().year;
    const p = '$rotaRaizLegislativo/proposicoes';
    final itens = [
      _Kpi(
        'Em tramitação',
        kpis.emTramitacao,
        'proposições ativas',
        Icons.description_outlined,
        Tom.info,
        '$p?situacao_grupo=tramitando',
      ),
      _Kpi(
        'Aprovadas em $ano',
        kpis.aprovadasNoAno,
        'aprovadas ou viraram norma',
        Icons.check_circle_outline,
        Tom.sucesso,
        '$p?situacao_grupo=aprovada&ano=$ano',
      ),
      _Kpi(
        'Tramitadas na semana',
        kpis.tramitadasSemana,
        'movimentação em 7 dias',
        Icons.history_rounded,
        Tom.aviso,
        p,
      ),
      _Kpi(
        'Alertas não lidos',
        kpis.alertasNaoLidos,
        'tramitou, votou, entrou em pauta',
        Icons.notifications_none_rounded,
        Tom.perigo,
        '$rotaRaizLegislativo/alertas?lido=0',
      ),
    ];
    return Column(
      children: [
        for (var i = 0; i < itens.length; i += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _KpiTile(itens[i])),
                  const SizedBox(width: 10),
                  Expanded(child: _KpiTile(itens[i + 1])),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Kpi {
  const _Kpi(
    this.rotulo,
    this.valor,
    this.sub,
    this.icone,
    this.tom,
    this.rota,
  );
  final String rotulo;
  final int valor;
  final String sub;
  final IconData icone;
  final Tom tom;
  final String rota;
}

class _KpiTile extends StatelessWidget {
  const _KpiTile(this.kpi);
  final _Kpi kpi;

  @override
  Widget build(BuildContext context) {
    final cor = corDoTom(context, kpi.tom);
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: () => context.push(kpi.rota),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      kpi.rotulo,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(kpi.icone, size: 18, color: cor),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${kpi.valor}',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                kpi.sub,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
