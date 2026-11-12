import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Captura o mapa (RepaintBoundary), acrescenta um rodapé com título e
/// subtítulo e compartilha como PNG.
class MapaPngService {
  const MapaPngService._();

  static const _pixelRatio = 3.0;

  static Future<void> compartilhar({
    required GlobalKey chaveMapa,
    required String titulo,
    required String subtitulo,
    required String nomeArquivo,
  }) async {
    final boundary =
        chaveMapa.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) throw Exception('Mapa indisponível para exportação');
    final mapa = await boundary.toImage(pixelRatio: _pixelRatio);
    try {
      final bytes = await _comRodape(mapa, titulo, subtitulo);
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$nomeArquivo');
      await file.writeAsBytes(bytes, flush: true);
      await Share.shareXFiles([
        XFile(file.path, mimeType: 'image/png'),
      ], subject: titulo);
    } finally {
      mapa.dispose();
    }
  }

  static Future<List<int>> _comRodape(
    ui.Image mapa,
    String titulo,
    String subtitulo,
  ) async {
    final largura = mapa.width.toDouble();
    final alturaRodape = 56.0 * _pixelRatio;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    canvas.drawRect(
      Rect.fromLTWH(0, 0, largura, mapa.height + alturaRodape),
      Paint()..color = Colors.white,
    );
    canvas.drawImage(mapa, Offset.zero, Paint());

    _texto(
      canvas,
      titulo,
      largura,
      mapa.height + 8 * _pixelRatio,
      14 * _pixelRatio,
      FontWeight.w700,
      const Color(0xFF111827),
    );
    _texto(
      canvas,
      subtitulo,
      largura,
      mapa.height + 30 * _pixelRatio,
      11 * _pixelRatio,
      FontWeight.w400,
      const Color(0xFF4B5563),
    );

    final img = await recorder.endRecording().toImage(
      mapa.width,
      (mapa.height + alturaRodape).round(),
    );
    try {
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw Exception('Falha ao gerar a imagem');
      return data.buffer.asUint8List();
    } finally {
      img.dispose();
    }
  }

  static void _texto(
    Canvas canvas,
    String texto,
    double largura,
    double y,
    double tamanho,
    FontWeight peso,
    Color cor,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: texto,
        style: TextStyle(fontSize: tamanho, fontWeight: peso, color: cor),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: largura - 24 * _pixelRatio);
    tp.paint(canvas, Offset(12 * _pixelRatio, y));
  }
}
