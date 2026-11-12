// Confirmacao de salvamento do bot: mostra apenas o que vai mudar.
import 'package:flutter/material.dart';

import '../../domain/bot_logica.dart';

Future<bool> confirmarMudancasBot(
  BuildContext context,
  List<MudancaBot> mudancas, {
  required bool trocaChave,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Salvar alterações do bot?'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(
          shrinkWrap: true,
          children: [
            const Text(
              'O bot atende clientes reais. Somente estes campos serão enviados:',
            ),
            const SizedBox(height: 10),
            for (final m in mudancas)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.campo.rotulo,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text('De: ${descreverValorBot(m.campo, m.antes)}'),
                    Text('Para: ${descreverValorBot(m.campo, m.depois)}'),
                  ],
                ),
              ),
            if (trocaChave)
              const Text(
                'Chave de API: será substituída pela nova (o valor não é exibido).',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Voltar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Salvar'),
        ),
      ],
    ),
  );
  return ok == true;
}
