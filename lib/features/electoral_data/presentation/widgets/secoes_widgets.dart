import 'package:flutter/material.dart';

import '../../data/models/comparativo_bairro_model.dart';
import '../../domain/comparativo_logica.dart';
import 'comparativo_proporcao_widgets.dart';
import 'numero_formatado.dart';

/// Linha de uma seção: zona/seção, votos A × B, local e barra.
class SecaoLinha extends StatelessWidget {
  const SecaoLinha({
    super.key,
    required this.secao,
    required this.corA,
    required this.corB,
    this.margem = const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
    this.mostrarZona = true,
  });

  final SecaoComparativoItem secao;
  final Color corA;
  final Color corB;
  final EdgeInsets margem;
  final bool mostrarZona;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = secao;
    return Container(
      margin: margem,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                mostrarZona
                    ? 'Zona ${s.zona} · Seção ${s.secao}'
                    : 'Seção ${s.secao}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Text(
                formatarNumero(s.votosA),
                style: TextStyle(
                  color: corA,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
              Text(
                '  ×  ',
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
              ),
              Text(
                formatarNumero(s.votosB),
                style: TextStyle(
                  color: corB,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          if (s.local.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              s.local,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: 8),
          BarraProporcao(votos: [s.votosA, s.votosB], cores: [corA, corB]),
        ],
      ),
    );
  }
}

/// Zona com total de A × B, barra e (expandida) as suas seções.
class ZonaSecoesCard extends StatelessWidget {
  const ZonaSecoesCard({
    super.key,
    required this.zona,
    required this.corA,
    required this.corB,
  });

  final ZonaSecoes zona;
  final Color corA;
  final Color corB;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cores = [corA, corB];
    final votos = [zona.votosA, zona.votosB];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      child: Container(
        decoration: BoxDecoration(
          color: cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.6)),
        ),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
            childrenPadding: const EdgeInsets.only(bottom: 8),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    'Zona ${zona.zona}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                SeloVencedor(votos: votos, cores: cores),
              ],
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 6, right: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  VotosPorCandidato(votos: votos, cores: cores),
                  const SizedBox(height: 6),
                  BarraProporcao(votos: votos, cores: cores),
                  const SizedBox(height: 4),
                  Text(
                    '${zona.qtdSecoes} seções · ambos ${zona.ambos} · '
                    'só A ${zona.soA} · só B ${zona.soB}',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            children: [
              for (final s in zona.secoes)
                SecaoLinha(
                  secao: s,
                  corA: corA,
                  corB: corB,
                  mostrarZona: false,
                  margem: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Resumo: ambos / só A / só B / nenhum e nº de zonas.
class ResumoSecoesCard extends StatelessWidget {
  const ResumoSecoesCard({super.key, required this.m, required this.zonas});

  final SecoesComparativoModel m;
  final int zonas;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Nas ${m.totalSecoes} seções (${zonas == 1 ? '1 zona' : '$zonas zonas'}): '
            'ambos em ${m.secoesComAmbos}, só A em ${m.secoesSoA}, '
            'só B em ${m.secoesSoB}, nenhum em ${m.secoesSemNenhum}.',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            'Quando os dois aparecem na maioria das seções e a razão '
            'entre os votos se mantém, a liderança provavelmente '
            'trabalhou para os dois candidatos.',
            style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
