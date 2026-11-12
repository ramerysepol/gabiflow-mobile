// Redução de fotos antes do envio (comprovantes de Finanças e fotos de obra
// de Emendas): o nginx de produção pode recusar upload grande e o servidor
// lê a imagem por visão, que não precisa de mais que ~2000 px.

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Lado maior da foto enviada (px).
const ladoMaximoFoto = 2000;

/// Abaixo disto o arquivo já é pequeno: segue como está (sem recomprimir).
const _tamanhoDispensaBytes = 600 * 1024;

const _extensoesDecodificaveis = {'jpg', 'jpeg', 'png', 'webp'};

/// Reduz [bytes] para JPEG com lado maior de até [ladoMax]. Corrige a
/// orientação EXIF. Lança [FormatException] se não for imagem decodificável.
Uint8List reduzirFotoParaEnvio(
  Uint8List bytes, {
  int ladoMax = ladoMaximoFoto,
  int qualidade = 85,
}) {
  img.Image? original;
  try {
    original = img.decodeImage(bytes);
  } catch (_) {
    original = null;
  }
  if (original == null) {
    throw const FormatException('Arquivo não é uma imagem válida');
  }
  var imagem = img.bakeOrientation(original);
  final maior = imagem.width > imagem.height ? imagem.width : imagem.height;
  if (maior > ladoMax) {
    imagem = imagem.width >= imagem.height
        ? img.copyResize(imagem, width: ladoMax)
        : img.copyResize(imagem, height: ladoMax);
  }
  return Uint8List.fromList(img.encodeJpg(imagem, quality: qualidade));
}

/// True se o nome é uma imagem que o app sabe reduzir (HEIC/GIF seguem
/// como vieram).
bool ehImagemReduzivel(String nome) {
  final ext = nome.contains('.') ? nome.split('.').last.toLowerCase() : '';
  return _extensoesDecodificaveis.contains(ext);
}

/// Devolve o caminho do arquivo a enviar: uma cópia JPEG reduzida se for
/// foto grande; o próprio [caminho] se não for imagem reduzível, já for
/// pequena ou não puder ser decodificada.
Future<String> prepararFotoParaEnvio(String caminho) async {
  final nome = caminho.split(RegExp(r'[\\/]')).last;
  if (!ehImagemReduzivel(nome)) return caminho;
  try {
    final arquivo = File(caminho);
    if (await arquivo.length() <= _tamanhoDispensaBytes) return caminho;
    final reduzida = await compute(
      reduzirFotoParaEnvio,
      await arquivo.readAsBytes(),
    );
    final saida = File(
      '${Directory.systemTemp.path}/foto_${DateTime.now().microsecondsSinceEpoch}.jpg',
    );
    await saida.writeAsBytes(reduzida, flush: true);
    return saida.path;
  } catch (_) {
    return caminho;
  }
}
