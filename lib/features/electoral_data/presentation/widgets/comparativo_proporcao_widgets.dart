import 'package:flutter/material.dart';

import '../../data/models/comparativo_bairro_model.dart';
import '../../domain/comparativo_logica.dart';
import '../comparativo_args.dart';
import 'numero_formatado.dart';

/// Barra de proporção de votos para 2 a 4 candidatos.
class BarraProporcao extends StatelessWidget {
  const BarraProporcao({
    super.key,
    required this.votos,
    required this.cores,
    this.altura = 6,
  });

  final List<int> votos;
  final List<Color> cores;
  final double altura;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final total = votos.fold<int>(0, (a, b) => a + b);
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: altura,
        child: total == 0
            ? Container(color: cs.outlineVariant.withValues(alpha: 0.4))
            : Row(
                children: [
                  for (var i = 0; i < votos.length; i++)
                    if (votos[i] > 0)
                      Flexible(
                        flex: votos[i],
                        child: Container(color: cores[i]),
                      ),
                ],
              ),
      ),
    );
  }
}

/// Selo do resultado de uma linha: "A +1.234" (vencedor) ou "Empate B/C".
class SeloVencedor extends StatelessWidget {
  const SeloVencedor({super.key, required this.votos, required this.cores});

  final List<int> votos;
  final List<Color> cores;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final an = analisarVotos(votos);
    final Color cor;
    final String texto;
    if (an.vencedor != null) {
      cor = cores[an.vencedor!];
      texto =
          '${rotuloCandidato(an.vencedor!)} +${formatarNumero(an.diferenca.abs())}';
    } else if (an.temEmpate) {
      cor = cs.onSurfaceVariant;
      texto = rotuloEmpate(an.empatados);
    } else {
      cor = cs.onSurfaceVariant;
      texto = 'Sem votos';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        texto,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: cor),
      ),
    );
  }
}

/// Votos de cada candidato em linha: "A 1.234  B 987 ...".
class VotosPorCandidato extends StatelessWidget {
  const VotosPorCandidato({
    super.key,
    required this.votos,
    required this.cores,
  });

  final List<int> votos;
  final List<Color> cores;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final lider = analisarVotos(votos).empatados.isNotEmpty
        ? analisarVotos(votos).empatados
        : [analisarVotos(votos).vencedor ?? -1];
    return Wrap(
      spacing: 12,
      runSpacing: 2,
      children: [
        for (var i = 0; i < votos.length; i++)
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${rotuloCandidato(i)} ',
                  style: TextStyle(
                    color: cores[i],
                    fontWeight: FontWeight.w900,
                    fontSize: 11,
                  ),
                ),
                TextSpan(
                  text: formatarNumero(votos[i]),
                  style: TextStyle(
                    color: lider.contains(i) ? cores[i] : cs.onSurface,
                    fontWeight: lider.contains(i)
                        ? FontWeight.w800
                        : FontWeight.w500,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Resumo com totais de votos por candidato (2 a 4) em grade de 2 colunas.
class ResumoCandidatos extends StatelessWidget {
  const ResumoCandidatos({
    super.key,
    required this.candidatos,
    required this.totais,
    required this.cores,
  });

  final List<CandidatoResumoModel> candidatos;
  final List<int> totais;
  final List<Color> cores;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, c) {
        final largura = (c.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var i = 0; i < candidatos.length; i++)
              SizedBox(
                width: largura,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cores[i].withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: cores[i].withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: cores[i],
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              rotuloCandidato(i),
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                color: cs.surface,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              candidatos[i].partido,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: tt.labelSmall?.copyWith(
                                color: cs.onSurfaceVariant,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        candidatos[i].nomeUrna,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: tt.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        formatarNumero(i < totais.length ? totais[i] : 0),
                        style: tt.headlineSmall?.copyWith(
                          color: cores[i],
                          fontWeight: FontWeight.w900,
                          height: 1.0,
                        ),
                      ),
                      Text(
                        'votos',
                        style: tt.labelSmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Cores dos [n] candidatos para o tema atual.
List<Color> coresDosCandidatos(int n, ColorScheme cs) => [
  for (var i = 0; i < n; i++) corComparativo(i, cs),
];
