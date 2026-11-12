import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../domain/categoria_especialidade.dart';

/// Uma especialidade editavel no formulario do evento.
class LinhaVaga {
  const LinhaVaga({
    required this.slug,
    required this.nome,
    required this.categoria,
    this.utilizadas = 0,
  });
  final String slug;
  final String nome;
  final String categoria;
  final int utilizadas;
}

/// Lista de especialidades com campo numerico de vagas (SpecialtyConfig do
/// painel). 0 = especialidade fora do evento.
class VagasEditor extends StatelessWidget {
  const VagasEditor({
    super.key,
    required this.linhas,
    required this.controllers,
  });

  final List<LinhaVaga> linhas;
  final Map<String, TextEditingController> controllers;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    if (linhas.isEmpty) {
      return Text(
        'Nenhuma especialidade ativa no catálogo.',
        style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
      );
    }
    return Column(
      children: [
        for (final l in linhas)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.nome, style: tt.bodyMedium),
                      Text(
                        [
                          rotuloCategoria(l.categoria),
                          if (l.utilizadas > 0) '${l.utilizadas} usadas',
                        ].join(' · '),
                        style: tt.labelSmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 80,
                  child: TextField(
                    controller: controllers[l.slug],
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(4),
                    ],
                    decoration: const InputDecoration(
                      isDense: true,
                      hintText: '0',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
