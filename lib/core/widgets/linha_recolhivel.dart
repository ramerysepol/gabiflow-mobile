import 'package:flutter/material.dart';

/// Linha que abre e fecha um conteúdo, com título e resumo de uma linha.
/// Sem bordas próprias: quem usa decide o cartão em volta (ver
/// [GrupoRecolhivel]). Alvo de toque com no mínimo 54 px de altura.
class LinhaRecolhivel extends StatelessWidget {
  const LinhaRecolhivel({
    super.key,
    required this.titulo,
    required this.resumo,
    required this.filhos,
    this.inicialmenteAberta = false,
    this.icone,
  });

  final String titulo;
  final String resumo;
  final List<Widget> filhos;
  final bool inicialmenteAberta;
  final IconData? icone;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        initiallyExpanded: inicialmenteAberta,
        minTileHeight: 54,
        tilePadding: const EdgeInsets.symmetric(horizontal: 16),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        expandedAlignment: Alignment.topLeft,
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        shape: const Border(),
        collapsedShape: const Border(),
        leading: icone == null ? null : Icon(icone, color: cs.primary),
        title: Text(
          titulo,
          style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        subtitle: resumo.isEmpty
            ? null
            : Text(
                resumo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
        children: filhos,
      ),
    );
  }
}

/// Cartão que agrupa várias [LinhaRecolhivel] separadas por divisórias.
class GrupoRecolhivel extends StatelessWidget {
  const GrupoRecolhivel({super.key, required this.linhas});
  final List<Widget> linhas;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (linhas.isEmpty) return const SizedBox.shrink();
    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < linhas.length; i++) ...[
            if (i > 0) Divider(height: 1, color: cs.outlineVariant),
            linhas[i],
          ],
        ],
      ),
    );
  }
}
