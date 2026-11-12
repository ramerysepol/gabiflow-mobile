import 'package:flutter/material.dart';

import '../../data/models/dados_pessoais_model.dart';
import '../../domain/texto_formatacao.dart';

/// Card "Dados pessoais" da ficha do candidato. Oculta campos nulos.
class DadosPessoaisCard extends StatelessWidget {
  const DadosPessoaisCard({super.key, required this.dados});

  final DadosPessoaisModel dados;

  List<(String, String)> get _linhas {
    final nasc = formatarNascimento(dados.nascimento);
    final itens = <(String, String?)>[
      ('Idade', dados.idade != null ? '${dados.idade} anos' : null),
      ('Gênero', capitalizarFrase(dados.genero)),
      ('Instrução', capitalizarFrase(dados.instrucao)),
      ('Estado civil', capitalizarFrase(dados.estadoCivil)),
      ('Raça/cor', capitalizarFrase(dados.racaCor)),
      ('Nascimento', nasc),
      ('Ocupação', capitalizarFrase(dados.ocupacao)),
    ];
    return [
      for (final i in itens)
        if (i.$2 != null && i.$2!.isNotEmpty) (i.$1, i.$2!),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final linhas = _linhas;
    if (linhas.isEmpty) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Card(
      elevation: 0,
      color: cs.surfaceContainerHighest.withValues(alpha: 0.4),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.badge_outlined, size: 18, color: cs.primary),
                const SizedBox(width: 8),
                Text(
                  'Dados pessoais',
                  style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (final l in linhas)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 104,
                      child: Text(
                        l.$1,
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        l.$2,
                        style: tt.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
