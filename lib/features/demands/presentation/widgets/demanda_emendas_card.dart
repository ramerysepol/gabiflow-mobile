import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/emenda_destinacao_model.dart';
import '../../domain/pedido_emenda_logica.dart';
import '../providers/emenda_demanda_providers.dart';

/// "Pedidos de emenda" da demanda. Some sozinho quando não há itens (ou se a
/// consulta falhar, p.ex. sem permissão): é informação acessória.
class DemandaEmendasCard extends ConsumerWidget {
  const DemandaEmendasCard({
    super.key,
    required this.demandaId,
    this.embutido = false,
  });

  final int demandaId;

  /// Dentro de uma seção recolhível: sem título nem espaçamento próprio.
  final bool embutido;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itens = ref.watch(destinacoesDaDemandaProvider(demandaId));
    final lista = itens.valueOrNull ?? const <EmendaDestinacao>[];
    if (lista.isEmpty && !embutido) return const SizedBox.shrink();
    final tt = Theme.of(context).textTheme;
    if (embutido) {
      return Column(children: [for (final d in lista) _Item(d)]);
    }
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Pedidos de emenda (${lista.length})', style: tt.titleSmall),
          const SizedBox(height: 8),
          for (final d in lista) _Item(d),
        ],
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item(this.d);
  final EmendaDestinacao d;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${rotulo(rotuloArea, d.area)} · ${formatarReais(d.valor)}',
                    style: tt.titleSmall,
                  ),
                ),
                Chip(
                  label: Text(rotulo(rotuloStatusDestinacao, d.status)),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            if (d.beneficiario.isNotEmpty)
              Text(
                d.beneficiario,
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            if (d.objeto.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  d.objeto,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: tt.bodySmall,
                ),
              ),
            if (d.emendaTitulo != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Emenda: ${d.emendaTitulo}${d.emendaAno != null ? ' (${d.emendaAno})' : ''}',
                  style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
