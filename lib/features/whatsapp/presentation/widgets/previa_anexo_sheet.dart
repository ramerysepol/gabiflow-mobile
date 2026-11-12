import 'dart:io';

import 'package:flutter/material.dart';

/// Pre-visualizacao antes de enviar imagem/video/documento, com campo de
/// legenda (paridade com o preview do ChatInput.tsx da central web).
/// Retorna a legenda (pode ser vazia) ao confirmar; null se cancelou.
class PreviaAnexoSheet extends StatefulWidget {
  const PreviaAnexoSheet({
    super.key,
    required this.caminho,
    required this.tipo,
    this.nome,
  });

  final String caminho;
  final String tipo; // image | video | document
  final String? nome;

  static Future<String?> mostrar(
    BuildContext context, {
    required String caminho,
    required String tipo,
    String? nome,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) =>
          PreviaAnexoSheet(caminho: caminho, tipo: tipo, nome: nome),
    );
  }

  @override
  State<PreviaAnexoSheet> createState() => _PreviaAnexoSheetState();
}

class _PreviaAnexoSheetState extends State<PreviaAnexoSheet> {
  final _legendaCtrl = TextEditingController();

  @override
  void dispose() {
    _legendaCtrl.dispose();
    super.dispose();
  }

  String get _titulo => switch (widget.tipo) {
    'image' => 'Enviar imagem',
    'video' => 'Enviar vídeo',
    _ => 'Enviar documento',
  };

  String _tamanho() {
    try {
      final b = File(widget.caminho).lengthSync();
      return b >= 1024 * 1024
          ? '${(b / (1024 * 1024)).toStringAsFixed(1)} MB'
          : '${(b / 1024).round()} KB';
    } catch (_) {
      return '';
    }
  }

  Widget _previa(ColorScheme cs) {
    if (widget.tipo == 'image') {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.file(
          File(widget.caminho),
          height: 260,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => _arquivo(cs, Icons.image_rounded),
        ),
      );
    }
    return _arquivo(
      cs,
      widget.tipo == 'video'
          ? Icons.videocam_rounded
          : Icons.insert_drive_file_rounded,
    );
  }

  Widget _arquivo(ColorScheme cs, IconData icone) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: cs.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      children: [
        Icon(icone, size: 36, color: cs.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.nome ?? widget.caminho.split('/').last,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(
                _tamanho(),
                style: TextStyle(fontSize: 12, color: cs.outline),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _titulo,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Center(child: _previa(cs)),
          const SizedBox(height: 12),
          TextField(
            controller: _legendaCtrl,
            minLines: 1,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Adicionar legenda...',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancelar'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () =>
                      Navigator.of(context).pop(_legendaCtrl.text.trim()),
                  icon: const Icon(Icons.send_rounded, size: 18),
                  label: const Text('Enviar'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
