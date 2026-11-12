import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/formatacao/moeda.dart';
import '../../data/models/saldo_models.dart';
import '../../domain/semaforo.dart';
import '../../domain/vocabulario.dart';
import 'barra_saldo.dart';
import 'fin_chip.dart';
import 'fin_cores.dart';
import 'fin_estados.dart';

/// Card de uma verba no mes: barra gasto/previsto/saldo, prestacao e rubricas.
class PainelVerbaCard extends ConsumerWidget {
  const PainelVerbaCard({
    super.key,
    required this.verba,
    required this.competencia,
  });

  final SaldoVerba verba;
  final String competencia;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final podeConfig = ref.watch(
      temPermissaoProvider(Permissoes.financasConfig),
    );
    final semValor = verba.valor <= 0;
    final alerta = nivelAlerta(verba.percentual, temLimite: !semValor);
    final despesas = verba.rubricas
        .where((r) => r.rubrica.tipo == 'despesa')
        .toList();
    return FinCartao(
      onTap: () => context.push(
        '/home/financeiro/lancamentos?competencia=$competencia&verba=${verba.id}',
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      verba.nome,
                      style: tt.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      labelTipoVerba[verba.tipo] ?? verba.tipo,
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      semValor
                          ? 'Valor mensal não informado'
                          : '${formatarMoeda(verba.valor)} por mês'
                                '${verba.periodicidade == 'anual' ? ' (1/12 do anual)' : ''}',
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Saldo do mês', style: tt.labelSmall),
                  Text(
                    semValor ? '—' : formatarMoedaCompacta(verba.saldo),
                    style: tt.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: verba.saldo < 0 ? corEstouro : null,
                    ),
                  ),
                  if (verba.statusPrestacao != null) ...[
                    const SizedBox(height: 2),
                    FinChip(
                      'Prestação ${(labelPrestacao[verba.statusPrestacao] ?? '').toLowerCase()}',
                      verba.fechada ? corOk : corInfo,
                      icone: verba.fechada ? Icons.lock_outline : null,
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (semValor)
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: podeConfig
                  ? () => context.push('/home/financeiro/configuracoes')
                  : null,
              child: FinChip(
                podeConfig
                    ? 'Informe o valor mensal da verba nas configurações'
                    : 'Valor mensal da verba não informado',
                corAtencao,
                icone: Icons.info_outline,
              ),
            )
          else
            BarraSaldo(
              valor: verba.valor,
              gasto: verba.gasto,
              previsto: verba.previsto,
              alerta: alerta,
              legenda: true,
            ),
          const SizedBox(height: 12),
          if (despesas.isEmpty)
            Text(
              'Nenhuma rubrica de despesa ativa nesta verba.',
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            )
          else
            for (final r in despesas)
              _LinhaRubrica(r: r, competencia: competencia, verbaId: verba.id),
        ],
      ),
    );
  }
}

class _LinhaRubrica extends StatelessWidget {
  const _LinhaRubrica({
    required this.r,
    required this.competencia,
    required this.verbaId,
  });
  final SaldoRubrica r;
  final String competencia;
  final int verbaId;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final cor = corAlerta(r.alerta);
    final semTeto = r.teto == null;
    final estourou = (r.saldo ?? 0) < 0;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => context.push(
        '/home/financeiro/lancamentos?competencia=$competencia&verba=$verbaId&rubrica=${r.rubrica.id}',
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Semantics(
                  label: labelNivelAlerta[r.alerta],
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: cor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    r.rubrica.nome,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                Text(
                  semTeto ? '—' : '${r.percentual.round()}%',
                  style: tt.labelMedium?.copyWith(
                    color: cor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            BarraSaldo(
              valor: r.teto,
              gasto: r.gasto,
              previsto: r.previsto,
              alerta: r.alerta,
              altura: 6,
            ),
            const SizedBox(height: 3),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${formatarMoedaCompacta(r.gasto)}'
                  '${r.previsto > 0 ? ' + ${formatarMoedaCompacta(r.previsto)} prev.' : ''}',
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
                Text(
                  semTeto
                      ? 'sem teto'
                      : estourou
                      ? 'estourou ${formatarMoedaCompacta(-(r.saldo ?? 0))}'
                      : 'saldo ${formatarMoedaCompacta(r.saldo ?? 0)} · teto ${formatarMoedaCompacta(r.teto)}',
                  style: tt.bodySmall?.copyWith(
                    color: estourou ? corEstouro : cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
