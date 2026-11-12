import 'package:flutter/material.dart';

import '../../data/models/demanda_vocab.dart';

typedef KanbanAviso = ({bool avisar, String mensagem});

/// Pergunta se o munícipe deve ser avisado pelo WhatsApp, com a prévia
/// editável. Devolve null se o usuário cancelar o movimento.
Future<KanbanAviso?> mostrarAvisoMunicipe(
  BuildContext context, {
  required String status,
  required String nomeMunicipe,
  required String previa,
}) {
  return showDialog<KanbanAviso>(
    context: context,
    builder: (_) => _AvisoDialog(
      status: status,
      nomeMunicipe: nomeMunicipe,
      previa: previa,
    ),
  );
}

class _AvisoDialog extends StatefulWidget {
  const _AvisoDialog({
    required this.status,
    required this.nomeMunicipe,
    required this.previa,
  });

  final String status;
  final String nomeMunicipe;
  final String previa;

  @override
  State<_AvisoDialog> createState() => _AvisoDialogState();
}

class _AvisoDialogState extends State<_AvisoDialog> {
  late final _ctl = TextEditingController(text: widget.previa);

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vazio = _ctl.text.trim().isEmpty;
    return AlertDialog(
      title: const Text('Avisar munícipe pelo WhatsApp?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Mover para "${DemandaVocab.status(widget.status)}". '
              'Mensagem para ${widget.nomeMunicipe}:',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _ctl,
              minLines: 3,
              maxLines: 8,
              maxLength: 4000,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Mensagem',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () =>
              Navigator.pop(context, (avisar: false, mensagem: '')),
          child: const Text('Só mover'),
        ),
        FilledButton(
          onPressed: vazio
              ? null
              : () => Navigator.pop(context, (
                  avisar: true,
                  mensagem: _ctl.text.trim(),
                )),
          child: const Text('Mover e avisar'),
        ),
      ],
    );
  }
}
