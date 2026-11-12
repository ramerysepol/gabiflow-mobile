import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/destinacao_modelos.dart';
import 'cartao_destinacao.dart';
import 'emendas_comuns.dart';

/// Destinações do envelope; tocar abre a destinação.
class EmendaDestinacoesCard extends StatelessWidget {
  const EmendaDestinacoesCard({
    super.key,
    required this.emendaId,
    required this.destinacoes,
    required this.podeCriar,
  });

  final int emendaId;
  final List<DestinacaoResumo> destinacoes;
  final bool podeCriar;

  @override
  Widget build(BuildContext context) {
    return CartaoSecao(
      titulo: 'Destinações (${destinacoes.length})',
      icone: Icons.volunteer_activism_outlined,
      acao: podeCriar
          ? TextButton.icon(
              onPressed: () => context.push(
                '/home/emendas/destinacoes/nova?emendaId=$emendaId',
              ),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Nova destinação'),
            )
          : null,
      child: destinacoes.isEmpty
          ? const VazioCartao(
              'Nenhuma destinação ainda. Cada indicação concreta (beneficiário, objeto, valor) nasce aqui.',
            )
          : Column(
              children: [
                for (final d in destinacoes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: CartaoDestinacao(
                      d: d,
                      aoTocar: () =>
                          context.push('/home/emendas/destinacoes/${d.id}'),
                    ),
                  ),
              ],
            ),
    );
  }
}
