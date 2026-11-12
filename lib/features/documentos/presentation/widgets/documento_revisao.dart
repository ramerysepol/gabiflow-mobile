import 'package:flutter/material.dart';

/// Passo 2: título e texto gerado, editáveis antes de salvar.
class DocumentoRevisao extends StatelessWidget {
  const DocumentoRevisao({
    super.key,
    required this.titulo,
    required this.texto,
    this.numero,
  });
  final TextEditingController titulo, texto;
  final String? numero;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (numero != null && numero!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Documento nº $numero',
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
        TextField(
          controller: titulo,
          decoration: const InputDecoration(labelText: 'Título'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: texto,
          minLines: 12,
          maxLines: null,
          keyboardType: TextInputType.multiline,
          decoration: const InputDecoration(
            labelText: 'Texto do documento',
            alignLabelWithHint: true,
            helperText: 'Revise e ajuste o texto antes de salvar.',
          ),
        ),
      ],
    );
  }
}
