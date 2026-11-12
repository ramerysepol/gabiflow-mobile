import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/network/friendly_error.dart';
import '../../../demands/data/datasources/erro_api.dart';
import '../../data/models/envelope_modelos.dart';
import '../providers/emendas_atualizado.dart';
import '../providers/envelopes_providers.dart';
import '../widgets/detalhe_prazos.dart';
import '../widgets/detalhe_timeline.dart';
import '../widgets/emenda_cabecalho.dart';
import '../widgets/emenda_dados_card.dart';
import '../widgets/emenda_destinacoes_card.dart';
import '../widgets/emendas_comuns.dart';
import '../widgets/sheet_emenda_form.dart';

/// Detalhe do envelope: cabeçalho, destinações, dados, prazos e linha do tempo.
class EmendaDetalhePage extends ConsumerWidget {
  const EmendaDetalhePage({super.key, required this.id});
  final int id;

  void _recarregar(WidgetRef ref) => emendasAtualizado(ref);

  Future<void> _excluir(
    BuildContext context,
    WidgetRef ref,
    EmendaDetalhe e,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Excluir emenda?'),
        content: Text(
          'A emenda "${e.base.titulo}" e as ${e.destinacoes.length} '
          'destinação(ões) dela saem das listas e dos totais (exclusão lógica).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(c).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Excluir emenda'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await ref.read(emendasEnvelopesDsProvider).excluir(id);
      emendasAtualizado(ref);
      if (!context.mounted) return;
      avisar(context, 'Emenda excluída');
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/home/emendas/emendas');
      }
    } catch (err) {
      if (context.mounted) {
        avisar(context, err is ErroApi ? err.mensagem : mensagemAmigavel(err));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(temPermissaoProvider(Permissoes.emendasListar))) {
      return const SemPermissao(titulo: 'Emenda');
    }
    final detalhe = ref.watch(emendaDetalheProvider(id));
    return Scaffold(
      appBar: AppBar(title: const Text('Emenda')),
      body: detalhe.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EstadoErroEmenda(
          mensagem: e is ErroApi
              ? (e.status == 404 ? 'Emenda não encontrada.' : e.mensagem)
              : mensagemAmigavel(e),
          aoTentar: () => ref.invalidate(emendaDetalheProvider(id)),
        ),
        data: (e) => RefreshIndicator(
          onRefresh: () async {
            _recarregar(ref);
            await ref.read(emendaDetalheProvider(id).future);
          },
          child: _Conteudo(
            e: e,
            aoAlterar: () => _recarregar(ref),
            aoExcluir: () => _excluir(context, ref, e),
          ),
        ),
      ),
    );
  }
}

class _Conteudo extends ConsumerWidget {
  const _Conteudo({
    required this.e,
    required this.aoAlterar,
    required this.aoExcluir,
  });

  final EmendaDetalhe e;
  final VoidCallback aoAlterar;
  final VoidCallback aoExcluir;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final podeEditar = ref.watch(
      temPermissaoProvider(Permissoes.emendasEditar),
    );
    final podeCriar = ref.watch(temPermissaoProvider(Permissoes.emendasCriar));
    final podeExcluir = ref.watch(
      temPermissaoProvider(Permissoes.emendasExcluir),
    );
    const gap = SizedBox(height: 12);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        EmendaCabecalho(e: e.base),
        gap,
        EmendaDestinacoesCard(
          emendaId: e.id,
          destinacoes: e.destinacoes,
          podeCriar: podeCriar,
        ),
        gap,
        EmendaDadosCard(
          e: e,
          aoEditar: !podeEditar
              ? null
              : () async {
                  final salva = await mostrarSheetEmenda(context, emenda: e);
                  if (salva != null) {
                    aoAlterar();
                    if (context.mounted) avisar(context, 'Emenda atualizada');
                  }
                },
        ),
        gap,
        DetalhePrazos(
          emendaId: e.id,
          prazos: e.prazos,
          podeEditar: podeEditar,
          aoAlterar: aoAlterar,
        ),
        gap,
        // A API não tem comentário no envelope (a web também não comenta aqui).
        DetalheTimeline(
          titulo: 'Linha do tempo do envelope',
          eventos: e.eventos,
          podeComentar: false,
          aoComentar: (_, __) async => false,
        ),
        if (podeExcluir) ...[
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: aoExcluir,
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Excluir emenda'),
          ),
        ],
      ],
    );
  }
}
