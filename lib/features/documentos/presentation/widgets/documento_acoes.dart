import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/arquivos/arquivo_acoes.dart';
import '../../../../core/arquivos/arquivo_remoto.dart';
import '../../../../core/media/midia_destino.dart';
import '../../../../core/providers/core_providers.dart';
import '../../data/documento_modelos.dart';
import '../../domain/exportacao_docx.dart';

void _aviso(BuildContext c, String m) =>
    ScaffoldMessenger.maybeOf(c)?.showSnackBar(SnackBar(content: Text(m)));

/// Baixa o PDF do servidor e abre a folha de compartilhar do sistema.
Future<void> compartilharPdfDocumento(
  BuildContext context,
  WidgetRef ref,
  int id,
  Rect origem,
) async {
  try {
    final f = await ArquivoRemoto(ref.read(apiClientProvider)).baixar(
      '/api/mobile/documents/$id/pdf',
      nomeSugerido: 'documento-$id.pdf',
      objetoFalha: 'o PDF',
    );
    await compartilharArquivo(f, origem: origem);
  } on ArquivoRemotoException catch (e) {
    if (context.mounted) _aviso(context, e.mensagem);
  }
}

/// Exporta em .txt pela rota mobile e abre a folha de compartilhar.
Future<void> exportarDocumento(
  BuildContext context,
  WidgetRef ref,
  DocumentoDetalhe d,
  Rect origem,
) async {
  try {
    final nome = nomeArquivoSeguro(
      d.titulo.replaceAll(RegExp(r'\s+'), '_'),
      padrao: 'documento',
    );
    final f = await ArquivoRemoto(ref.read(apiClientProvider)).baixar(
      '/api/mobile/documents/${d.id}/export',
      query: {'formato': 'txt'},
      nomeSugerido: '$nome.txt',
    );
    await compartilharArquivo(f, assunto: d.titulo, origem: origem);
  } on ArquivoRemotoException catch (e) {
    if (context.mounted) _aviso(context, e.mensagem);
  }
}

/// Exporta em Word (.docx) pela rota mobile e abre a folha de compartilhar.
/// Servidor antigo responde 400 FORMATO_INDISPONIVEL: avisa em português claro.
Future<void> exportarDocumentoDocx(
  BuildContext context,
  WidgetRef ref,
  DocumentoDetalhe d,
  Rect origem,
) async {
  try {
    final nome = nomeArquivoSeguro(
      d.titulo.replaceAll(RegExp(r'\s+'), '_'),
      padrao: 'documento',
    );
    final f = await ArquivoRemoto(ref.read(apiClientProvider)).baixar(
      '/api/mobile/documents/${d.id}/export',
      query: {'formato': 'docx'},
      nomeSugerido: '$nome.docx',
    );
    await compartilharArquivo(f, assunto: d.titulo, origem: origem);
  } on ArquivoRemotoException catch (e) {
    if (context.mounted) _aviso(context, mensagemExportacaoDocx(e.mensagem));
  }
}

Future<bool> confirmarExclusao(BuildContext context, String titulo) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Excluir documento?'),
      content: Text(
        '"$titulo" será removido da lista. Esta ação não pode ser desfeita pelo app.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(c, true),
          child: const Text('Excluir'),
        ),
      ],
    ),
  );
  return r ?? false;
}
