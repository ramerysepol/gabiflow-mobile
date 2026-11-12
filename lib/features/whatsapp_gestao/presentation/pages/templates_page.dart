import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/gestao_http.dart';
import '../../domain/permissoes_gestao.dart';
import '../../domain/template_logica.dart';
import '../providers/templates_providers.dart';
import '../widgets/dialogos_gestao.dart';
import '../widgets/gestao_comuns.dart';
import '../widgets/template_card.dart';
import 'template_novo_page.dart';

/// Templates da Meta (web: /dashboard/whatsapp/templates).
class TemplatesPage extends ConsumerStatefulWidget {
  const TemplatesPage({super.key});

  @override
  ConsumerState<TemplatesPage> createState() => _State();
}

class _State extends ConsumerState<TemplatesPage> {
  bool _sincronizando = false;

  Future<void> _sincronizar() async {
    setState(() => _sincronizando = true);
    try {
      final msg = await ref.read(templatesDataSourceProvider).sincronizar();
      if (mounted) avisar(context, msg);
      ref.invalidate(templatesMetaProvider);
    } catch (e) {
      if (mounted) avisar(context, textoErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _sincronizando = false);
    }
  }

  Future<void> _excluir(TemplateMeta t) async {
    final ok = await confirmarAcao(
      context,
      titulo: 'Excluir template?',
      texto:
          'O template "${t.nome}" será excluído na Meta e no GabiFlow. '
          'Campanhas que usam esse template deixam de poder ser enviadas. '
          'A ação não pode ser desfeita.',
      rotulo: 'Excluir',
      perigosa: true,
    );
    if (!ok || !mounted) return;
    final feito = await executarComAviso(
      context,
      () => ref.read(templatesDataSourceProvider).excluir(t),
      sucesso: 'Template excluído',
    );
    if (feito) ref.invalidate(templatesMetaProvider);
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(PermissoesGestao.templates))) {
      return const SemPermissao(titulo: 'Templates Meta');
    }
    final filtro = ref.watch(filtroTemplateProvider);
    final async = ref.watch(templatesMetaProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Templates Meta'),
        actions: [
          IconButton(
            tooltip: 'Sincronizar com a Meta',
            onPressed: _sincronizando ? null : _sincronizar,
            icon: _sincronizando
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const TemplateNovoPage()),
          );
          ref.invalidate(templatesMetaProvider);
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Novo template'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(templatesMetaProvider);
          await ref
              .read(templatesMetaProvider.future)
              .then((_) {}, onError: (_) {});
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenH,
            AppSpacing.md,
            AppSpacing.screenH,
            96,
          ),
          children: [
            ChipsEscolha<String?>(
              valores: [for (final (v, _) in filtrosTemplate) v],
              atual: filtro,
              rotulo: (v) => filtrosTemplate.firstWhere((f) => f.$1 == v).$2,
              onMudou: (v) =>
                  ref.read(filtroTemplateProvider.notifier).state = v,
            ),
            const SizedBox(height: AppSpacing.md),
            ...async.when(
              loading: () => const [
                Padding(
                  padding: EdgeInsets.all(AppSpacing.xl),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
              error: (e, _) => [
                SizedBox(
                  height: 240,
                  child: ErroCarregar(
                    erro: e,
                    onTentar: () => ref.invalidate(templatesMetaProvider),
                  ),
                ),
              ],
              data: (todos) {
                final lista = filtrarTemplates(todos, filtro);
                if (lista.isEmpty) {
                  return const [SemDados('Nenhum template encontrado.')];
                }
                return [
                  for (final t in lista)
                    TemplateCard(
                      t: t,
                      onTap: () => mostrarDetalheTemplate(context, t),
                      onExcluir: () => _excluir(t),
                    ),
                ];
              },
            ),
          ],
        ),
      ),
    );
  }
}
