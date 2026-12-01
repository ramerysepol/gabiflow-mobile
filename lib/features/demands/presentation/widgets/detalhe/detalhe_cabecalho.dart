import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../../core/theme/design_tokens.dart';
import '../../../data/models/demanda_model.dart';
import '../../../data/models/demanda_vocab.dart';
import '../../../domain/detalhe_logica.dart';
import '../demanda_chips.dart';

/// Cartão de cabeçalho: chips de status/prioridade/saúde, prazo, munícipe com
/// botão de conversa e a linha pequena "Protocolo … · Responsável …".
class DetalheCabecalho extends StatelessWidget {
  const DetalheCabecalho({super.key, required this.demanda});
  final DemandaDetalhe demanda;

  Future<void> _conversa(BuildContext context) async {
    final m = demanda.municipe;
    final conv = demanda.conversationId;
    if (conv != null) {
      final q = <String, String>{
        if (m != null) 'nome': m.nome,
        if ((m?.telefone ?? '').isNotEmpty) 'tel': m!.telefone!,
      };
      context.push(
        Uri(
          path: '/home/atendimento/chat/$conv',
          queryParameters: q.isEmpty ? null : q,
        ).toString(),
      );
      return;
    }
    var digitos = (m?.telefone ?? '').replaceAll(RegExp(r'\D'), '');
    if (digitos.isEmpty) return;
    if (digitos.length <= 11) digitos = '55$digitos';
    await launchUrl(
      Uri.parse('https://wa.me/$digitos'),
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final d = demanda;
    final m = d.municipe;
    final temTel = (m?.telefone ?? '').trim().isNotEmpty;
    final acento = d.ehSaude ? DemandaVocab.corSaude(context) : null;
    final local = d.bairro ?? m?.bairro;

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.cardLarge),
        side: BorderSide(
          color: acento?.withValues(alpha: 0.5) ?? cs.outlineVariant,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      DemandaStatusChip(d.status),
                      DemandaPrioridadeChip(d.prioridade),
                      if (d.ehSaude) const DemandaSaudeChip(),
                    ],
                  ),
                ),
                if (semaforoPrazo(context, d) != null) ...[
                  const SizedBox(width: 8),
                  Flexible(child: DemandaPrazoLabel(d, grande: true)),
                ],
              ],
            ),
            if (m != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: cs.primaryContainer,
                    child: Text(
                      m.nome.isEmpty ? '?' : m.nome[0].toUpperCase(),
                      style: TextStyle(color: cs.onPrimaryContainer),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.nome,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tt.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if ((local ?? '').isNotEmpty)
                          Text(
                            local!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: tt.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (temTel || d.conversationId != null)
                    IconButton.filledTonal(
                      tooltip: 'Abrir conversa no WhatsApp',
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      icon: const Icon(Icons.chat_rounded),
                      onPressed: () => _conversa(context),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Text(
              linhaProtocolo(d),
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
