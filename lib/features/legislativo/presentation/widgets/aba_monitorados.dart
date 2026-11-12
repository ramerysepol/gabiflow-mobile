import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../data/datasources/legislativo_http.dart';
import '../../data/models/monitorado_model.dart';
import '../../domain/monitorados_logica.dart';
import '../providers/configuracao_providers.dart';
import '../providers/legislativo_providers.dart';
import '../providers/monitorados_providers.dart';
import 'cartao_monitorado.dart';
import 'estados_legislativo.dart';
import 'form_monitorado_sheet.dart';

/// Aba "Parlamentares e temas": lista agrupada, cadastro, edicao e remocao.
class AbaMonitorados extends ConsumerWidget {
  const AbaMonitorados({super.key});

  void _aviso(BuildContext c, String t) =>
      ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _formulario(
    BuildContext context,
    WidgetRef ref, {
    Monitorado? editar,
  }) async {
    final ds = ref.read(gestaoDataSourceProvider);
    final casa = ref.read(casaProvider).valueOrNull;
    final ok = await abrirFormMonitorado(
      context,
      inicial: editar,
      fonteManual: casa == null || casa.fonte == 'manual',
      onBuscar: ds.buscarParlamentarMonitorado,
      onSalvar: (corpo) async {
        if (editar == null) {
          await ds.criarMonitorado(corpo);
        } else {
          await ds.atualizarMonitorado(editar.id, corpo);
        }
      },
    );
    if (ok == true) {
      atualizarMonitorados(ref);
      if (context.mounted) {
        _aviso(
          context,
          editar == null
              ? 'Monitorado adicionado. As proposições chegam na próxima sincronização.'
              : 'Monitorado atualizado',
        );
      }
    }
  }

  Future<void> _remover(
    BuildContext context,
    WidgetRef ref,
    Monitorado m,
  ) async {
    final confirma = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Deixar de monitorar ${m.nome}?'),
        content: const Text('As proposições já importadas continuam na lista.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (confirma != true) return;
    try {
      await ref.read(gestaoDataSourceProvider).removerMonitorado(m.id);
      atualizarMonitorados(ref);
      if (context.mounted) _aviso(context, 'Monitorado removido');
    } catch (e) {
      if (context.mounted) _aviso(context, mensagemDeErro(e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pode = ref.watch(
      temPermissaoProvider(Permissoes.legislativoGerenciar),
    );
    final async = ref.watch(monitoradosProvider);
    final casa = ref.watch(casaProvider).valueOrNull;
    return async.when(
      loading: () => const CarregandoLegislativo(altura: 110),
      error: (e, _) => ErroLegislativoView(
        mensagem: mensagemDeErro(e),
        onTentar: () => ref.invalidate(monitoradosProvider),
      ),
      data: (todos) {
        final g = separarMonitorados(todos);
        final vazio = g.parlamentares.isEmpty && g.temas.isEmpty;
        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(monitoradosProvider);
            await ref.read(monitoradosProvider.future).catchError((_) => todos);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              if (pode)
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: () => _formulario(context, ref),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Novo monitorado'),
                  ),
                ),
              if (casa != null && !casa.capacidades.tema && g.temas.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'A fonte desta Casa não oferece busca por tema: os temas ficam cadastrados, mas não são sincronizados.',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
              if (vazio)
                const VazioLegislativo(
                  icone: Icons.person_search_outlined,
                  titulo: 'Nenhum monitorado ainda',
                  descricao:
                      'Acompanhe parlamentares da mesma Casa e temas de interesse: as proposições deles entram na lista como “Monitorada” e geram alertas.',
                )
              else ...[
                _Grupo(
                  'Parlamentares',
                  g.parlamentares,
                  pode,
                  ref,
                  context,
                  this,
                ),
                _Grupo('Temas', g.temas, pode, ref, context, this),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _Grupo extends StatelessWidget {
  const _Grupo(
    this.titulo,
    this.itens,
    this.pode,
    this.ref,
    this.ctx,
    this.aba,
  );
  final String titulo;
  final List<Monitorado> itens;
  final bool pode;
  final WidgetRef ref;
  final BuildContext ctx;
  final AbaMonitorados aba;

  @override
  Widget build(BuildContext context) {
    if (itens.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 14, 0, 8),
          child: Text(
            '$titulo (${itens.length})'.toUpperCase(),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              letterSpacing: 1,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        for (final m in itens)
          CartaoMonitorado(
            monitorado: m,
            podeGerenciar: pode,
            onEditar: () => aba._formulario(ctx, ref, editar: m),
            onRemover: () => aba._remover(ctx, ref, m),
          ),
      ],
    );
  }
}
