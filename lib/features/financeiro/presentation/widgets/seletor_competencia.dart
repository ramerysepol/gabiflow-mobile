import 'package:flutter/material.dart';

import '../../../../core/formatacao/competencia.dart';

/// Seletor de mes: seta anterior, rotulo (toque volta ao mes atual) e proximo.
class SeletorCompetencia extends StatelessWidget {
  const SeletorCompetencia({
    super.key,
    required this.competencia,
    required this.onMudou,
  });

  final String competencia;
  final ValueChanged<String> onMudou;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final atual = competenciaDe();
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: 'Mês anterior',
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed: () => onMudou(competenciaAnterior(competencia)),
        ),
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: competencia == atual ? null : () => onMudou(atual),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  rotuloCompetencia(competencia),
                  style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (competencia != atual)
                  Text('Voltar ao mês atual', style: tt.labelSmall),
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: 'Próximo mês',
          icon: const Icon(Icons.chevron_right_rounded),
          onPressed: () => onMudou(competenciaProxima(competencia)),
        ),
      ],
    );
  }
}
