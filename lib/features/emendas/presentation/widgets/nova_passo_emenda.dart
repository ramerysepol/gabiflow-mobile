import 'package:flutter/material.dart';

import '../../../../core/formatacao/moeda.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/models/painel_modelos.dart';
import '../../domain/emendas_vocabulario.dart';
import '../../domain/formatacao_emendas.dart';

/// Passo 1: escolha do envelope (emenda) com o saldo visível, ou criação de um
/// novo envelope ali mesmo ([aoCriar], como na web).
class NovaPassoEmenda extends StatelessWidget {
  const NovaPassoEmenda({
    super.key,
    required this.emendas,
    required this.escolhida,
    required this.aoEscolher,
    this.aoCriar,
    this.erro,
  });

  final List<EmendaAbertaEnvelope> emendas;
  final int? escolhida;
  final ValueChanged<int> aoEscolher;

  /// Abre o cadastro de nova emenda; nulo esconde o botão (sem permissão).
  final VoidCallback? aoCriar;
  final String? erro;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('De qual emenda sai o recurso?', style: tt.titleSmall),
        Text(
          'Só envelopes abertos; o saldo mostra quanto ainda não foi destinado.',
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        if (emendas.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: cs.outlineVariant),
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
            child: const Text(
              'Nenhuma emenda aberta. Cadastre o envelope do ano para começar.',
            ),
          )
        else
          for (final e in emendas)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _CartaoEmenda(
                e: e,
                ativo: escolhida == e.id,
                aoTocar: () => aoEscolher(e.id),
              ),
            ),
        if (aoCriar != null)
          OutlinedButton.icon(
            onPressed: aoCriar,
            icon: const Icon(Icons.add),
            label: const Text('Criar nova emenda'),
          ),
        if (erro != null)
          Text(erro!, style: tt.bodySmall?.copyWith(color: cs.error)),
      ],
    );
  }
}

class _CartaoEmenda extends StatelessWidget {
  const _CartaoEmenda({
    required this.e,
    required this.ativo,
    required this.aoTocar,
  });

  final EmendaAbertaEnvelope e;
  final bool ativo;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final usado = e.valorTotal - e.saldo;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.card),
      onTap: aoTocar,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(
            color: ativo ? cs.primary : cs.outlineVariant,
            width: ativo ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              e.titulo,
              style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            Text(
              '${e.ano} · ${rotulo(rotuloEsfera, e.esfera)} · ${rotulo(rotuloTipoEmenda, e.tipo)}',
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.full),
              child: LinearProgressIndicator(
                value: percentual(usado, e.valorTotal) / 100,
                minHeight: 6,
                backgroundColor: cs.surfaceContainerHighest,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  'Total ${formatarMoedaCompacta(e.valorTotal)}',
                  style: tt.bodySmall,
                ),
                const Spacer(),
                Text(
                  'Saldo ${formatarMoedaCompacta(e.saldo)}',
                  style: tt.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: e.saldo <= 0 ? cs.error : const Color(0xFF047857),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
