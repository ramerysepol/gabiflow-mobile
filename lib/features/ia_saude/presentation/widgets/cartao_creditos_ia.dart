import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../data/ia_saude_repositorio.dart';
import '../providers/saldos_ia_provider.dart';
import 'chave_credito_form.dart';

const textoAjudaCreditos =
    'Os provedores não informam o saldo. Informe o saldo que aparece no site '
    'do provedor a cada recarga: o GabiFlow desconta o gasto ESTIMADO e avisa '
    'antes de acabar.';

/// Cartão "Créditos da IA" das telas de configuração. [origem]: `hub` na tela
/// de Inteligência Artificial; `bot` na tela do Bot. Nunca quebra a tela:
/// sem a rota no servidor mostra "indisponível"; sem permissão ou sem chaves,
/// não aparece.
class CartaoCreditosIa extends ConsumerWidget {
  const CartaoCreditosIa({super.key, required this.origem});

  final String origem;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(saldosIaProvider);
    return async.when(
      loading: () => const SizedBox.shrink(),
      error: (e, _) => e is IaSaudeErro && e.status == 403
          ? const SizedBox.shrink()
          : const _Moldura(
              child: Text(
                'Acompanhamento de créditos indisponível no momento',
                key: ValueKey('creditos_indisponivel'),
              ),
            ),
      data: (todas) {
        final chaves = todas.where((c) => c.origem == origem).toList();
        if (chaves.isEmpty) return const SizedBox.shrink();
        return _Moldura(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                textoAjudaCreditos,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              for (final c in chaves)
                ChaveCreditoForm(
                  key: ValueKey('${c.origem}:${c.provedor}'),
                  chave: c,
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Moldura extends StatelessWidget {
  const _Moldura({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Container(
        key: const ValueKey('cartao_creditos_ia'),
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: tema.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: tema.colorScheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.account_balance_wallet_outlined, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Créditos da IA',
                  style: tema.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            child,
          ],
        ),
      ),
    );
  }
}
