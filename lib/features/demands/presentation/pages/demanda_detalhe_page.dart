import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/network/friendly_error.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';
import '../providers/demanda_providers.dart';
import '../widgets/detalhe/detalhe_corpo.dart';
import '../widgets/detalhe/detalhe_menu.dart';

/// Detalhe da demanda: título na barra, cabeçalho, pedido, ações e seções
/// recolhíveis (ver `widgets/detalhe/`).
class DemandaDetalhePage extends ConsumerWidget {
  const DemandaDetalhePage({super.key, required this.id});

  final int id;

  Future<void> _excluir(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir demanda?'),
        content: const Text('Ela deixará de aparecer na Mesa.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await ref.read(demandaDataSourceProvider).excluir(id);
      ref.read(demandaListaProvider.notifier).recarregar(silencioso: true);
      if (context.mounted) context.pop();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(mensagemAmigavel(e))));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(demandaDetalheProvider(id));
    final podeEditar = ref.watch(
      temPermissaoProvider(Permissoes.demandasEditar),
    );
    final podeExcluir = ref.watch(
      temPermissaoProvider(Permissoes.demandasExcluir),
    );
    final podeEmenda = ref.watch(temPermissaoProvider(Permissoes.emendasCriar));

    return Scaffold(
      appBar: AppBar(
        title: Text(
          async.valueOrNull?.titulo ?? 'Demanda',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (async.hasValue)
            DetalheMenu(
              demanda: async.requireValue,
              podeEditar: podeEditar,
              podeEmenda: podeEmenda,
              podeExcluir: podeExcluir,
              aoExcluir: () => _excluir(context, ref),
            ),
        ],
      ),
      body: async.when(
        loading: () => ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            ShimmerSkeleton.card(height: 140),
            const SizedBox(height: AppSpacing.md),
            ShimmerSkeleton.card(height: 120),
          ],
        ),
        error: (e, _) => AppEmptyState(
          title: 'Não foi possível abrir a demanda',
          subtitle: mensagemAmigavel(e),
          actionLabel: 'Tentar de novo',
          onAction: () => ref.invalidate(demandaDetalheProvider(id)),
        ),
        data: (d) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(demandaDetalheProvider(id));
            await ref.read(demandaDetalheProvider(id).future);
          },
          child: DetalheCorpo(demanda: d),
        ),
      ),
    );
  }
}
