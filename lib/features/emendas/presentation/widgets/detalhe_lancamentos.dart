import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/formatacao/moeda.dart';
import '../../data/models/destinacao_detalhe_modelos.dart';
import '../../domain/formatacao_emendas.dart';
import 'emendas_comuns.dart';

/// Lançamentos financeiros vinculados à destinação (Finanças).
class DetalheLancamentos extends StatelessWidget {
  const DetalheLancamentos({
    super.key,
    required this.destinacaoId,
    required this.lancamentos,
    required this.podeLancar,
  });

  final int destinacaoId;
  final List<LancamentoVinculado> lancamentos;
  final bool podeLancar;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final total = lancamentos
        .where((l) => l.status != 'cancelado')
        .fold<double>(0, (s, l) => s + l.valor);
    return CartaoSecao(
      titulo: 'Lançamentos financeiros (${lancamentos.length})',
      icone: Icons.account_balance_wallet_outlined,
      acao: podeLancar
          ? TextButton.icon(
              onPressed: () =>
                  context.push(urlLancarDespesaVinculada(destinacaoId)),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Lançar despesa'),
            )
          : null,
      child: lancamentos.isEmpty
          ? const VazioCartao(
              'Nenhuma despesa do gabinete vinculada a esta destinação.',
            )
          : Column(
              children: [
                for (final l in lancamentos)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(
                      l.descricao,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text('${l.competencia} · ${l.status}'),
                    onTap: () =>
                        context.push('/home/financeiro/lancamentos/${l.id}'),
                    trailing: Text(
                      formatarMoedaCompacta(l.valor),
                      style: tt.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                const Divider(),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'Total (sem cancelados): ${formatarMoeda(total)}',
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ),
              ],
            ),
    );
  }
}
