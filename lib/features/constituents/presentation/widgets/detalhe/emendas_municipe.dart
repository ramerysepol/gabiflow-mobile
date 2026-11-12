import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/auth/modulos.dart';
import '../../../../../core/auth/permissoes.dart';
import '../../../../../core/formatacao/moeda.dart';
import '../../../../../core/theme/design_tokens.dart';
import '../../../../../core/widgets/shimmer_skeleton.dart';
import '../../../domain/formatacao_municipe.dart';
import '../../providers/constituent_provider.dart';
import 'info_widgets.dart';

/// "Emendas que pediu": destinações em que o munícipe é o solicitante.
/// Some sem a permissão `emendas:list` ou com o módulo desligado.
class EmendasDoMunicipeSecao extends ConsumerWidget {
  const EmendasDoMunicipeSecao({super.key, required this.municipeId});

  final String municipeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pode =
        ref.watch(temPermissaoProvider(Permissoes.emendasListar)) &&
        ref.watch(moduloHabilitadoProvider(Modulos.emendas));
    if (!pode) return const SizedBox.shrink();

    final async = ref.watch(municipeEmendasProvider(municipeId));
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpacing.md),
        TituloSecaoFicha(
          'Emendas que pediu'
          '${async.valueOrNull != null && async.value!.total > 0 ? ' (${async.value!.total})' : ''}',
        ),
        const SizedBox(height: AppSpacing.sm),
        async.when(
          loading: () => ShimmerSkeleton.card(height: 64),
          error: (_, __) => CartaoErroLista(
            mensagem: 'Não foi possível carregar as emendas',
            onTentar: () => ref.invalidate(municipeEmendasProvider(municipeId)),
          ),
          data: (r) {
            if (r.itens.isEmpty) {
              return const CartaoVazio(
                icone: Icons.volunteer_activism_outlined,
                texto:
                    'Este munícipe ainda não aparece como solicitante '
                    'de nenhuma destinação.',
              );
            }
            return Card(
              child: Column(
                children: [
                  for (final (i, d) in r.itens.indexed) ...[
                    ListTile(
                      dense: true,
                      isThreeLine: true,
                      title: Text(
                        d.objeto,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: tt.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        [
                          if (d.beneficiario != null) d.beneficiario!,
                          if (d.municipio != null) d.municipio!,
                          if (d.bairro != null && d.bairro!.isNotEmpty)
                            d.bairro!,
                          if (d.status != null) _rotuloStatus(d.status!),
                          if (d.atualizadaEm != null)
                            'atualizada ${dataDoTexto(d.atualizadaEm)}',
                        ].join(' · '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: tt.labelSmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      trailing: Text(
                        formatarMoedaCompacta(d.valor),
                        style: tt.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onTap: () =>
                          context.push('/home/emendas/destinacoes/${d.id}'),
                    ),
                    if (i < r.itens.length - 1)
                      const Divider(height: 1, indent: 16),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

String _rotuloStatus(String s) {
  final t = s.replaceAll('_', ' ').trim();
  return t.isEmpty ? t : '${t[0].toUpperCase()}${t.substring(1)}';
}
