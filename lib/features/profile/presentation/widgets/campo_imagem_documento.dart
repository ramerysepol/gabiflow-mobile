import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/services/app_messenger.dart';
import '../../domain/reducao_imagem.dart';
import 'escolher_imagem.dart';

Uint8List _reduzir(Uint8List b) => reduzirParaDocumento(b);

/// Prévia + botão para trocar logomarca/assinatura. Entrega a imagem como
/// data URI PNG (formato que a web grava em configuracao_parlamentar).
class CampoImagemDocumento extends StatefulWidget {
  const CampoImagemDocumento({
    super.key,
    required this.rotulo,
    required this.valor,
    required this.aoMudar,
  });

  final String rotulo;
  final String? valor;
  final ValueChanged<String?> aoMudar;

  @override
  State<CampoImagemDocumento> createState() => _CampoImagemDocumentoState();
}

class _CampoImagemDocumentoState extends State<CampoImagemDocumento> {
  bool _processando = false;

  Uint8List? get _bytes {
    final v = widget.valor;
    if (v == null || !v.startsWith('data:image')) return null;
    try {
      return base64Decode(v.split(',').last);
    } catch (_) {
      return null;
    }
  }

  Future<void> _trocar() async {
    try {
      final bytes = await escolherImagem(context);
      if (bytes == null || !mounted) return;
      setState(() => _processando = true);
      final png = await compute(_reduzir, bytes);
      widget.aoMudar('data:image/png;base64,${base64Encode(png)}');
    } on FormatException {
      AppMessenger.mostrar('Escolha um arquivo de imagem válido.');
    } catch (_) {
      AppMessenger.mostrar('Não foi possível abrir a imagem.');
    } finally {
      if (mounted) setState(() => _processando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bytes = _bytes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.rotulo,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Container(
          height: 110,
          width: double.infinity,
          decoration: BoxDecoration(
            color: cs.surfaceContainerHighest.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: cs.outlineVariant),
          ),
          child: bytes != null
              ? Padding(
                  padding: const EdgeInsets.all(8),
                  child: Image.memory(bytes, fit: BoxFit.contain),
                )
              : (widget.valor ?? '').startsWith('http')
              ? Padding(
                  padding: const EdgeInsets.all(8),
                  child: Image.network(widget.valor!, fit: BoxFit.contain),
                )
              : Center(
                  child: Text(
                    'Sem imagem',
                    style: TextStyle(color: cs.onSurfaceVariant),
                  ),
                ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            OutlinedButton.icon(
              onPressed: _processando ? null : _trocar,
              icon: _processando
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.upload_outlined, size: 18),
              label: Text(bytes == null ? 'Enviar imagem' : 'Trocar imagem'),
            ),
            if (bytes != null) ...[
              const SizedBox(width: 8),
              TextButton(
                onPressed: _processando ? null : () => widget.aoMudar(null),
                child: const Text('Remover'),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
