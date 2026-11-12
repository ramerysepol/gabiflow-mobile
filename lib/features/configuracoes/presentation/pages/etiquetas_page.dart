import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../data/config_http.dart';
import '../../data/providers.dart';
import '../../domain/etiqueta_modelo.dart';
import '../../domain/permissoes_config.dart';
import '../providers/config_providers.dart';
import '../widgets/comuns.dart';
import '../widgets/previa_etiqueta.dart';
import 'etiqueta_form_page.dart';

/// Configurações → Modelos de Etiquetas (settings:label_templates, como a página web).
/// Desativar e reativar usam PUT `{active}`; "Duplicar" cria uma cópia ativa.
class EtiquetasPage extends ConsumerWidget {
  const EtiquetasPage({super.key});

  Future<void> _abrir(
    BuildContext context,
    WidgetRef ref, [
    ModeloEtiqueta? m,
  ]) async {
    final salvou = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => EtiquetaFormPage(modelo: m)),
    );
    if (salvou == true) ref.invalidate(modelosEtiquetaProvider);
  }

  Future<void> _desativar(
    BuildContext context,
    WidgetRef ref,
    ModeloEtiqueta m,
  ) async {
    final ok = await confirmar(
      context,
      titulo: 'Desativar modelo?',
      conteudo: Text(
        '"${m.nome}" deixará de aparecer ao imprimir etiquetas. '
        'Você pode reativá-lo depois pelo menu do modelo.',
      ),
      rotuloConfirmar: 'Desativar',
      destrutivo: true,
    );
    if (!ok || !context.mounted) return;
    try {
      await ref.read(etiquetasRepositorioProvider).desativar(m.id!);
      ref.invalidate(modelosEtiquetaProvider);
      if (context.mounted) avisar(context, 'Modelo desativado');
    } on ConfigErro catch (e) {
      if (context.mounted) avisar(context, e.mensagem, erro: true);
    }
  }

  Future<void> _reativar(
    BuildContext context,
    WidgetRef ref,
    ModeloEtiqueta m,
  ) async {
    try {
      await ref.read(etiquetasRepositorioProvider).reativar(m.id!);
      ref.invalidate(modelosEtiquetaProvider);
      if (context.mounted) avisar(context, 'Modelo reativado');
    } on ConfigErro catch (e) {
      if (context.mounted) avisar(context, e.mensagem, erro: true);
    }
  }

  Future<void> _duplicar(
    BuildContext context,
    WidgetRef ref,
    ModeloEtiqueta m,
  ) async {
    try {
      await ref
          .read(etiquetasRepositorioProvider)
          .criar(
            ModeloEtiqueta(
              nome: '${m.nome} (cópia)',
              tipoPapel: m.tipoPapel,
              larguraPapel: m.larguraPapel,
              alturaPapel: m.alturaPapel,
              colunas: m.colunas,
              linhas: m.linhas,
              larguraEtiqueta: m.larguraEtiqueta,
              alturaEtiqueta: m.alturaEtiqueta,
              margemTopo: m.margemTopo,
              margemEsquerda: m.margemEsquerda,
              tamanhoFonte: m.tamanhoFonte,
              espacoHorizontal: m.espacoHorizontal,
              espacoVertical: m.espacoVertical,
            ),
          );
      ref.invalidate(modelosEtiquetaProvider);
      if (context.mounted) avisar(context, 'Modelo duplicado e ativo');
    } on ConfigErro catch (e) {
      if (context.mounted) avisar(context, e.mensagem, erro: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(temPermissaoProvider(PermissoesConfig.paginaEtiquetas))) {
      return const SemPermissao(titulo: 'Modelos de Etiquetas');
    }
    final async = ref.watch(modelosEtiquetaProvider);
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Modelos de Etiquetas')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrir(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Novo modelo'),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EstadoErro(
          mensagem: e is ConfigErro ? e.mensagem : 'Erro ao carregar modelos.',
          aoTentar: () => ref.invalidate(modelosEtiquetaProvider),
        ),
        data: (lista) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(modelosEtiquetaProvider);
            await ref.read(modelosEtiquetaProvider.future);
          },
          child: lista.isEmpty
              ? ListView(
                  children: const [
                    Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: Text('Nenhum modelo cadastrado.')),
                    ),
                  ],
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  itemCount: lista.length,
                  itemBuilder: (_, i) {
                    final m = lista[i];
                    return Card(
                      elevation: 0,
                      color: cs.surfaceContainerLow,
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: cs.outlineVariant.withValues(alpha: 0.4),
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => _abrir(context, ref, m),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              Opacity(
                                opacity: m.ativo ? 1 : 0.5,
                                child: SizedBox(
                                  width: 70,
                                  child: PreviaEtiqueta(modelo: m, altura: 96),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      m.nome,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                      ),
                                    ),
                                    Text(
                                      '${m.tipoPapel} (${m.larguraPapel}×${m.alturaPapel} mm)',
                                    ),
                                    Text(
                                      '${m.colunas} col × ${m.linhas} lin · '
                                      '${m.larguraEtiqueta}×${m.alturaEtiqueta} mm',
                                    ),
                                    const SizedBox(height: 4),
                                    Chip(
                                      label: Text(
                                        m.ativo ? 'Ativo' : 'Inativo',
                                      ),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuButton<String>(
                                onSelected: (v) {
                                  if (v == 'editar') _abrir(context, ref, m);
                                  if (v == 'duplicar')
                                    _duplicar(context, ref, m);
                                  if (v == 'desativar') {
                                    _desativar(context, ref, m);
                                  }
                                  if (v == 'reativar') {
                                    _reativar(context, ref, m);
                                  }
                                },
                                itemBuilder: (_) => [
                                  const PopupMenuItem(
                                    value: 'editar',
                                    child: Text('Editar'),
                                  ),
                                  const PopupMenuItem(
                                    value: 'duplicar',
                                    child: Text('Duplicar'),
                                  ),
                                  PopupMenuItem(
                                    value: m.ativo ? 'desativar' : 'reativar',
                                    child: Text(
                                      m.ativo ? 'Desativar' : 'Reativar',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
