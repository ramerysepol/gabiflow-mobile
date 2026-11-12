import 'dart:ui' show Rect;

import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../network/friendly_error.dart';
import 'arquivo_remoto.dart';

/// Abre o PDF baixado na visualizacao/impressao do sistema (pacote printing).
Future<void> abrirPdf(ArquivoBaixado f) async {
  try {
    final bytes = await f.arquivo.readAsBytes();
    await Printing.layoutPdf(onLayout: (_) async => bytes, name: f.nome);
  } catch (e) {
    throw ArquivoRemotoException(
      'Não foi possível abrir o PDF: ${mensagemAmigavel(e)}',
    );
  }
}

/// Abre a folha de compartilhar/salvar do sistema (CSV, XLSX, PNG, PDF...).
/// [origem] e' o retangulo do botao (obrigatorio no iPad).
Future<void> compartilharArquivo(
  ArquivoBaixado f, {
  String? assunto,
  Rect? origem,
}) async {
  try {
    await Share.shareXFiles(
      [XFile(f.caminho, mimeType: f.mime, name: f.nome)],
      subject: assunto,
      sharePositionOrigin: origem,
    );
  } catch (e) {
    throw ArquivoRemotoException(
      'Não foi possível compartilhar o arquivo: ${mensagemAmigavel(e)}',
    );
  }
}
