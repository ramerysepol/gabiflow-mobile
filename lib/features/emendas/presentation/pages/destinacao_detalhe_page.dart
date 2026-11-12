import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/network/friendly_error.dart';
import '../../../demands/data/datasources/erro_api.dart';
import '../../data/models/destinacao_detalhe_modelos.dart';
import '../../domain/operacao_longa.dart';
import '../providers/destinacao_detalhe_provider.dart';
import '../providers/emendas_atualizado.dart';
import '../providers/emendas_providers.dart';
import '../widgets/detalhe_acoes.dart';
import '../widgets/detalhe_cabecalho.dart';
import '../widgets/detalhe_dados_fonte.dart';
import '../widgets/detalhe_documentos.dart';
import '../widgets/detalhe_lancamentos.dart';
import '../widgets/detalhe_publicar.dart';
import '../widgets/detalhe_prazos.dart';
import '../widgets/detalhe_solicitantes.dart';
import '../widgets/detalhe_timeline.dart';
import '../widgets/emendas_comuns.dart';
import '../widgets/sheet_editar_destinacao.dart';
import '../widgets/sheet_mudar_status.dart';
import '../widgets/sheet_oficio_indicacao.dart';

/// Detalhe da destinação: cabeçalho, ações, linha do tempo, documentos,
/// solicitantes, prazos, dados da fonte e lançamentos financeiros.
class DestinacaoDetalhePage extends ConsumerWidget {
  const DestinacaoDetalhePage({super.key, required this.id});

  final int id;

  void _recarregar(WidgetRef ref) =>
      ref.invalidate(destinacaoDetalheProvider(id));

  /// Depois de gravar: Mesa, KPIs, envelopes e demanda também mudam.
  void _aposEscrita(WidgetRef ref) => emendasAtualizado(ref);

  Future<bool> _tentar(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() acao,
    String ok,
  ) async {
    try {
      await acao();
      _aposEscrita(ref);
      if (context.mounted) avisar(context, ok);
      return true;
    } catch (e) {
      if (context.mounted) {
        avisar(context, mensagemErroEmenda(e));
      }
      return false;
    }
  }

  Future<void> _excluir(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Excluir destinação?'),
        content: const Text(
          'Ela sai do Kanban e dos totais (exclusão lógica).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await ref.read(emendasDataSourceProvider).excluir(id);
      _aposEscrita(ref);
      if (!context.mounted) return;
      avisar(context, 'Destinação excluída');
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/home/emendas/destinacoes');
      }
    } catch (e) {
      if (context.mounted) {
        avisar(context, mensagemErroEmenda(e));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(temPermissaoProvider(Permissoes.emendasListar))) {
      return const SemPermissao(titulo: 'Destinação');
    }
    final detalhe = ref.watch(destinacaoDetalheProvider(id));
    return Scaffold(
      appBar: AppBar(title: const Text('Destinação')),
      body: detalhe.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EstadoErroEmenda(
          mensagem: e is ErroApi
              ? (e.status == 404 ? 'Destinação não encontrada.' : e.mensagem)
              : mensagemAmigavel(e),
          aoTentar: () => _recarregar(ref),
        ),
        data: (d) => RefreshIndicator(
          onRefresh: () async {
            _recarregar(ref);
            await ref.read(destinacaoDetalheProvider(id).future);
          },
          child: _Conteudo(
            d: d,
            aoAlterar: () => _aposEscrita(ref),
            aoExcluir: () => _excluir(context, ref),
            tentar: (acao, ok) => _tentar(context, ref, acao, ok),
          ),
        ),
      ),
    );
  }
}

class _Conteudo extends ConsumerWidget {
  const _Conteudo({
    required this.d,
    required this.aoAlterar,
    required this.aoExcluir,
    required this.tentar,
  });

  final DestinacaoDetalhe d;
  final VoidCallback aoAlterar;
  final VoidCallback aoExcluir;
  final Future<bool> Function(Future<void> Function() acao, String ok) tentar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final podeEditar = ref.watch(
      temPermissaoProvider(Permissoes.emendasEditar),
    );
    final podeLancar = ref.watch(
      temPermissaoProvider(Permissoes.financasCriar),
    );
    final ds = ref.read(emendasDataSourceProvider);
    final responsaveis =
        ref.watch(opcoesEmendasProvider).valueOrNull?.responsaveis ?? const [];
    const gap = SizedBox(height: 12);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        DetalheCabecalho(d: d.base),
        gap,
        DetalheAcoes(
          d: d.base,
          responsaveis: responsaveis,
          aoResponsavel: (uid) => tentar(
            () => ds.atualizar(d.id, {'responsavelUserId': uid}),
            uid == null ? 'Responsável removido' : 'Responsável atribuído',
          ),
          aoMudarStatus: () async {
            final r = await mostrarSheetMudarStatus(
              context,
              destinacao: d.base,
            );
            if (r != null) {
              aoAlterar();
              if (context.mounted) {
                avisar(context, r.aviso ?? 'Status atualizado');
              }
            }
          },
          aoEditar: () async {
            final salvou = await mostrarSheetEditarDestinacao(
              context,
              destinacao: d,
            );
            if (salvou) {
              aoAlterar();
              if (context.mounted) avisar(context, 'Destinação atualizada');
            }
          },
          aoExcluir: aoExcluir,
          aoGerarOficio: () async {
            final gerou = await mostrarSheetOficio(context, destinacaoId: d.id);
            if (gerou) aoAlterar();
          },
        ),
        gap,
        DetalheTimeline(
          eventos: d.eventos,
          podeComentar: podeEditar,
          aoComentar: (texto, publico) => tentar(
            () => ds.comentar(d.id, texto, visivelPublico: publico),
            'Comentário registrado',
          ),
        ),
        gap,
        DetalheDocumentos(
          destinacaoId: d.id,
          documentos: d.documentos,
          podeEditar: podeEditar,
          aoAlterar: aoAlterar,
        ),
        gap,
        DetalhePublicar(d: d, podeEditar: podeEditar, aoAlterar: aoAlterar),
        gap,
        DetalheSolicitantes(d: d.base),
        gap,
        DetalhePrazos(
          emendaId: d.base.emendaId,
          destinacaoId: d.id,
          prazos: d.prazos,
          podeEditar: podeEditar,
          aoAlterar: aoAlterar,
        ),
        gap,
        DetalheLancamentos(
          destinacaoId: d.id,
          lancamentos: d.lancamentos,
          podeLancar: podeLancar,
        ),
        gap,
        DetalheDadosFonte(d: d),
      ],
    );
  }
}
