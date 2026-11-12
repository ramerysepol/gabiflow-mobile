import 'package:flutter/material.dart';

import '../../domain/emendas_vocabulario.dart';
import '../../domain/filtros_emenda.dart';
import 'cartao_emenda.dart' show rotuloStatusEmenda;

/// Filtros da lista de emendas: ano, esfera, tipo e status.
class EmendasFiltrosBarra extends StatelessWidget {
  const EmendasFiltrosBarra({
    super.key,
    required this.filtro,
    required this.anos,
    required this.aoAlterar,
  });

  final FiltrosEmenda filtro;
  final List<int> anos;
  final ValueChanged<FiltrosEmenda> aoAlterar;

  @override
  Widget build(BuildContext context) {
    final lista = {...anos, if (filtro.ano != null) filtro.ano!}.toList()
      ..sort((a, b) => b.compareTo(a));
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _Menu<int>(
          rotulo: 'Ano',
          valor: filtro.ano,
          opcoes: {for (final a in lista) a: '$a'},
          aoEscolher: (v) => aoAlterar(filtro.copyWith(ano: v)),
        ),
        _Menu<String>(
          rotulo: 'Esfera',
          valor: filtro.esfera,
          opcoes: rotuloEsfera,
          aoEscolher: (v) => aoAlterar(filtro.copyWith(esfera: v)),
        ),
        _Menu<String>(
          rotulo: 'Tipo',
          valor: filtro.tipo,
          opcoes: rotuloTipoEmenda,
          aoEscolher: (v) => aoAlterar(filtro.copyWith(tipo: v)),
        ),
        _Menu<String>(
          rotulo: 'Status',
          valor: filtro.status,
          opcoes: rotuloStatusEmenda,
          aoEscolher: (v) => aoAlterar(filtro.copyWith(status: v)),
        ),
      ],
    );
  }
}

class _Menu<T> extends StatelessWidget {
  const _Menu({
    required this.rotulo,
    required this.valor,
    required this.opcoes,
    required this.aoEscolher,
  });

  final String rotulo;
  final T? valor;
  final Map<T, String> opcoes;
  final ValueChanged<T?> aoEscolher;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T?>(
      tooltip: rotulo,
      onSelected: aoEscolher,
      itemBuilder: (_) => [
        PopupMenuItem<T?>(value: null, child: Text('Todos ($rotulo)')),
        for (final o in opcoes.entries)
          PopupMenuItem<T?>(value: o.key, child: Text(o.value)),
      ],
      child: Chip(
        avatar: Icon(
          valor == null ? Icons.filter_list : Icons.check_circle,
          size: 16,
        ),
        label: Text(
          valor == null ? rotulo : '$rotulo: ${opcoes[valor] ?? valor}',
        ),
      ),
    );
  }
}
