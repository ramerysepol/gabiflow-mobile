import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../../../core/network/friendly_error.dart';

/// Aguarda o PDF do servidor e abre a caixa de impressão/compartilhamento.
/// Erros aparecem em snackbar. Retorna true se o PDF foi aberto.
Future<bool> abrirPdfServidor(
  BuildContext context,
  Future<Uint8List> futuro, {
  String nomeArquivo = 'relatorio.pdf',
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  try {
    final bytes = await futuro;
    messenger?.hideCurrentSnackBar();
    await Printing.layoutPdf(onLayout: (_) async => bytes, name: nomeArquivo);
    return true;
  } catch (e) {
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          servidorRespondeuComErro(e)
              ? mensagemErroGerarArquivo(e)
              : 'Não foi possível gerar o PDF: ${mensagemAmigavel(e)}',
        ),
      ),
    );
    return false;
  }
}

/// Botão de PDF reutilizável. [gerar] devolve o PDF; enquanto carrega mostra
/// um indicador e ignora novos toques. [rotulo] != null vira botão com texto
/// (senão, ícone para AppBar).
class PdfAcaoButton extends StatefulWidget {
  const PdfAcaoButton({
    super.key,
    required this.gerar,
    this.rotulo,
    this.tooltip = 'Gerar PDF',
    this.nomeArquivo = 'relatorio.pdf',
    this.habilitado = true,
  });

  final Future<Uint8List> Function() gerar;
  final String? rotulo;
  final String tooltip;
  final String nomeArquivo;
  final bool habilitado;

  @override
  State<PdfAcaoButton> createState() => _PdfAcaoButtonState();
}

class _PdfAcaoButtonState extends State<PdfAcaoButton> {
  bool _carregando = false;

  Future<void> _tocar() async {
    setState(() => _carregando = true);
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(
        content: Text('Gerando PDF...'),
        duration: Duration(seconds: 30),
      ),
    );
    await abrirPdfServidor(
      context,
      widget.gerar(),
      nomeArquivo: widget.nomeArquivo,
    );
    if (mounted) setState(() => _carregando = false);
  }

  @override
  Widget build(BuildContext context) {
    final ativo = widget.habilitado && !_carregando;
    const spinner = SizedBox(
      width: 18,
      height: 18,
      child: CircularProgressIndicator(strokeWidth: 2),
    );
    if (widget.rotulo != null) {
      return OutlinedButton.icon(
        onPressed: ativo ? _tocar : null,
        icon: _carregando
            ? spinner
            : const Icon(Icons.picture_as_pdf_outlined, size: 18),
        label: Text(widget.rotulo!),
      );
    }
    if (_carregando) {
      return const Padding(padding: EdgeInsets.all(14), child: spinner);
    }
    return IconButton(
      tooltip: widget.tooltip,
      icon: const Icon(Icons.picture_as_pdf_outlined),
      onPressed: ativo ? _tocar : null,
    );
  }
}
