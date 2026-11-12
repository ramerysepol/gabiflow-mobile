import 'package:flutter/material.dart';

import '../../../../core/formatacao/moeda.dart';
import '../../data/models/lancamento_models.dart';
import 'fin_cores.dart';
import 'fin_estados.dart';

/// Totais da lista filtrada: despesas, receitas, previsto, pago.
class ListaTotais extends StatelessWidget {
  const ListaTotais({super.key, required this.totais, required this.total});
  final TotaisLancamentos totais;
  final int total;

  @override
  Widget build(BuildContext context) {
    final itens = [
      (
        'Despesas',
        totais.despesas,
        corEstouro,
        '$total lançamento${total == 1 ? '' : 's'}',
      ),
      ('Receitas', totais.receitas, corOk, null),
      ('Previsto', totais.previsto, corAtencao, null),
      ('Pago', totais.pago, corInfo, null),
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 2.4,
      children: [
        for (final (rotulo, valor, cor, extra) in itens)
          FinCartao(
            padding: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: cor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      rotulo,
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  formatarMoeda(valor),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                if (extra != null)
                  Text(extra, style: Theme.of(context).textTheme.labelSmall),
              ],
            ),
          ),
      ],
    );
  }
}
