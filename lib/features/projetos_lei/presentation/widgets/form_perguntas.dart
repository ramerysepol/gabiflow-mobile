import 'package:flutter/material.dart';

import '../../data/projeto_lei_models.dart';
import 'comuns.dart';

/// Passo 2: respostas as perguntas de esclarecimento (todas obrigatorias,
/// como na web). Devolve `[{pergunta, resposta}]`.
class FormPerguntas extends StatefulWidget {
  const FormPerguntas({
    super.key,
    required this.perguntas,
    required this.aoVoltar,
    required this.aoGerar,
  });
  final List<PerguntaEsclarecimento> perguntas;
  final VoidCallback aoVoltar;
  final ValueChanged<List<Map<String, String>>> aoGerar;

  @override
  State<FormPerguntas> createState() => _State();
}

class _State extends State<FormPerguntas> {
  late final List<TextEditingController> _ctrls = [
    for (final _ in widget.perguntas) TextEditingController(),
  ];
  String? _erro;

  @override
  void dispose() {
    for (final c in _ctrls) {
      c.dispose();
    }
    super.dispose();
  }

  void _enviar() {
    final pendentes = _ctrls.where((c) => c.text.trim().isEmpty).length;
    if (pendentes > 0) {
      setState(
        () => _erro =
            'Responda todas as perguntas ($pendentes pendente${pendentes > 1 ? 's' : ''}).',
      );
      return;
    }
    widget.aoGerar([
      for (var i = 0; i < widget.perguntas.length; i++)
        {
          'pergunta': widget.perguntas[i].pergunta,
          'resposta': _ctrls[i].text.trim(),
        },
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Responda com o máximo de detalhe: quanto melhores as respostas, mais sólido o projeto.',
          style: tt.bodySmall,
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < widget.perguntas.length; i++) ...[
          Text(
            '${i + 1}. ${widget.perguntas[i].pergunta}',
            style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (widget.perguntas[i].contexto != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                widget.perguntas[i].contexto!,
                style: tt.bodySmall?.copyWith(fontStyle: FontStyle.italic),
              ),
            ),
          const SizedBox(height: 6),
          TextField(
            controller: _ctrls[i],
            minLines: 2,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: widget.perguntas[i].sugestao ?? 'Sua resposta...',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (_erro != null) ...[BannerErro(_erro!), const SizedBox(height: 12)],
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: widget.aoVoltar,
                icon: const Icon(Icons.arrow_back),
                label: const Text('Voltar'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                onPressed: _enviar,
                icon: const Icon(Icons.auto_awesome),
                label: const Text('Gerar projeto'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
