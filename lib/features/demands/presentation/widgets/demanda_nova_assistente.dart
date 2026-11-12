import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';

/// Caixa do Assistente: cola o texto e a IA preenche o formulário.
class DemandaNovaAssistente extends StatelessWidget {
  const DemandaNovaAssistente({
    super.key,
    required this.texto,
    required this.gerando,
    required this.aoPreencher,
    this.comConversa = false,
  });

  final TextEditingController texto;
  final bool gerando;
  final VoidCallback aoPreencher;
  final bool comConversa;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.primaryContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: cs.primary.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, size: 18, color: cs.primary),
              const SizedBox(width: 8),
              Text('Assistente', style: tt.titleSmall),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: texto,
            minLines: 4,
            maxLines: 8,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: comConversa
                  ? 'Cole a mensagem ou deixe vazio para usar a conversa do WhatsApp'
                  : 'Cole a mensagem ou descreva o pedido do munícipe',
              filled: true,
              fillColor: cs.surface,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: gerando ? null : aoPreencher,
              icon: gerando
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome_rounded, size: 18),
              label: Text(gerando ? 'Analisando...' : 'Preencher com IA'),
            ),
          ),
        ],
      ),
    );
  }
}
