import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../data/models/gestao_models.dart';
import '../../domain/acao_social_permissoes.dart';
import '../../domain/categoria_especialidade.dart';
import '../providers/acao_social_providers.dart';
import '../providers/gestao_providers.dart';
import '../widgets/especialidade_form_sheet.dart';

/// Catalogo de especialidades do tenant (Configuracoes > Acao Social >
/// Especialidades do Catalogo no painel). Exige a permissao de configuracao.
class EspecialidadesCatalogoPage extends ConsumerWidget {
  const EspecialidadesCatalogoPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pode = ref.watch(
      temPermissaoProvider(PermissoesAcaoSocialConfig.configurar),
    );
    if (!pode) return const SemPermissao(titulo: 'Especialidades');

    final async = ref.watch(catalogoCompletoProvider);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Especialidades do catálogo'),
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            onPressed: () => ref.invalidate(catalogoCompletoProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      // As rotas do catalogo exigem so' a permissao de configuracao.
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_acao_social_catalogo',
        onPressed: () => _novo(context, ref, async.valueOrNull?.length ?? 0),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nova'),
      ),
      body: SafeArea(
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => AppEmptyState(
            title: 'Não foi possível carregar',
            subtitle: mensagemErroAcaoSocial(e),
            actionLabel: 'Tentar novamente',
            onAction: () => ref.invalidate(catalogoCompletoProvider),
          ),
          data: (lista) {
            if (lista.isEmpty) {
              return const AppEmptyState(
                title: 'Nenhuma especialidade',
                subtitle: 'Toque em "Nova" para cadastrar a primeira.',
              );
            }
            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(catalogoCompletoProvider),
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
                itemBuilder: (_, i) {
                  final esp = lista[i];
                  return Card(
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      onTap: () => _editar(context, ref, esp),
                      title: Text(
                        esp.nome,
                        style: esp.ativo
                            ? null
                            : tt.bodyLarge?.copyWith(color: cs.outline),
                      ),
                      subtitle: Text(
                        '${rotuloCategoria(esp.categoria)} · ${esp.slug}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Switch(
                            value: esp.ativo,
                            onChanged: (v) => _alternar(context, ref, esp, v),
                          ),
                          IconButton(
                            tooltip: 'Excluir',
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              color: cs.error,
                            ),
                            onPressed: () => _excluir(context, ref, esp),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _executar(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() acao,
    String sucesso,
  ) async {
    final m = ScaffoldMessenger.of(context);
    try {
      await acao();
      ref.invalidate(catalogoCompletoProvider);
      ref.invalidate(catalogoAtivasProvider);
      m.showSnackBar(SnackBar(content: Text(sucesso)));
    } catch (e) {
      m.showSnackBar(SnackBar(content: Text(mensagemErroAcaoSocial(e))));
    }
  }

  Future<void> _novo(
    BuildContext context,
    WidgetRef ref,
    int ordemPadrao,
  ) async {
    final d = await EspecialidadeFormSheet.mostrar(
      context,
      ordemPadrao: ordemPadrao,
    );
    if (d == null || !context.mounted) return;
    await _executar(
      context,
      ref,
      () => ref
          .read(acaoSocialGestaoDataSourceProvider)
          .criarEspecialidade(
            nome: d.nome,
            categoria: d.categoria,
            ordem: d.ordem,
            ativo: d.ativo,
          ),
      'Especialidade "${d.nome}" criada.',
    );
  }

  Future<void> _editar(
    BuildContext context,
    WidgetRef ref,
    EspecialidadeCatalogo esp,
  ) async {
    final d = await EspecialidadeFormSheet.mostrar(
      context,
      existente: esp,
      ordemPadrao: esp.ordem,
    );
    if (d == null || !context.mounted) return;
    await _executar(
      context,
      ref,
      () => ref.read(acaoSocialGestaoDataSourceProvider).atualizarEspecialidade(
        esp.id,
        {
          'nome': d.nome,
          'categoria': d.categoria,
          'ordem': d.ordem,
          'ativo': d.ativo,
        },
      ),
      'Especialidade "${d.nome}" atualizada.',
    );
  }

  Future<void> _alternar(
    BuildContext context,
    WidgetRef ref,
    EspecialidadeCatalogo esp,
    bool ativo,
  ) {
    return _executar(
      context,
      ref,
      () => ref.read(acaoSocialGestaoDataSourceProvider).atualizarEspecialidade(
        esp.id,
        {'ativo': ativo},
      ),
      ativo ? '"${esp.nome}" ativada.' : '"${esp.nome}" desativada.',
    );
  }

  Future<void> _excluir(
    BuildContext context,
    WidgetRef ref,
    EspecialidadeCatalogo esp,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir especialidade'),
        content: Text(
          'Remover "${esp.nome}" do catálogo? Eventos e atendimentos já criados não são afetados.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await _executar(
      context,
      ref,
      () => ref
          .read(acaoSocialGestaoDataSourceProvider)
          .excluirEspecialidade(esp.id),
      '"${esp.nome}" removida do catálogo.',
    );
  }
}
