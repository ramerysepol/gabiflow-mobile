import 'package:flutter/material.dart';

import '../../domain/emendas_vocabulario.dart';
import '../providers/emendas_providers.dart';

/// Ano + esfera do Painel.
class PainelFiltrosBarra extends StatelessWidget {
  const PainelFiltrosBarra({
    super.key,
    required this.filtro,
    required this.anos,
    required this.aoAlterar,
  });

  final PainelFiltro filtro;
  final List<int> anos;
  final ValueChanged<PainelFiltro> aoAlterar;

  @override
  Widget build(BuildContext context) {
    final lista = {...anos, if (filtro.ano != null) filtro.ano!}.toList()
      ..sort((a, b) => b.compareTo(a));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('Ano'),
            const SizedBox(width: 12),
            DropdownButton<int?>(
              value: filtro.ano,
              underline: const SizedBox.shrink(),
              items: [
                const DropdownMenuItem(
                  value: null,
                  child: Text('Todos os anos'),
                ),
                for (final a in lista)
                  DropdownMenuItem(value: a, child: Text('$a')),
              ],
              onChanged: (v) => aoAlterar(filtro.copyWith(ano: v)),
            ),
          ],
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: const Text('Todas'),
                  selected: filtro.esfera == null,
                  onSelected: (_) => aoAlterar(filtro.copyWith(esfera: null)),
                ),
              ),
              for (final e in esferas)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(rotuloEsfera[e]!),
                    selected: filtro.esfera == e,
                    onSelected: (_) => aoAlterar(filtro.copyWith(esfera: e)),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
