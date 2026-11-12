import 'package:flutter/material.dart';

import '../../../domain/busca_opcoes.dart';

/// Texto com os trechos da busca em negrito (e cor primária).
class TextoRealcado extends StatelessWidget {
  const TextoRealcado(this.texto, this.trechos, {super.key, this.estilo});

  final String texto;
  final List<Trecho> trechos;
  final TextStyle? estilo;

  @override
  Widget build(BuildContext context) {
    final base = estilo ?? DefaultTextStyle.of(context).style;
    final cor = Theme.of(context).colorScheme.primary;
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          for (final s in segmentar(texto, trechos))
            TextSpan(
              text: s.texto,
              style: s.destaque
                  ? TextStyle(fontWeight: FontWeight.w800, color: cor)
                  : null,
            ),
        ],
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }
}
