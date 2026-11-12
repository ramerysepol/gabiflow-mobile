import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// Pergunta câmera ou galeria e devolve os bytes da imagem (null se o
/// usuário cancelar). Erros de permissão são repassados a quem chamou.
Future<Uint8List?> escolherImagem(BuildContext context) async {
  final origem = await showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Tirar foto'),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Escolher da galeria'),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
        ],
      ),
    ),
  );
  if (origem == null) return null;
  final x = await ImagePicker().pickImage(
    source: origem,
    maxWidth: 1600,
    maxHeight: 1600,
  );
  return x?.readAsBytes();
}
