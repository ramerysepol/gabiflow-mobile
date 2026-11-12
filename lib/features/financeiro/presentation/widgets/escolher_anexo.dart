import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/datasources/erro_financeiro.dart';
import '../../domain/reducao_foto.dart';
import '../../domain/tipos_anexo.dart';
import 'fin_estados.dart';

/// Origem do anexo: 'camera', 'galeria' ou 'arquivo'.
///
/// Devolve o caminho PRONTO para enviar: foto grande já reduzida (lado maior
/// de ~2000 px, JPEG), tipo e tamanho validados contra o que o servidor
/// aceita. Nulo se o usuário cancelou ou o arquivo foi recusado (a mensagem
/// já foi mostrada).
Future<String?> escolherAnexo(
  BuildContext context,
  String origem, {
  List<String>? extensoes,
}) async {
  String? caminho;
  try {
    if (origem == 'arquivo') {
      caminho = (await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: extensoes ?? extensoesAnexo,
      ))?.path;
    } else {
      final x = await ImagePicker().pickImage(
        source: origem == 'camera' ? ImageSource.camera : ImageSource.gallery,
      );
      caminho = x?.path;
    }
  } catch (e) {
    if (context.mounted) {
      avisar(context, 'Não foi possível abrir o arquivo.', erro: true);
    }
    return null;
  }
  if (caminho == null) return null;
  try {
    final pronto = await prepararFotoParaEnvio(caminho);
    final nome = pronto.split(RegExp(r'[\\/]')).last;
    final erro = validarAnexo(nome, await File(pronto).length());
    if (erro != null) {
      if (context.mounted) avisar(context, erro, erro: true);
      return null;
    }
    return pronto;
  } catch (e) {
    if (context.mounted) avisar(context, mensagemErro(e), erro: true);
    return null;
  }
}
