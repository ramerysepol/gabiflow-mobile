import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/arquivos/arquivo_acoes.dart';
import '../../../../core/arquivos/arquivo_remoto.dart';
import '../../../../core/providers/core_providers.dart';
import '../providers/envelopes_providers.dart';

/// Prévia do QR Code (PNG) da página pública; tocar amplia e compartilha.
class PublicarQrCode extends ConsumerStatefulWidget {
  const PublicarQrCode({
    super.key,
    required this.destinacaoId,
    required this.versao,
  });

  final int destinacaoId;

  /// Muda quando o QR muda (slug novo): recarrega a imagem.
  final String versao;

  @override
  ConsumerState<PublicarQrCode> createState() => _State();
}

class _State extends ConsumerState<PublicarQrCode> {
  ArquivoBaixado? _arquivo;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void didUpdateWidget(PublicarQrCode old) {
    super.didUpdateWidget(old);
    if (old.versao != widget.versao) _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _arquivo = null;
      _erro = null;
    });
    try {
      final f = await ref
          .read(emendasExtrasDsProvider)
          .baixarQrcode(
            ArquivoRemoto(ref.read(apiClientProvider)),
            widget.destinacaoId,
            'png',
            nomeSugerido: 'qrcode-${widget.versao}.png',
          );
      if (mounted) setState(() => _arquivo = f);
    } on ArquivoRemotoException catch (e) {
      if (mounted) setState(() => _erro = e.mensagem);
    }
  }

  void _ampliar(ArquivoBaixado f) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            title: const Text('QR Code'),
            actions: [
              IconButton(
                tooltip: 'Compartilhar QR Code (PNG)',
                icon: const Icon(Icons.share_outlined),
                onPressed: () => compartilharArquivo(f),
              ),
            ],
          ),
          body: Center(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(16),
              child: Image.file(File(f.caminho)),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final f = _arquivo;
    if (_erro != null) {
      return Row(
        children: [
          Expanded(
            child: Text(_erro!, style: Theme.of(context).textTheme.bodySmall),
          ),
          TextButton(onPressed: _carregar, child: const Text('Tentar')),
        ],
      );
    }
    if (f == null) {
      return const SizedBox(
        height: 120,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Row(
      children: [
        InkWell(
          onTap: () => _ampliar(f),
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.all(4),
            child: Image.file(File(f.caminho), width: 120, height: 120),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => compartilharArquivo(f),
            icon: const Icon(Icons.qr_code_2, size: 18),
            label: const Text('Compartilhar QR (PNG)'),
          ),
        ),
      ],
    );
  }
}
