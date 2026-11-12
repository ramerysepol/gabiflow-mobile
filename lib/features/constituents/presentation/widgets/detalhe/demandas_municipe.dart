import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/theme/design_tokens.dart';
import '../../../../../core/widgets/shimmer_skeleton.dart';
import '../../../../demands/presentation/widgets/demanda_chips.dart';
import '../../../domain/formatacao_municipe.dart';
import '../../providers/constituent_provider.dart';

// ─── Demandas do munícipe ────────────────────────────────────────────────────

class DemandasDoMunicipe extends ConsumerWidget {
  const DemandasDoMunicipe({super.key, required this.constituentId});

  final String constituentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(constituentDemandsProvider(constituentId));
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return async.when(
      loading: () => ShimmerSkeleton.card(height: 64),
      error: (_, __) => Card(
        child: ListTile(
          dense: true,
          leading: Icon(Icons.cloud_off_rounded, color: cs.error, size: 20),
          title: const Text('Não foi possível carregar as demandas'),
          trailing: TextButton(
            onPressed: () =>
                ref.invalidate(constituentDemandsProvider(constituentId)),
            child: const Text('Tentar'),
          ),
        ),
      ),
      data: (resp) {
        if (resp.items.isEmpty) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Icon(
                    Icons.inbox_outlined,
                    size: 20,
                    color: cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    'Nenhuma demanda registrada',
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          );
        }
        return Card(
          child: Column(
            children: [
              for (final (i, d) in resp.items.take(5).indexed) ...[
                ListTile(
                  dense: true,
                  leading: Icon(
                    Icons.assignment_outlined,
                    size: 20,
                    color: cs.primary,
                  ),
                  title: Text(
                    d.titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  subtitle: d.createdAt != null
                      ? Text(
                          dataDoTexto(d.createdAt!),
                          style: tt.labelSmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        )
                      : null,
                  trailing: DemandaStatusChip(d.status),
                  onTap: () => context.push('/home/demands/${d.id}'),
                ),
                if (i < resp.items.take(5).length - 1)
                  const Divider(height: 1, indent: 48),
              ],
              if (resp.total > 5)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Text(
                    '+ ${resp.total - 5} demanda(s)',
                    style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
