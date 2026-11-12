import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/formatacao/moeda.dart';
import '../../data/datasources/erro_financeiro.dart';
import '../../data/models/cadastro_models.dart';
import '../../data/models/config_models.dart';
import '../../domain/config_logica.dart';
import '../../domain/vocabulario.dart';
import '../providers/financeiro_gestao_providers.dart';
import '../providers/financeiro_providers.dart';
import 'fin_chip.dart';
import 'fin_cores.dart';
import 'fin_estados.dart';
import 'sheet_rubrica.dart';
import 'sheet_verba.dart';

/// Secao "Verbas e rubricas" das configuracoes (CRUD imediato).
class ConfigVerbas extends ConsumerWidget {
  const ConfigVerbas({super.key, required this.config});
  final FinanceiroConfig? config;

  void _mudou(WidgetRef ref) {
    ref.invalidate(verbasConfigProvider);
    ref.invalidate(verbasProvider);
    financeiroAtualizado(ref);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tt = Theme.of(context).textTheme;
    final verbas = ref.watch(verbasConfigProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('Verbas e rubricas', style: tt.titleMedium)),
            TextButton.icon(
              onPressed: () async {
                if (await abrirFormVerba(context) == true) _mudou(ref);
              },
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nova verba'),
            ),
          ],
        ),
        Text(
          'A verba é o envelope (valor mensal); as rubricas têm teto em R\$ ou % da verba '
          '(vale o menor) e regras de comprovante e fornecedor. As alterações são salvas na hora.',
          style: tt.bodySmall,
        ),
        const SizedBox(height: 8),
        verbas.when(
          loading: () => const FinCarregando(blocos: 2, altura: 90),
          error: (e, _) => FinErro(
            erro: e,
            onTentar: () => ref.invalidate(verbasConfigProvider),
          ),
          data: (lista) => lista.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Nenhuma verba cadastrada ainda.'),
                )
              : Column(
                  children: [
                    for (final v in lista)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _CardVerba(
                          verba: v,
                          config: config,
                          onMudou: () => _mudou(ref),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _CardVerba extends ConsumerStatefulWidget {
  const _CardVerba({
    required this.verba,
    required this.config,
    required this.onMudou,
  });
  final VerbaCadastro verba;
  final FinanceiroConfig? config;
  final VoidCallback onMudou;

  @override
  ConsumerState<_CardVerba> createState() => _CardVerbaState();
}

class _CardVerbaState extends ConsumerState<_CardVerba> {
  bool _aberto = false;

  Future<bool> _confirmar(String titulo, String texto, String acao) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(titulo),
          content: Text(texto),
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
              child: Text(acao),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _excluirVerba() async {
    final v = widget.verba;
    if (!await _confirmar(
      'Excluir verba?',
      'Excluir a verba “${v.nome}”? Se houver lançamentos ela será apenas desativada.',
      'Excluir',
    )) {
      return;
    }
    try {
      final desativada = await ref
          .read(cadastrosDataSourceProvider)
          .excluirVerba(v.id);
      if (!mounted) return;
      widget.onMudou();
      avisar(
        context,
        desativada
            ? 'Verba com lançamentos: foi desativada.'
            : 'Verba removida.',
      );
    } catch (e) {
      if (mounted) avisar(context, mensagemErro(e), erro: true);
    }
  }

  Future<void> _excluirRubrica(RubricaCadastro r) async {
    if (!await _confirmar(
      'Excluir rubrica?',
      'Excluir a rubrica “${r.nome}”?',
      'Excluir',
    )) {
      return;
    }
    try {
      await ref
          .read(cadastrosDataSourceProvider)
          .excluirRubrica(widget.verba.id, r.id);
      if (!mounted) return;
      widget.onMudou();
      avisar(context, 'Rubrica removida.');
    } catch (e) {
      if (mounted) avisar(context, mensagemErro(e), erro: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final v = widget.verba;
    final rubricas = rubricasOrdenadas(v);
    return Opacity(
      opacity: v.ativo ? 1 : 0.65,
      child: FinCartao(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        v.nome,
                        style: tt.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${labelTipoVerba[v.tipo] ?? v.tipo} · '
                        '${verbaSemValor(v) ? 'sem valor' : '${formatarMoeda(v.valor)} ${v.periodicidade == 'anual' ? 'por ano' : 'por mês'}'}',
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!v.ativo) const FinChip('Inativa', corNeutra),
                IconButton(
                  tooltip: 'Editar verba',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () async {
                    if (await abrirFormVerba(context, verba: v) == true)
                      widget.onMudou();
                  },
                ),
                IconButton(
                  tooltip: 'Excluir verba',
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: _excluirVerba,
                ),
              ],
            ),
            if (v.periodicidade == 'anual')
              Text(
                'Equivale a ${formatarMoeda(v.valorMensal)} por mês para os tetos.',
                style: tt.bodySmall,
              ),
            if (verbaSemValor(v))
              const Text(
                'Sem valor informado: o painel não calcula o saldo nem os tetos percentuais.',
                style: TextStyle(color: Color(0xFFB45309), fontSize: 12),
              ),
            TextButton.icon(
              onPressed: () => setState(() => _aberto = !_aberto),
              icon: Icon(
                _aberto ? Icons.expand_less_rounded : Icons.expand_more_rounded,
              ),
              label: Text('Rubricas (${v.rubricas.length})'),
            ),
            if (_aberto) ...[
              for (final r in rubricas)
                _LinhaRubrica(
                  rubrica: r,
                  onEditar: () async {
                    if (await abrirFormRubrica(
                          context,
                          verba: v,
                          rubrica: r,
                          config: widget.config,
                        ) ==
                        true) {
                      widget.onMudou();
                    }
                  },
                  onExcluir: () => _excluirRubrica(r),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    if (await abrirFormRubrica(
                          context,
                          verba: v,
                          config: widget.config,
                        ) ==
                        true) {
                      widget.onMudou();
                    }
                  },
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Nova rubrica'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LinhaRubrica extends StatelessWidget {
  const _LinhaRubrica({
    required this.rubrica,
    required this.onEditar,
    required this.onExcluir,
  });
  final RubricaCadastro rubrica;
  final VoidCallback onEditar;
  final VoidCallback onExcluir;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final r = rubrica;
    final teto = resumoTeto(r, formatarMoeda);
    final regras = [
      if (r.exigeComprovante) 'comprovante',
      if (r.exigeFornecedor) 'fornecedor',
    ];
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      onTap: onEditar,
      title: Text(
        r.nome,
        style: TextStyle(color: r.ativo ? null : cs.onSurfaceVariant),
      ),
      subtitle: Text(
        [
          tiposRubrica[r.tipo] ?? r.tipo,
          teto != null ? 'teto $teto' : 'sem teto',
          if (regras.isNotEmpty) 'exige ${regras.join(' e ')}',
          if (!r.ativo) 'inativa',
        ].join(' · '),
      ),
      trailing: IconButton(
        tooltip: 'Excluir rubrica',
        icon: const Icon(Icons.delete_outline_rounded, size: 20),
        onPressed: onExcluir,
      ),
    );
  }
}
