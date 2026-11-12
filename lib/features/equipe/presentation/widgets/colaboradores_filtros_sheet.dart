import 'package:flutter/material.dart';

import '../../domain/colaborador_filtros.dart';
import '../../domain/colaborador_modelo.dart';
import 'equipe_comuns.dart';

/// Folha de filtros. Devolve os filtros novos ao aplicar (ou limpar).
Future<FiltrosColaborador?> abrirFiltrosColaboradores(
  BuildContext context,
  FiltrosColaborador atual,
  OpcoesColaboradores opcoes,
) {
  return showModalBottomSheet<FiltrosColaborador>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _Filtros(atual: atual, opcoes: opcoes),
  );
}

class _Filtros extends StatefulWidget {
  const _Filtros({required this.atual, required this.opcoes});
  final FiltrosColaborador atual;
  final OpcoesColaboradores opcoes;

  @override
  State<_Filtros> createState() => _State();
}

class _State extends State<_Filtros> {
  late FiltrosColaborador _f = widget.atual;

  Widget _combo(
    String rotulo,
    String valor,
    Map<String, String> itens,
    void Function(String) aoMudar,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: DropdownButtonFormField<String>(
      initialValue: itens.containsKey(valor) ? valor : itens.keys.first,
      isExpanded: true,
      decoration: decoracao(rotulo),
      items: [
        for (final e in itens.entries)
          DropdownMenuItem(value: e.key, child: Text(e.value)),
      ],
      onChanged: (v) {
        if (v != null) setState(() => aoMudar(v));
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final o = widget.opcoes;
    final funcoes = <String>{
      ...funcoesPadrao,
      for (final r in o.funcoes) r.nome,
    };
    final bairros = [
      for (final b in o.bairros)
        if (_f.cidade.isEmpty ||
            (b.cidade ?? '').toLowerCase() == _f.cidade.toLowerCase())
          b.nome,
    ];
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Filtros', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 14),
          _combo('Função', _f.funcao, {
            'all': 'Todas as funções',
            for (final r in funcoes) r: r,
          }, (v) => _f = _f.copyWith(funcao: v)),
          _combo(
            'Tipo',
            _f.tipo,
            tiposColaborador,
            (v) => _f = _f.copyWith(tipo: v),
          ),
          _combo(
            'Situação',
            _f.status,
            statusColaborador,
            (v) => _f = _f.copyWith(status: v),
          ),
          _combo('Cidade', _f.cidade.isEmpty ? '' : _f.cidade, {
            '': 'Todas as cidades',
            for (final c in o.cidades) c.nome: c.nome,
          }, (v) => _f = _f.copyWith(cidade: v)),
          _combo('Bairro', _f.bairro, {
            '': 'Todos os bairros',
            for (final b in bairros.toSet()) b: b,
          }, (v) => _f = _f.copyWith(bairro: v)),
          _combo(
            'Aniversariantes',
            _f.aniversario,
            aniversarioOpcoes,
            (v) => _f = _f.copyWith(aniversario: v),
          ),
          _combo(
            'Ordenar por',
            _f.ordem,
            ordenacaoColaborador,
            (v) => _f = _f.copyWith(ordem: v),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(
                    context,
                    FiltrosColaborador(busca: widget.atual.busca),
                  ),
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
    );
  }
}
