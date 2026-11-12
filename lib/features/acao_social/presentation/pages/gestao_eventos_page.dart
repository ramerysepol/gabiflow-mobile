import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../data/models/acao_social_models.dart';
import '../../domain/acao_social_permissoes.dart';
import '../providers/acao_social_providers.dart';
import '../providers/gestao_providers.dart';
import '../widgets/acao_social_widgets.dart';
import '../widgets/evento_qr_sheet.dart';

/// Configuracoes > Acao Social do painel: TODOS os eventos (inclusive
/// finalizados e cancelados) com editar, QR Code/link e encerrar/reativar.
class GestaoEventosPage extends ConsumerWidget {
  const GestaoEventosPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(
      temPermissaoProvider(PermissoesAcaoSocialConfig.configurar),
    );
    if (!config) return const SemPermissao(titulo: 'Gerenciar eventos');

    final async = ref.watch(eventosGestaoProvider);
    final podeCriar = ref.watch(
      temPermissaoProvider(Permissoes.acaoSocialCriar),
    );
    final podeEditar = ref.watch(
      temPermissaoProvider(Permissoes.acaoSocialEditar),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gerenciar eventos'),
        actions: [
          IconButton(
            tooltip: 'Especialidades do catálogo',
            onPressed: () => context.push('/home/acao-social/especialidades'),
            icon: const Icon(Icons.medical_services_outlined),
          ),
          IconButton(
            tooltip: 'Atualizar',
            onPressed: () => ref.invalidate(eventosGestaoProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: podeCriar
          ? FloatingActionButton.extended(
              heroTag: 'fab_acao_social_novo_evento',
              onPressed: () => context.push('/home/acao-social/eventos/novo'),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Novo evento'),
            )
          : null,
      body: SafeArea(
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => AppEmptyState(
            title: 'Não foi possível carregar',
            subtitle: mensagemErroAcaoSocial(e),
            actionLabel: 'Tentar novamente',
            onAction: () => ref.invalidate(eventosGestaoProvider),
          ),
          data: (lista) => lista.isEmpty
              ? const AppEmptyState(
                  title: 'Nenhum evento criado',
                  subtitle: 'Toque em "Novo evento" para começar.',
                )
              : RefreshIndicator(
                  onRefresh: () async => ref.invalidate(eventosGestaoProvider),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.sm,
                      AppSpacing.md,
                      96,
                    ),
                    itemCount: lista.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (_, i) =>
                        _CartaoEvento(evento: lista[i], podeEditar: podeEditar),
                  ),
                ),
        ),
      ),
    );
  }
}

class _CartaoEvento extends ConsumerWidget {
  const _CartaoEvento({required this.evento, required this.podeEditar});

  final EventoAcaoSocial evento;
  final bool podeEditar;

  Future<void> _mudarStatus(
    BuildContext context,
    WidgetRef ref,
    String novo,
    String verbo,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$verbo evento'),
        content: Text(
          novo == 'ativo'
              ? 'Reativar "${evento.nome}"? Ele volta a aceitar atendimentos.'
              : '$verbo "${evento.nome}"? Ele deixa de aparecer entre os eventos ativos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(verbo),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final m = ScaffoldMessenger.of(context);
    try {
      await ref.read(acaoSocialGestaoDataSourceProvider).atualizarEvento(
        evento.id,
        {'status': novo},
      );
      invalidarEventosWidget(ref, evento.id);
      m.showSnackBar(const SnackBar(content: Text('Evento atualizado.')));
    } catch (e) {
      m.showSnackBar(SnackBar(content: Text(mensagemErroAcaoSocial(e))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    evento.nome,
                    style: tt.titleSmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                StatusChip(
                  rotulo: rotuloStatusEvento(evento.status),
                  cor: corStatusEvento(evento.status),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              [
                formatarData(evento.dataEvento),
                'tag ${evento.tag}',
                '${evento.totalUtilizadas}/${evento.totalVagas} vagas',
              ].join(' · '),
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                TextButton.icon(
                  onPressed: () =>
                      context.push('/home/acao-social/evento/${evento.id}'),
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: const Text('Abrir'),
                ),
                TextButton.icon(
                  onPressed: () => EventoQrSheet.mostrar(context, evento),
                  icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                  label: const Text('QR Code'),
                ),
                if (podeEditar) ...[
                  TextButton.icon(
                    onPressed: () => context.push(
                      '/home/acao-social/eventos/${evento.id}/editar',
                    ),
                    icon: const Icon(Icons.edit_rounded, size: 18),
                    label: const Text('Editar'),
                  ),
                  if (evento.ativo)
                    TextButton.icon(
                      onPressed: () =>
                          _mudarStatus(context, ref, 'finalizado', 'Encerrar'),
                      icon: const Icon(Icons.flag_rounded, size: 18),
                      label: const Text('Encerrar'),
                    )
                  else
                    TextButton.icon(
                      onPressed: () =>
                          _mudarStatus(context, ref, 'ativo', 'Reativar'),
                      icon: const Icon(Icons.replay_rounded, size: 18),
                      label: const Text('Reativar'),
                    ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
