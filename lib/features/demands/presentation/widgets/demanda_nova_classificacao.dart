import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../data/models/demanda_vocab.dart';
import 'demanda_saude_form.dart';

/// Prioridade (chips) e canal de recebimento da nova demanda.
class DemandaNovaClassificacao extends StatelessWidget {
  const DemandaNovaClassificacao({
    super.key,
    required this.prioridade,
    required this.canal,
    required this.iaCampos,
    required this.aoPrioridade,
    required this.aoCanal,
  });

  final String prioridade;
  final String canal;
  final Set<String> iaCampos;
  final ValueChanged<String> aoPrioridade;
  final ValueChanged<String> aoCanal;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Prioridade', style: tt.labelLarge),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: [
            for (final p in DemandaVocab.prioridadeLista)
              ChoiceChip(
                label: Text(DemandaVocab.prioridade(p)),
                selected: prioridade == p,
                selectedColor: DemandaVocab.corPrioridade(
                  context,
                  p,
                ).withValues(alpha: 0.2),
                onSelected: (_) => aoPrioridade(p),
              ),
            if (iaCampos.contains('prioridade')) const IaBadge(),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        DropdownButtonFormField<String>(
          key: ValueKey(canal),
          initialValue: canal,
          decoration: InputDecoration(
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Canal de recebimento'),
                if (iaCampos.contains('canal')) const IaBadge(),
              ],
            ),
            border: const OutlineInputBorder(),
          ),
          items: [
            for (final c in DemandaVocab.canalLista)
              DropdownMenuItem(value: c, child: Text(DemandaVocab.canal(c))),
          ],
          onChanged: (v) => aoCanal(v ?? canal),
        ),
      ],
    );
  }
}
