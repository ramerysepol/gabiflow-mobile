import 'package:flutter/material.dart';

import '../../data/models/comparativo_bairro_model.dart';
import '../../data/models/comparativo_zonas_model.dart';
import 'comparativo_proporcao_widgets.dart';

/// Cartão de uma linha do comparativo (bairro ou zona): título, selo do
/// vencedor, votos por candidato e barra de proporção.
class LinhaComparativoCard extends StatelessWidget {
  const LinhaComparativoCard({
    super.key,
    required this.titulo,
    required this.votos,
    required this.cores,
    required this.secoes,
    this.onTap,
    this.trailing,
    this.destaque = false,
    this.margem = const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
  });

  final String titulo;
  final List<int> votos;
  final List<Color> cores;
  final int secoes;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool destaque;
  final EdgeInsets margem;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: margem,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
          decoration: BoxDecoration(
            color: destaque ? cs.surfaceContainer : cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.6)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      titulo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SeloVencedor(votos: votos, cores: cores),
                  trailing ??
                      Icon(
                        Icons.chevron_right,
                        size: 18,
                        color: cs.onSurfaceVariant,
                      ),
                ],
              ),
              const SizedBox(height: 6),
              VotosPorCandidato(votos: votos, cores: cores),
              const SizedBox(height: 6),
              BarraProporcao(votos: votos, cores: cores),
              const SizedBox(height: 4),
              Text(
                '$secoes ${secoes == 1 ? 'seção' : 'seções'}',
                style: TextStyle(fontSize: 10.5, color: cs.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Zona expansível: cabeçalho com totais e, aberta, os bairros da zona.
class ZonaExpansivelCard extends StatelessWidget {
  const ZonaExpansivelCard({
    super.key,
    required this.zona,
    required this.cores,
    required this.onTapBairro,
  });

  final ZonaComparativaItem zona;
  final List<Color> cores;
  final void Function(BairroComparativoItem bairro) onTapBairro;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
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
                SeloVencedor(votos: zona.votos, cores: cores),
              ],
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 6, right: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  VotosPorCandidato(votos: zona.votos, cores: cores),
                  const SizedBox(height: 6),
                  BarraProporcao(votos: zona.votos, cores: cores),
                  const SizedBox(height: 4),
                  Text(
                    '${zona.secoes} seções · ${zona.bairros.length} bairros',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            children: [
              for (final b in zona.bairros)
                LinhaComparativoCard(
                  titulo: b.bairro.isEmpty ? '(sem bairro)' : b.bairro,
                  votos: b.votos,
                  cores: cores,
                  secoes: b.secoes,
                  destaque: true,
                  margem: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  onTap: () => onTapBairro(b),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
