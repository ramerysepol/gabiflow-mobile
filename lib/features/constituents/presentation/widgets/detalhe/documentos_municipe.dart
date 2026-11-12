import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/auth/permissoes.dart';
import '../../../../../core/theme/design_tokens.dart';
import '../../../../../core/widgets/shimmer_skeleton.dart';
import '../../../domain/formatacao_municipe.dart';
import '../../providers/constituent_provider.dart';
import 'info_widgets.dart';

/// "Documentos" na ficha: lista os documentos ligados ao munícipe e abre a
/// criação/geração de um novo já vinculado a ele.
class DocumentosDoMunicipe extends ConsumerWidget {
  const DocumentosDoMunicipe({
    super.key,
    required this.municipeId,
    required this.nome,
  });

  final String municipeId;
  final String nome;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final podeVer = ref.watch(
      temPermissaoProvider(Permissoes.documentosListar),
    );
    final podeCriar = ref.watch(
      temPermissaoProvider(Permissoes.documentosCriar),
    );
    if (!podeVer && !podeCriar) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const TituloSecaoFicha('Documentos'),
            if (podeCriar)
              TextButton.icon(
                onPressed: () => context.push(
                  '/home/documentos/novo?constituentId=$municipeId'
                  '&constituentName=${Uri.encodeQueryComponent(nome)}',
                ),
                icon: const Icon(Icons.note_add_rounded, size: 16),
                label: const Text(
                  'Enviar/gerar',
                  style: TextStyle(fontSize: 12),
                ),
              ),
          ],
        ),
        if (podeVer) _Lista(municipeId: municipeId),
      ],
    );
  }
}

class _Lista extends ConsumerWidget {
  const _Lista({required this.municipeId});
  final String municipeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(municipeDocumentosProvider(municipeId));
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return async.when(
      loading: () => ShimmerSkeleton.card(height: 64),
      error: (e, _) => CartaoErroLista(
        mensagem: 'Não foi possível carregar os documentos',
        onTentar: () => ref.invalidate(municipeDocumentosProvider(municipeId)),
      ),
      data: (docs) {
        if (docs.isEmpty) {
          return const CartaoVazio(
            icone: Icons.description_outlined,
            texto: 'Nenhum documento vinculado a este munícipe.',
          );
        }
        return Card(
          child: Column(
            children: [
              for (final (i, d) in docs.take(10).indexed) ...[
                ListTile(
                  dense: true,
                  leading: Icon(
                    Icons.description_outlined,
                    size: 20,
                    color: cs.primary,
                  ),
                  title: Text(
                    d.titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    [
                      if (d.tipo.isNotEmpty) d.tipo,
                      if (d.status != null) d.status!,
                      if (d.criadoEm != null) dataDoTexto(d.criadoEm),
                    ].join(' · '),
                    style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                  onTap: () => context.push('/home/documentos/${d.id}'),
                ),
                if (i < docs.take(10).length - 1)
                  const Divider(height: 1, indent: 48),
              ],
              if (docs.length > 10)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Text(
                    '+ ${docs.length - 10} documento(s)',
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
