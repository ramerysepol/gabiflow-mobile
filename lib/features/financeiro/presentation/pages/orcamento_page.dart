import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/formatacao/moeda.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/datasources/erro_financeiro.dart';
import '../../data/models/orcamento_models.dart';
import '../../domain/orcamento_logica.dart';
import '../providers/financeiro_gestao_providers.dart';
import '../widgets/fin_chip.dart';
import '../widgets/fin_cores.dart';
import '../widgets/fin_estados.dart';
import '../widgets/orcamento_linha.dart';

/// Orcamento anual: rubrica x planejado x realizado x %, com edicao e salvar.
class OrcamentoPage extends ConsumerStatefulWidget {
  const OrcamentoPage({super.key});

  @override
  ConsumerState<OrcamentoPage> createState() => _OrcamentoPageState();
}

class _OrcamentoPageState extends ConsumerState<OrcamentoPage> {
  int _ano = DateTime.now().year;
  Map<int, double> _edicao = {};
  int _geracao = 0; // muda ao descartar/salvar para recriar os campos
  bool _salvando = false;

  void _trocarAno(int ano) => setState(() {
    _ano = ano;
    _edicao = {};
    _geracao++;
  });

  Future<void> _salvar(Orcamento o) async {
    setState(() => _salvando = true);
    try {
      await ref
          .read(orcamentoDataSourceProvider)
          .salvar(_ano, payloadOrcamento(o.linhas, _edicao));
      ref.invalidate(orcamentoProvider(_ano));
      if (!mounted) return;
      setState(() {
        _edicao = {};
        _geracao++;
      });
      avisar(context, 'Orçamento salvo.');
    } catch (e) {
      if (mounted) avisar(context, mensagemErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(Permissoes.financasVer))) {
      return const SemPermissao(titulo: 'Orçamento');
    }
    final editar = ref.watch(temPermissaoProvider(Permissoes.financasEditar));
    final orc = ref.watch(orcamentoProvider(_ano));
    final linhas = orc.valueOrNull?.linhas ?? const <LinhaOrcamento>[];
    final mudou = edicoesReais(linhas, _edicao).isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text('Orçamento anual')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: DropdownButtonFormField<int>(
              key: ValueKey('ano-$_ano'),
              initialValue: _ano,
              decoration: const InputDecoration(labelText: 'Ano'),
              items: [
                for (final a in anosOrcamento(DateTime.now().year))
                  DropdownMenuItem(value: a, child: Text('$a')),
              ],
              onChanged: _salvando ? null : (v) => _trocarAno(v ?? _ano),
            ),
          ),
          Expanded(
            child: orc.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: FinCarregando(),
              ),
              error: (e, _) => FinErro(
                erro: e,
                onTentar: () => ref.invalidate(orcamentoProvider(_ano)),
              ),
              data: (o) => o.linhas.isEmpty
                  ? const FinVazio(
                      titulo: 'Nenhuma rubrica ativa',
                      descricao:
                          'Cadastre verbas e rubricas nas configurações para planejar o ano.',
                      icone: Icons.table_chart_outlined,
                    )
                  : _Corpo(
                      orcamento: o,
                      edicao: _edicao,
                      geracao: _geracao,
                      editavel: editar && !_salvando,
                      onMudou: (id, v) =>
                          setState(() => _edicao = {..._edicao, id: v}),
                    ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: editar && linhas.isNotEmpty
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        mudou ? 'Há alterações não salvas.' : 'Tudo salvo.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    TextButton(
                      onPressed: mudou && !_salvando
                          ? () => setState(() {
                              _edicao = {};
                              _geracao++;
                            })
                          : null,
                      child: const Text('Descartar'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: mudou && !_salvando
                          ? () => _salvar(orc.requireValue)
                          : null,
                      icon: _salvando
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_outlined),
                      label: const Text('Salvar'),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}

class _Corpo extends StatelessWidget {
  const _Corpo({
    required this.orcamento,
    required this.edicao,
    required this.geracao,
    required this.editavel,
    required this.onMudou,
  });

  final Orcamento orcamento;
  final Map<int, double> edicao;
  final int geracao;
  final bool editavel;
  final void Function(int rubricaId, double valor) onMudou;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final grupos = agruparPorVerba(orcamento.linhas);
    final t = totaisOrcamento(orcamento.linhas, edicao);
    final pct = percentualOrcamento(t.realizado, t.planejado);
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.xl,
      ),
      children: [
        for (final e in grupos.entries) ...[
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 2),
            child: Text(e.key.toUpperCase(), style: tt.labelMedium),
          ),
          for (final l in e.value)
            OrcamentoLinha(
              key: ValueKey('${l.rubricaId}-$geracao-${l.planejado}'),
              linha: l,
              planejado: edicao[l.rubricaId] ?? l.planejado,
              editavel: editavel,
              onMudou: (v) => onMudou(l.rubricaId, v),
            ),
        ],
        FinCartao(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total do ano', style: tt.titleSmall),
                    Text(
                      'Planejado ${formatarMoeda(t.planejado)}',
                      style: tt.bodySmall,
                    ),
                    Text(
                      'Realizado ${formatarMoeda(t.realizado)}',
                      style: tt.bodySmall,
                    ),
                  ],
                ),
              ),
              if (t.planejado > 0)
                FinChip(
                  '${pct.round()}%',
                  corAlerta(nivelOrcamento(pct)),
                  ponto: true,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
