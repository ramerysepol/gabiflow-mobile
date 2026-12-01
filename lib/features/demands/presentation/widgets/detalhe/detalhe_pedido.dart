import 'package:flutter/material.dart';

import '../../../../../core/theme/design_tokens.dart';
import '../../../data/models/demanda_model.dart';
import '../../../data/models/demanda_vocab.dart';

/// Seção PEDIDO: o texto completo logo abaixo do cabeçalho. O resumo da IA
/// (quando diferente do texto) aparece discreto; observações, canal e tags
/// ficam numa linha secundária.
class DetalhePedido extends StatelessWidget {
  const DetalhePedido({super.key, required this.demanda});
  final DemandaDetalhe demanda;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final d = demanda;
    final texto = d.descricao.trim();
    final resumo = (d.resumoIa ?? '').trim();
    final mostraResumo = resumo.isNotEmpty && resumo != texto;
    final discreto = tt.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('PEDIDO', style: AppTextStyles.eyebrow(context)),
        const SizedBox(height: 6),
        SelectableText(
          texto.isEmpty ? 'Sem descrição.' : texto,
          style: tt.bodyLarge?.copyWith(height: 1.45),
        ),
        if (mostraResumo) ...[
          const SizedBox(height: 8),
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(
                  text: 'Resumo da IA: ',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                TextSpan(text: resumo),
              ],
            ),
            style: discreto,
          ),
        ],
        if ((d.observacoes ?? '').isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('Obs.: ${d.observacoes}', style: discreto),
        ],
        const SizedBox(height: 8),
        Text('Recebida por ${DemandaVocab.canal(d.canal)}', style: discreto),
        if (d.tags.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final t in d.tags)
                Chip(label: Text(t), visualDensity: VisualDensity.compact),
            ],
          ),
        ],
      ],
    );
  }
}
