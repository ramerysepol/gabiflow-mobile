import 'package:flutter/material.dart';

import 'blocos_texto.dart';

/// Cores da "página": sempre clara, também no tema escuro.
const Color _papel = Color(0xFFFFFFFF);
const Color _tinta = Color(0xFF1F1F23);

/// Estilo do corpo, igual na leitura e na edição.
TextStyle estiloCorpoFolha() => const TextStyle(
  fontSize: 15.5,
  height: 1.5,
  color: _tinta,
  fontFamilyFallback: ['Times New Roman', 'serif'],
);

/// Folha de documento: cabeçalho (tipo/número, destinatário, assunto) e
/// corpo justificado. Na leitura passe [texto]; na edição, [editor].
class FolhaDocumento extends StatelessWidget {
  const FolhaDocumento({
    super.key,
    required this.rotuloTipo,
    this.numero = '',
    this.destinatario = '',
    this.assunto = '',
    this.texto,
    this.editor,
  });

  final String rotuloTipo, numero, destinatario, assunto;
  final String? texto;
  final Widget? editor;

  @override
  Widget build(BuildContext context) {
    final base = estiloCorpoFolha();
    final cabecalho = numero.trim().isEmpty
        ? rotuloTipo.toUpperCase()
        : '${rotuloTipo.toUpperCase()} Nº ${numero.trim()}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 26),
          decoration: BoxDecoration(
            color: _papel,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: const Color(0x1F000000)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x26000000),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: DefaultTextStyle(
            style: base,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  cabecalho,
                  textAlign: TextAlign.center,
                  style: base.copyWith(fontWeight: FontWeight.w700),
                ),
                if (destinatario.trim().isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(destinatario.trim(), textAlign: TextAlign.left),
                ],
                if (assunto.trim().isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    'Assunto: ${assunto.trim()}',
                    style: base.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
                const SizedBox(height: 18),
                if (editor != null) editor! else CorpoFolha(texto: texto ?? ''),
              ],
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Text(
            'Cabeçalho completo, data e assinatura saem no PDF.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12),
          ),
        ),
      ],
    );
  }
}

/// Corpo em leitura: parágrafos justificados com recuo de primeira linha e
/// itens de lista com recuo pendente.
class CorpoFolha extends StatelessWidget {
  const CorpoFolha({super.key, required this.texto});
  final String texto;

  @override
  Widget build(BuildContext context) {
    final base = estiloCorpoFolha();
    final blocos = separarBlocos(texto);
    if (blocos.isEmpty) {
      return Text('Sem conteúdo.', style: base);
    }
    return SelectionArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final b in blocos)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: switch (b.tipo) {
                TipoBloco.item => Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(width: 18),
                    Text('•  ', style: base),
                    Expanded(
                      child: Text(
                        b.texto,
                        textAlign: TextAlign.justify,
                        style: base,
                      ),
                    ),
                  ],
                ),
                TipoBloco.curto => Text(
                  b.texto,
                  textAlign: TextAlign.left,
                  style: base,
                ),
                TipoBloco.paragrafo => Text(
                  '  ${b.texto}',
                  textAlign: TextAlign.justify,
                  style: base,
                ),
              },
            ),
        ],
      ),
    );
  }
}

/// Campo de edição sem moldura, com a mesma tipografia da leitura.
class EditorFolha extends StatelessWidget {
  const EditorFolha({
    super.key,
    required this.controller,
    this.habilitado = true,
    this.minLinhas = 12,
  });

  final TextEditingController controller;
  final bool habilitado;
  final int minLinhas;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: habilitado,
      minLines: minLinhas,
      maxLines: null,
      keyboardType: TextInputType.multiline,
      textCapitalization: TextCapitalization.sentences,
      textAlign: TextAlign.justify,
      style: estiloCorpoFolha(),
      cursorColor: const Color(0xFF2563EB),
      decoration: const InputDecoration(
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
        filled: false,
        isCollapsed: true,
        hintText: 'Texto do documento',
      ),
    );
  }
}
