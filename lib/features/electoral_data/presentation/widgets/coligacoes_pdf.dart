import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../../../../core/network/friendly_error.dart';
import '../providers/coligacoes_providers.dart';

/// Baixa o PDF da árvore de coligações (ou de um bloco, via [subcoligacao]) e
/// abre a visualização/impressão (ou o compartilhamento).
Future<void> abrirPdfColigacoes(
  BuildContext context,
  WidgetRef ref, {
  required ColigacoesParams params,
  String subcoligacao = '',
  String? rotuloBloco,
  bool compartilhar = false,
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  messenger?.showSnackBar(
    SnackBar(
      content: Text(
        rotuloBloco == null
            ? 'Gerando PDF da árvore...'
            : 'Gerando PDF de $rotuloBloco...',
      ),
      duration: const Duration(seconds: 60),
    ),
  );
  final sufixo = subcoligacao.isEmpty ? 'arvore' : 'bloco-$subcoligacao';
  final nome =
      'coligacoes-${params.estado}-${params.ano}-${params.cargo}-$sufixo.pdf';
  try {
    final bytes = await ref
        .read(coligacoesDatasourceProvider)
        .baixarPdf(
          ano: params.ano,
          estado: params.estado,
          cargo: params.cargo,
          municipio: params.municipio,
          subcoligacao: subcoligacao,
        );
    messenger?.hideCurrentSnackBar();
    final dados = Uint8List.fromList(bytes);
    if (compartilhar) {
      await Printing.sharePdf(bytes: dados, filename: nome);
    } else {
      await Printing.layoutPdf(onLayout: (_) async => dados, name: nome);
    }
  } catch (e) {
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        content: Text('Não foi possível gerar o PDF: ${mensagemAmigavel(e)}'),
      ),
    );
  }
}
