import 'package:flutter/material.dart';

import '../../domain/etiqueta_modelo.dart';

/// Prévia da folha de etiquetas desenhada em escala (substitui o editor visual
/// da web). A geometria vem de [posicoesDasEtiquetas]/[escalaDaPrevia].
class PreviaEtiqueta extends StatelessWidget {
  const PreviaEtiqueta({super.key, required this.modelo, this.altura = 280});
  final ModeloEtiqueta modelo;
  final double altura;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (_, c) {
        final esc = escalaDaPrevia(modelo, c.maxWidth, altura);
        if (esc <= 0) return SizedBox(height: altura);
        return Center(
          child: SizedBox(
            width: modelo.larguraPapel * esc,
            height: modelo.alturaPapel * esc,
            child: CustomPaint(
              painter: _PintorFolha(
                modelo: modelo,
                escala: esc,
                folha: Colors.white,
                borda: cs.outline,
                etiqueta: cs.primary.withValues(alpha: 0.12),
                bordaEtiqueta: cs.primary,
                texto: cs.primary,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PintorFolha extends CustomPainter {
  _PintorFolha({
    required this.modelo,
    required this.escala,
    required this.folha,
    required this.borda,
    required this.etiqueta,
    required this.bordaEtiqueta,
    required this.texto,
  });

  final ModeloEtiqueta modelo;
  final double escala;
  final Color folha;
  final Color borda;
  final Color etiqueta;
  final Color bordaEtiqueta;
  final Color texto;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = folha);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = borda
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    final fill = Paint()..color = etiqueta;
    final line = Paint()
      ..color = bordaEtiqueta
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6;
    for (final r in posicoesDasEtiquetas(modelo)) {
      final rect = Rect.fromLTWH(
        r.x * escala,
        r.y * escala,
        r.largura * escala,
        r.altura * escala,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(1.5)),
        fill,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(1.5)),
        line,
      );
      // Linhas de texto simuladas, proporcionais ao tamanho da fonte (1pt ≈ 0,3528 mm).
      final alturaLinha = (modelo.tamanhoFonte * 0.3528 * escala).clamp(
        1.0,
        12.0,
      );
      final tinta = Paint()..color = texto.withValues(alpha: 0.35);
      for (var i = 0; i < 3; i++) {
        final y = rect.top + 3 + i * alturaLinha * 1.5;
        if (y + alturaLinha > rect.bottom - 1) break;
        final largura = rect.width * (i == 2 ? 0.45 : 0.75) - 4;
        if (largura <= 0) break;
        canvas.drawRect(
          Rect.fromLTWH(rect.left + 3, y, largura, alturaLinha * 0.5),
          tinta,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_PintorFolha o) =>
      o.modelo != modelo || o.escala != escala || o.etiqueta != etiqueta;
}
