import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../../whatsapp/presentation/widgets/contato_acoes_widgets.dart';
import '../../data/models/constituent_model.dart';
import '../providers/constituent_provider.dart';
import '../widgets/detalhe/acoes_ficha.dart';
import '../widgets/detalhe/agenda_municipe.dart';
import '../widgets/detalhe/dados_ficha.dart';
import '../widgets/detalhe/demandas_municipe.dart';
import '../widgets/detalhe/documentos_municipe.dart';
import '../widgets/detalhe/emendas_municipe.dart';
import '../widgets/detalhe/info_widgets.dart';
import '../widgets/detalhe/interacoes_municipe.dart';
import '../../domain/formatacao_municipe.dart';

class ConstituentDetailPage extends ConsumerWidget {
  const ConstituentDetailPage({super.key, required this.id});

  final String id;

  String _initials(String nome) {
    final parts = nome.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return nome.isNotEmpty ? nome[0].toUpperCase() : '?';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(constituentDetailProvider(id));

    return Scaffold(
      body: asyncData.when(
        loading: () => const _LoadingSkeleton(),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 48),
              const SizedBox(height: AppSpacing.md),
              const Text('Erro ao carregar munícipe'),
              TextButton(
                onPressed: () => ref.invalidate(constituentDetailProvider(id)),
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
        data: (c) => _corpo(context, ref, c),
      ),
    );
  }

  Widget _corpo(BuildContext context, WidgetRef ref, ConstituentModel c) {
    final cs = Theme.of(context).colorScheme;
    final podeVerHistorico = ref.watch(
      temPermissaoProvider(Permissoes.interacoesVer),
    );
    final podeRegistrar = ref.watch(
      temPermissaoProvider(Permissoes.interacoesCriar),
    );
    final fone = (c.telefone ?? c.whatsapp ?? '').trim();

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 220,
          pinned: true,
          actions: [
            SePodeVer(
              permissao: Permissoes.eleitoresEditar,
              child: IconButton(
                icon: const Icon(Icons.edit_rounded),
                tooltip: 'Editar',
                onPressed: () {
                  HapticFeedback.lightImpact();
                  context.push('/home/constituents/$id/edit');
                },
              ),
            ),
            // O menu inteiro some sem permissão de excluir, porque hoje
            // "excluir" é o único item dele.
            if (ref.watch(temPermissaoProvider(Permissoes.eleitoresExcluir)))
              PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'excluir') _confirmarExclusao(context, ref, c.nome);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'excluir',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: Colors.red,
                        ),
                        SizedBox(width: 8),
                        Text('Excluir munícipe'),
                      ],
                    ),
                  ),
                ],
              ),
          ],
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              color: cs.primaryContainer,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 60),
                  Hero(
                    tag: 'avatar_$id',
                    child: CircleAvatar(
                      radius: 44,
                      backgroundColor: cs.primary,
                      child: Text(
                        _initials(c.nome),
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      c.nome,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: cs.onPrimaryContainer,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(AppSpacing.md),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              AcoesFicha(c: c).animate().fadeIn(delay: 100.ms),
              if (fone.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                OptOutWhatsappTile(telefone: fone),
              ],
              const SizedBox(height: AppSpacing.lg),
              DadosFicha(c: c),
              if (c.tags.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                const TituloSecaoFicha('Tags'),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final t in c.tags)
                      Chip(
                        label: Text(t),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              const TituloSecaoFicha('Observações'),
              const SizedBox(height: AppSpacing.sm),
              if ((c.notes ?? '').trim().isEmpty)
                const CartaoVazio(
                  icone: Icons.notes_rounded,
                  texto: 'Nenhuma observação registrada.',
                )
              else
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Text(
                      c.notes!,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ),

              // ── Demandas ────────────────────────────────────────────
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const TituloSecaoFicha('Demandas'),
                  TextButton.icon(
                    onPressed: () =>
                        context.push('/home/demands/new?eleitorId=$id'),
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: const Text('Nova', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
              DemandasDoMunicipe(constituentId: id),

              // ── Agenda (compromissos ligados ao munícipe) ───────────
              AgendaDoMunicipe(municipeId: id, nome: c.nome),

              // ── Emendas que pediu / Documentos ──────────────────────
              EmendasDoMunicipeSecao(municipeId: id),
              DocumentosDoMunicipe(municipeId: id, nome: c.nome),

              // ── Histórico de contatos ───────────────────────────────
              if (podeVerHistorico) ...[
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const TituloSecaoFicha('Histórico de contatos'),
                    if (podeRegistrar)
                      TextButton.icon(
                        onPressed: () => registrarInteracao(context, ref, id),
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: const Text(
                          'Registrar',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                  ],
                ),
                InteracoesDoMunicipe(constituentId: id),
              ],

              if (c.createdAt != null) ...[
                const SizedBox(height: AppSpacing.lg),
                Center(
                  child: Text(
                    [
                      'Cadastrado em ${dataDoTexto(c.createdAt)}',
                      if (c.updatedAt != null && c.updatedAt != c.createdAt)
                        'atualizado em ${dataDoTexto(c.updatedAt)}',
                    ].join(' · '),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xxl),
            ]),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmarExclusao(
    BuildContext context,
    WidgetRef ref,
    String nome,
  ) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir munícipe?'),
        content: Text(
          '$nome será removido da sua base. Essa ação pode ser desfeita apenas pelo suporte.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmado != true || !context.mounted) return;

    final ok = await ref.read(constituentFormProvider.notifier).delete(id);
    if (!context.mounted) return;

    if (ok) {
      ref.invalidate(constituentListProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$nome excluído'),
          backgroundColor: AppColors.successLight,
        ),
      );
      context.pop();
    } else {
      final err = ref.read(constituentFormProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err ?? 'Não foi possível excluir. Tente novamente.'),
          backgroundColor: AppColors.dangerLight,
        ),
      );
    }
  }
}

class _LoadingSkeleton extends StatelessWidget {
  const _LoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ShimmerSkeleton.card(height: 220),
        const SizedBox(height: AppSpacing.md),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            children: List.generate(
              4,
              (_) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: ShimmerSkeleton.card(height: 60),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
