import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/formatacao/competencia.dart';
import '../../data/models/cadastro_models.dart';
import '../../domain/filtros_lancamentos.dart';
import '../../domain/vocabulario.dart';
import '../providers/financeiro_providers.dart';
import 'escolher_mes.dart';
import 'escolher_opcao.dart';
import 'seletor_fornecedor.dart';

/// Abre o painel de filtros; devolve os filtros novos ou null se fechou.
Future<FiltrosLancamentos?> abrirFiltrosLancamentos(
  BuildContext context,
  FiltrosLancamentos atuais,
) => showModalBottomSheet<FiltrosLancamentos>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => _FiltrosSheet(atuais: atuais),
);

class _FiltrosSheet extends ConsumerStatefulWidget {
  const _FiltrosSheet({required this.atuais});
  final FiltrosLancamentos atuais;
  @override
  ConsumerState<_FiltrosSheet> createState() => _FiltrosSheetState();
}

class _FiltrosSheetState extends ConsumerState<_FiltrosSheet> {
  late FiltrosLancamentos _f = widget.atuais;
  String? _nomeFornecedor;

  void _set(FiltrosLancamentos f) => setState(() => _f = f);

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final verbas =
        ref.watch(verbasProvider).valueOrNull ?? const <VerbaCadastro>[];
    final contas =
        ref.watch(contasProvider).valueOrNull ?? const <ContaFinanceira>[];
    final rubricas = [
      for (final v in verbas)
        if (_f.verba == null || _f.verba == v.id)
          for (final r in v.rubricas) (r, v.nome),
    ];
    String? nomeVerba() {
      for (final v in verbas) {
        if (v.id == _f.verba) return v.nome;
      }
      return null;
    }

    String? nomeRubrica() {
      for (final (r, _) in rubricas) {
        if (r.id == _f.rubrica) return r.nome;
      }
      return null;
    }

    String? nomeConta() {
      for (final c in contas) {
        if (c.id == _f.conta) return c.nome;
      }
      return null;
    }

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Filtros', style: tt.titleMedium),
            const SizedBox(height: 12),
            Text('Status', style: tt.labelLarge),
            Wrap(
              spacing: 8,
              children: [
                for (final s in statusLancamento)
                  FilterChip(
                    label: Text(labelStatus[s]!),
                    selected: _f.status.contains(s),
                    onSelected: (v) {
                      final n = {..._f.status};
                      v ? n.add(s) : n.remove(s);
                      _set(_f.copiar(status: n));
                    },
                  ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Sem comprovante'),
              value: _f.semComprovante,
              onChanged: (v) => _set(_f.copiar(semComprovante: v)),
            ),
            _Campo(
              rotulo: _f.porPeriodo ? 'Período' : 'Competência',
              valor: _f.porPeriodo
                  ? '${_f.de != null ? rotuloCompetencia(_f.de!) : 'início'} a ${_f.ate != null ? rotuloCompetencia(_f.ate!) : 'hoje'}'
                  : (_f.competencia != null
                        ? rotuloCompetencia(_f.competencia!)
                        : 'Todas'),
              onTap: () async {
                final m = await escolherMes(context, _f.competencia ?? _f.de);
                if (m != null) _set(_f.comCompetencia(m));
              },
              acao: _f.porPeriodo
                  ? TextButton(
                      onPressed: () =>
                          _set(_f.comCompetencia(_f.de ?? competenciaDe())),
                      child: const Text('mês único'),
                    )
                  : TextButton(
                      onPressed: () => _set(
                        _f.comPeriodo(
                          _f.competencia ?? competenciaDe(),
                          _f.competencia ?? competenciaDe(),
                        ),
                      ),
                      child: const Text('por período'),
                    ),
            ),
            if (_f.porPeriodo)
              Row(
                children: [
                  Expanded(
                    child: _Campo(
                      rotulo: 'De',
                      valor: _f.de != null ? rotuloCompetencia(_f.de!) : '—',
                      onTap: () async {
                        final m = await escolherMes(context, _f.de);
                        if (m != null) _set(_f.comPeriodo(m, _f.ate));
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _Campo(
                      rotulo: 'Até',
                      valor: _f.ate != null ? rotuloCompetencia(_f.ate!) : '—',
                      onTap: () async {
                        final m = await escolherMes(context, _f.ate);
                        if (m != null) _set(_f.comPeriodo(_f.de, m));
                      },
                    ),
                  ),
                ],
              ),
            _Campo(
              rotulo: 'Verba',
              valor: nomeVerba() ?? 'Todas',
              onTap: () async {
                final r = await escolherOpcao<int>(
                  context,
                  titulo: 'Verba',
                  rotuloNenhum: 'Todas',
                  selecionado: _f.verba,
                  opcoes: [for (final v in verbas) OpcaoFin(v.id, v.nome)],
                );
                if (r != null) _set(_f.copiar(verba: r.valor, rubrica: null));
              },
            ),
            _Campo(
              rotulo: 'Rubrica',
              valor: nomeRubrica() ?? 'Todas',
              onTap: () async {
                final r = await escolherOpcao<int>(
                  context,
                  titulo: 'Rubrica',
                  rotuloNenhum: 'Todas',
                  selecionado: _f.rubrica,
                  comBusca: true,
                  opcoes: [
                    for (final (rb, vn) in rubricas)
                      OpcaoFin(rb.id, rb.nome, grupo: vn),
                  ],
                );
                if (r != null) _set(_f.copiar(rubrica: r.valor));
              },
            ),
            _Campo(
              rotulo: 'Tipo',
              valor: _f.tipo != null
                  ? labelTipoLancamento[_f.tipo] ?? _f.tipo!
                  : 'Todos',
              onTap: () async {
                final r = await escolherOpcao<String>(
                  context,
                  titulo: 'Tipo',
                  rotuloNenhum: 'Todos',
                  selecionado: _f.tipo,
                  opcoes: [
                    for (final e in labelTipoLancamento.entries)
                      OpcaoFin(e.key, e.value),
                  ],
                );
                if (r != null) _set(_f.copiar(tipo: r.valor));
              },
            ),
            _Campo(
              rotulo: 'Fornecedor',
              valor: _f.fornecedor == null
                  ? 'Todos'
                  : (_nomeFornecedor ?? '#${_f.fornecedor}'),
              onTap: () async {
                final r = await escolherFornecedor(context);
                if (r == null) return;
                _nomeFornecedor = r.valor?.nome;
                _set(_f.copiar(fornecedor: r.valor?.id));
              },
            ),
            _Campo(
              rotulo: 'Conta',
              valor: nomeConta() ?? 'Todas',
              onTap: () async {
                final r = await escolherOpcao<int>(
                  context,
                  titulo: 'Conta',
                  rotuloNenhum: 'Todas',
                  selecionado: _f.conta,
                  opcoes: [for (final c in contas) OpcaoFin(c.id, c.nome)],
                );
                if (r != null) _set(_f.copiar(conta: r.valor));
              },
            ),
            _Campo(
              rotulo: 'Origem',
              valor: _f.origem != null
                  ? labelOrigem[_f.origem] ?? _f.origem!
                  : 'Todas',
              onTap: () async {
                final r = await escolherOpcao<String>(
                  context,
                  titulo: 'Origem',
                  rotuloNenhum: 'Todas',
                  selecionado: _f.origem,
                  opcoes: [
                    for (final e in labelOrigem.entries)
                      OpcaoFin(e.key, e.value),
                  ],
                );
                if (r != null) _set(_f.copiar(origem: r.valor));
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                TextButton(
                  onPressed: () => _set(_f.limpos()),
                  child: const Text('Limpar'),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () => Navigator.pop(context, _f),
                  child: const Text('Aplicar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Campo extends StatelessWidget {
  const _Campo({
    required this.rotulo,
    required this.valor,
    required this.onTap,
    this.acao,
  });
  final String rotulo;
  final String valor;
  final VoidCallback onTap;
  final Widget? acao;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    dense: true,
    title: Text(rotulo, style: Theme.of(context).textTheme.labelMedium),
    subtitle: Text(valor, style: Theme.of(context).textTheme.bodyLarge),
    trailing: acao ?? const Icon(Icons.chevron_right_rounded),
    onTap: onTap,
  );
}
