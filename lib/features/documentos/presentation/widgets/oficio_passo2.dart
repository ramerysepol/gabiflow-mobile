import 'package:flutter/material.dart';

import 'folha_documento.dart';

/// Passo 2: cabeçalho (número, destinatário, assunto) e o texto LIMPO,
/// editável. O que o usuário alterar aqui é o que vai para o PDF.
class OficioPasso2 extends StatelessWidget {
  const OficioPasso2({
    super.key,
    required this.rotuloTipo,
    required this.numero,
    required this.destinatario,
    required this.assunto,
    required this.texto,
    required this.habilitado,
    this.titulo,
  });

  final String rotuloTipo, numero, destinatario, assunto;
  final TextEditingController texto;
  final bool habilitado;

  /// Documento avulso permite revisar o título gravado.
  final TextEditingController? titulo;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FolhaDocumento(
          rotuloTipo: rotuloTipo,
          numero: numero,
          destinatario: destinatario,
          assunto: assunto,
          editor: EditorFolha(controller: texto, habilitado: habilitado),
        ),
        if (titulo != null) ...[
          const SizedBox(height: 14),
          TextField(
            controller: titulo,
            enabled: habilitado,
            decoration: const InputDecoration(
              labelText: 'Título',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ],
    );
  }
}
