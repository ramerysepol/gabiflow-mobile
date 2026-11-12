import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/filtros.dart';
import '../../domain/vocabulario.dart';
import '../providers/legislativo_providers.dart';

/// Folha de filtros da lista (relacao, situacao, ano, tipo, monitorado).
/// Devolve os filtros novos ou nulo se fechada sem aplicar.
Future<ProposicaoFiltros?> abrirFiltrosProposicoes(
  BuildContext context,
  ProposicaoFiltros atuais,
) => showModalBottomSheet<ProposicaoFiltros>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _Folha(atuais: atuais),
);

class _Folha extends ConsumerStatefulWidget {
  const _Folha({required this.atuais});
  final ProposicaoFiltros atuais;

  @override
  ConsumerState<_Folha> createState() => _FolhaState();
}

class _FolhaState extends ConsumerState<_Folha> {
  late ProposicaoFiltros _f = widget.atuais;

  Widget _campo<T>(
    String rotulo,
    T? valor,
    Map<T, String> opcoes,
    void Function(T?) aoMudar, {
    String todos = 'Todos',
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: DropdownButtonFormField<T?>(
      key: ValueKey('$rotulo-$valor'),
      initialValue: opcoes.containsKey(valor) ? valor : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: rotulo),
      items: [
        DropdownMenuItem<T?>(value: null, child: Text(todos)),
        for (final e in opcoes.entries)
          DropdownMenuItem<T?>(value: e.key, child: Text(e.value)),
      ],
      onChanged: (v) => setState(() => aoMudar(v)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final ano = DateTime.now().year;
    final monitorados =
        ref.watch(monitoradosFiltroProvider).valueOrNull ?? const [];
    final tipos = {for (final t in tiposProposicaoSugeridos) t: t};
    final tipoAtual = _f.tipo?.toUpperCase();
    if (tipoAtual != null && !tipos.containsKey(tipoAtual)) {
      tipos[tipoAtual] = tipoAtual;
    }
    final monitoradoOpc = {for (final m in monitorados) m.id: m.nome};
    if (_f.monitoradoId != null &&
        !monitoradoOpc.containsKey(_f.monitoradoId)) {
      monitoradoOpc[_f.monitoradoId!] = 'Monitorado #${_f.monitoradoId}';
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Filtrar proposições',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 14),
            _campo<String>(
              'Relação',
              _f.relacao,
              {for (final r in relacoes) r: rotuloRelacao(r)},
              (v) => _f = _f.copyWith(relacao: () => v),
              todos: 'Todas as relações',
            ),
            _campo<String>(
              'Situação',
              _f.situacaoGrupo,
              {for (final s in situacoesGrupo) s: rotuloSituacaoGrupo(s)},
              (v) => _f = _f.copyWith(situacaoGrupo: () => v),
              todos: 'Todas as situações',
            ),
            _campo<int>(
              'Ano',
              _f.ano,
              {for (var i = 0; i < 9; i++) ano - i: '${ano - i}'},
              (v) => _f = _f.copyWith(ano: () => v),
              todos: 'Todos os anos',
            ),
            _campo<String>(
              'Tipo',
              tipoAtual,
              tipos,
              (v) => _f = _f.copyWith(tipo: () => v),
              todos: 'Todos os tipos',
            ),
            if (monitoradoOpc.isNotEmpty)
              _campo<int>(
                'Monitorado',
                _f.monitoradoId,
                monitoradoOpc,
                (v) => _f = _f.copyWith(
                  monitoradoId: () => v,
                  relacao: v != null ? () => 'monitorada' : null,
                ),
                todos: 'Todos os monitorados',
              ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () =>
                        setState(() => _f = ProposicaoFiltros(q: _f.q)),
                    child: const Text('Limpar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, _f),
                    child: const Text('Aplicar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
