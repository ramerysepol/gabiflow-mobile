import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/datasources/erro_financeiro.dart';
import '../../data/models/lancamento_models.dart';
import '../../domain/acoes_lancamento.dart';
import '../providers/financeiro_providers.dart';
import '../widgets/detalhe_dados.dart';
import '../widgets/detalhe_documentos.dart';
import '../widgets/detalhe_timeline.dart';
import '../widgets/fin_estados.dart';
import '../widgets/sheet_estorno.dart';
import '../widgets/sheet_status.dart';

/// Detalhe do lancamento: dados, acoes, documentos e linha do tempo.
class LancamentoDetalhePage extends ConsumerWidget {
  const LancamentoDetalhePage({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(temPermissaoProvider(Permissoes.financasVer))) {
      return const SemPermissao(titulo: 'Lançamento');
    }
    final async = ref.watch(lancamentoProvider(id));
    return Scaffold(
      appBar: AppBar(title: Text('Lançamento #$id')),
      body: async.when(
        loading: () =>
            const Padding(padding: EdgeInsets.all(16), child: FinCarregando()),
        error: (e, _) => FinErro(
          erro: e,
          onTentar: () => ref.invalidate(lancamentoProvider(id)),
        ),
        data: (d) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(lancamentoProvider(id));
            try {
              await ref.read(lancamentoProvider(id).future);
            } catch (_) {}
          },
          child: _Corpo(d: d),
        ),
      ),
    );
  }
}

class _Corpo extends ConsumerStatefulWidget {
  const _Corpo({required this.d});
  final LancamentoDetalhe d;
  @override
  ConsumerState<_Corpo> createState() => _CorpoState();
}

class _CorpoState extends ConsumerState<_Corpo> {
  bool _excluindo = false;

  Future<void> _editar() async {
    await context.push<bool>(
      '/home/financeiro/lancamentos/${widget.d.id}/editar',
    );
  }

  Future<void> _status() async {
    final ok = await abrirSheetStatus(context, widget.d);
    if (ok == true && mounted) avisar(context, 'Status atualizado');
  }

  Future<void> _estornar() async {
    final novo = await abrirSheetEstorno(context, widget.d);
    if (novo == null || !mounted) return;
    avisar(context, 'Estorno registrado');
    if (novo.id != widget.d.id)
      context.push('/home/financeiro/lancamentos/${novo.id}');
  }

  Future<void> _excluir() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Excluir lançamento'),
        content: const Text(
          'Excluir este lançamento? Ele sai das listas e do saldo (exclusão lógica).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(c).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _excluindo = true);
    try {
      await ref.read(lancamentosDataSourceProvider).excluir(widget.d.id);
      if (!mounted) return;
      financeiroAtualizado(ref);
      avisar(context, 'Lançamento excluído');
      context.pop();
    } catch (e) {
      if (mounted) {
        setState(() => _excluindo = false);
        avisar(context, mensagemErro(e), erro: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final r = d.resumo;
    final editar = ref.watch(temPermissaoProvider(Permissoes.financasEditar));
    final excluir = ref.watch(temPermissaoProvider(Permissoes.financasExcluir));
    // A rota de estorno exige finances:create (não edit).
    final criar = ref.watch(temPermissaoProvider(Permissoes.financasCriar));
    final cancelado = r.status == 'cancelado';
    final realizado = r.status == 'pago' || r.status == 'recebido';
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        DetalheDados(d: d),
        if (editar || excluir || criar) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              // O servidor recusa editar um estorno ("Estorno não pode ser editado").
              if (mostrarEditar(temEditar: editar, tipo: r.tipo))
                FilledButton.icon(
                  onPressed: cancelado ? null : _editar,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Editar'),
                ),
              if (editar)
                OutlinedButton.icon(
                  onPressed: _status,
                  icon: const Icon(Icons.swap_horiz_rounded),
                  label: const Text('Mudar status'),
                ),
              if (mostrarEstornar(temCriar: criar, tipo: r.tipo))
                OutlinedButton.icon(
                  onPressed: realizado && (d.valorRestante ?? 1) > 0
                      ? _estornar
                      : null,
                  icon: const Icon(Icons.undo_rounded),
                  label: const Text('Estornar'),
                ),
              if (excluir)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                  onPressed: _excluindo ? null : _excluir,
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Excluir'),
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        DetalheDocumentos(
          d: d,
          podeEditar: editar,
          exigeComprovante: r.tipo == 'despesa' && r.rubricaExigeComprovante,
        ),
        const SizedBox(height: 12),
        DetalheTimeline(eventos: d.eventos),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}
