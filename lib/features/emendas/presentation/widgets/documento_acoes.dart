import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/arquivos/arquivo_acoes.dart';
import '../../../../core/arquivos/arquivo_remoto.dart';
import '../../../../core/media/visualizador_midia_tela.dart';
import '../../../../core/providers/core_providers.dart';
import '../../data/models/destinacao_detalhe_modelos.dart';
import 'emendas_comuns.dart';

Future<ArquivoBaixado> _baixar(WidgetRef ref, DocumentoEmenda doc) =>
    ArquivoRemoto(
      ref.read(apiClientProvider),
    ).baixar(doc.url, nomeSugerido: doc.nomeOriginal);

/// Baixa e abre: imagem em tela cheia, PDF no visualizador, o resto na folha
/// de compartilhar/salvar do sistema.
Future<void> abrirDocumentoEmenda(
  BuildContext context,
  WidgetRef ref,
  DocumentoEmenda doc,
) async {
  avisar(context, 'Baixando ${doc.nomeOriginal}…');
  try {
    final f = await _baixar(ref, doc);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    if (doc.ehImagem) {
      await abrirVisualizadorMidia(
        context,
        titulo: doc.nomeOriginal,
        local: f.caminho,
        nome: doc.nomeOriginal,
        mime: doc.mime ?? 'image/*',
        midia: InteractiveViewer(
          maxScale: 5,
          child: Center(child: Image.file(File(f.caminho))),
        ),
      );
    } else if ((doc.mime ?? '') == 'application/pdf') {
      await abrirPdf(f);
    } else {
      await compartilharArquivo(f);
    }
  } on ArquivoRemotoException catch (e) {
    if (context.mounted) avisar(context, e.mensagem);
  } catch (e) {
    if (context.mounted) avisar(context, e.toString());
  }
}

/// Baixa e abre a folha de compartilhar/salvar.
Future<void> baixarDocumentoEmenda(
  BuildContext context,
  WidgetRef ref,
  DocumentoEmenda doc,
) async {
  try {
    final f = await _baixar(ref, doc);
    await compartilharArquivo(f);
  } on ArquivoRemotoException catch (e) {
    if (context.mounted) avisar(context, e.mensagem);
  }
}
