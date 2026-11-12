import 'package:flutter/material.dart';

import '../../domain/json_ler.dart';

/// Estado do editor de proposicao leve (Indicacao, Requerimento, Mocao...).
class ControladorLeve {
  ControladorLeve(Map<String, dynamic> original, this.tipoPadrao)
    : original = copiaProfunda(original),
      titulo = TextEditingController(text: texto(original['titulo']) ?? ''),
      ementa = TextEditingController(text: texto(original['ementa']) ?? ''),
      corpo = TextEditingController(text: texto(original['corpo']) ?? '');

  final Map<String, dynamic> original;
  final String? tipoPadrao;
  final TextEditingController titulo;
  final TextEditingController ementa;
  final TextEditingController corpo;

  void dispose() {
    titulo.dispose();
    ementa.dispose();
    corpo.dispose();
  }

  Map<String, dynamic> montar() => {
    ...original,
    'tipo': texto(original['tipo']) ?? tipoPadrao ?? 'Indicacao',
    'titulo': titulo.text.trim(),
    'ementa': ementa.text.trim(),
    'corpo': corpo.text.trim(),
  };
}

class EditorLeve extends StatelessWidget {
  const EditorLeve({super.key, required this.controlador});
  final ControladorLeve controlador;

  @override
  Widget build(BuildContext context) {
    InputDecoration dec(String r) => InputDecoration(
      labelText: r,
      alignLabelWithHint: true,
      border: const OutlineInputBorder(),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(controller: controlador.titulo, decoration: dec('Título')),
        const SizedBox(height: 12),
        TextField(
          controller: controlador.ementa,
          minLines: 2,
          maxLines: 5,
          decoration: dec('Ementa'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: controlador.corpo,
          minLines: 12,
          maxLines: 40,
          decoration: dec('Corpo do texto'),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            'Separe os parágrafos com uma linha em branco. Linhas iniciadas '
            'com # viram títulos.',
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ),
      ],
    );
  }
}
