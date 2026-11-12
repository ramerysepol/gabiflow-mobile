import 'package:flutter/material.dart';

import '../../../../core/formatacao/data_hora.dart';
import '../../data/models/detalhe_models.dart';

/// Bolha de mensagem em modo leitura (sem responder, sem baixar midia).
class MensagemBolha extends StatelessWidget {
  const MensagemBolha({super.key, required this.m});
  final MensagemSupervisor m;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final texto = m.conteudo;
    return Align(
      alignment: m.entrada ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        margin: const EdgeInsets.symmetric(vertical: 3, horizontal: 12),
        padding: const EdgeInsets.fromLTRB(10, 7, 10, 5),
        decoration: BoxDecoration(
          color: m.entrada ? cs.surfaceContainerHighest : cs.primaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!m.entrada && m.remetente != null)
              Text(
                m.remetente!,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: cs.primary,
                ),
              ),
            if (texto.isNotEmpty) Text(texto),
            const SizedBox(height: 2),
            Text(
              '${formatarDataHora(m.criadaEm)}${m.erro != null ? ' · falhou' : ''}',
              style: TextStyle(
                fontSize: 10,
                color: m.erro != null ? cs.error : cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
