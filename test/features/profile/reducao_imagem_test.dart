import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/profile/domain/reducao_imagem.dart';
import 'package:image/image.dart' as img;

Uint8List _ruido(int w, int h) {
  final r = Random(1);
  final im = img.Image(width: w, height: h);
  for (final p in im) {
    p.setRgb(r.nextInt(256), r.nextInt(256), r.nextInt(256));
  }
  return Uint8List.fromList(img.encodePng(im));
}

void main() {
  test('reduz imagem grande e ruidosa para até 100 KB em JPEG quadrado', () {
    final saida = reduzirParaLimite(_ruido(1200, 900));
    expect(saida.length, lessThanOrEqualTo(limiteAvatarBytes));
    final dec = img.decodeJpg(saida)!;
    expect(dec.width, dec.height);
  });
  test('bytes inválidos geram FormatException', () {
    expect(
      () => reduzirParaLimite(Uint8List.fromList([1, 2, 3])),
      throwsFormatException,
    );
  });
  test('documento limita o maior lado e mantém PNG', () {
    final saida = reduzirParaDocumento(_ruido(1600, 400), ladoMax: 800);
    final dec = img.decodePng(saida)!;
    expect(dec.width, 800);
    expect(dec.height, 200);
  });
}
