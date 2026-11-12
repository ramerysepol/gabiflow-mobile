import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Limite do servidor para a foto de perfil (POST /api/upload/avatar).
const int limiteAvatarBytes = 100 * 1024;

img.Image? _decodificar(Uint8List bytes) {
  try {
    return img.decodeImage(bytes);
  } catch (_) {
    return null; // arquivo truncado/inválido: o decoder pode lançar RangeError
  }
}

/// Reduz uma imagem para caber em [limite] bytes, em JPEG (tipo aceito pelo
/// servidor). Corrige a orientação, corta no quadrado central (foto de
/// perfil) e vai baixando lado e qualidade até caber.
/// Lança [FormatException] se os bytes não forem uma imagem.
Uint8List reduzirParaLimite(
  Uint8List bytes, {
  int limite = limiteAvatarBytes,
  int ladoInicial = 512,
}) {
  final decodificada = _decodificar(bytes);
  if (decodificada == null) {
    throw const FormatException('Arquivo não é uma imagem válida');
  }
  final orientada = img.bakeOrientation(decodificada);
  final lado = orientada.width < orientada.height
      ? orientada.width
      : orientada.height;
  final quadrada = img.copyCrop(
    orientada,
    x: (orientada.width - lado) ~/ 2,
    y: (orientada.height - lado) ~/ 2,
    width: lado,
    height: lado,
  );

  var alvo = lado < ladoInicial ? lado : ladoInicial;
  while (true) {
    final base = alvo == lado
        ? quadrada
        : img.copyResize(quadrada, width: alvo, height: alvo);
    for (var qualidade = 85; qualidade >= 40; qualidade -= 15) {
      final saida = Uint8List.fromList(img.encodeJpg(base, quality: qualidade));
      if (saida.length <= limite) return saida;
    }
    if (alvo <= 64) {
      return Uint8List.fromList(img.encodeJpg(base, quality: 30));
    }
    alvo = (alvo * 0.75).round();
  }
}

/// Reduz logomarca/assinatura para no máximo [ladoMax] px, em PNG (preserva
/// transparência), sem cortar. Lança [FormatException] se não for imagem.
Uint8List reduzirParaDocumento(Uint8List bytes, {int ladoMax = 800}) {
  final decodificada = _decodificar(bytes);
  if (decodificada == null) {
    throw const FormatException('Arquivo não é uma imagem válida');
  }
  var imagem = img.bakeOrientation(decodificada);
  final maior = imagem.width > imagem.height ? imagem.width : imagem.height;
  if (maior > ladoMax) {
    imagem = imagem.width >= imagem.height
        ? img.copyResize(imagem, width: ladoMax)
        : img.copyResize(imagem, height: ladoMax);
  }
  return Uint8List.fromList(img.encodePng(imagem));
}
