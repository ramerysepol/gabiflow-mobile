import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/formatacao/moeda.dart';
import '../../data/models/lancamento_models.dart';
import '../../data/models/saldo_models.dart';
import '../../domain/formatos.dart';
import 'fin_chip.dart';
import 'fin_cores.dart';
import 'fin_estados.dart';

/// Rubricas em atencao/estouro no mes; toque abre a lista filtrada.
class PainelAlertas extends StatelessWidget {
  const PainelAlertas({
    super.key,
    required this.alertas,
    required this.competencia,
  });
  final List<SaldoRubrica> alertas;
  final String competencia;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return FinCartao(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                size: 18,
                color: corAtencao,
              ),
              const SizedBox(width: 6),
              Text(
                'Alertas de teto',
                style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (alertas.isEmpty)
            Text(
              'Nenhuma rubrica acima do percentual de alerta neste mês.',
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            )
          else
            for (final a in alertas)
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => context.push(
                  '/home/financeiro/lancamentos?competencia=$competencia&rubrica=${a.rubrica.id}',
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      ChipAlerta(a.alerta),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              a.rubrica.nome,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: tt.bodyMedium,
                            ),
                            Text(
                              '${a.percentual.round()}% · ${formatarMoedaCompacta(a.gasto + a.previsto)}'
                              '${a.teto != null ? ' de ${formatarMoedaCompacta(a.teto)}' : ''}',
                              style: tt.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, size: 18),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

/// Proximos vencimentos (lancamentos previstos); toque abre o detalhe.
class PainelVencimentos extends StatelessWidget {
  const PainelVencimentos({super.key, required this.itens});
  final List<LancamentoResumo> itens;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final hoje = DateTime.now();
    return FinCartao(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.event_outlined, size: 18),
              const SizedBox(width: 6),
              Text(
                'Próximos vencimentos',
                style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (itens.isEmpty)
            Text(
              'Nenhum lançamento previsto a vencer.',
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            )
          else
            for (final l in itens)
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () =>
                    context.push('/home/financeiro/lancamentos/${l.id}'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      _ChipDias(diasAteVencimento(l.vencimento, hoje)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l.descricao,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: tt.bodyMedium,
                            ),
                            Text(
                              '${l.rubricaNome}${l.fornecedorNome != null ? ' · ${l.fornecedorNome}' : ''}'
                              '${l.vencimento != null ? ' · ${dataCurta(l.vencimento)}' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: tt.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        formatarMoedaCompacta(l.valor),
                        style: tt.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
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

class _ChipDias extends StatelessWidget {
  const _ChipDias(this.dias);
  final int? dias;

  @override
  Widget build(BuildContext context) {
    final cor = dias == null
        ? corNeutra
        : dias! < 0
        ? corEstouro
        : dias! <= 7
        ? corAtencao
        : corOk;
    return FinChip(textoDias(dias), cor);
  }
}
