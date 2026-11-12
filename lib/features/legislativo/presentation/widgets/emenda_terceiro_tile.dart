import 'package:flutter/material.dart';

import '../../data/models/alerta_painel_model.dart';
import '../../domain/formatos.dart';
import '../../domain/vocabulario.dart';
import 'chips_legislativo.dart';

/// Uma emenda do Portal da Transparencia destinada a base.
class EmendaTerceiroTile extends StatelessWidget {
  const EmendaTerceiroTile({super.key, required this.emenda});
  final EmendaTerceiro emenda;

  @override
  Widget build(BuildContext context) {
    final e = emenda;
    final tema = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final area = [e.funcao, e.subfuncao].whereType<String>().join(' · ');
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    nomeProprio(e.autor),
                    style: tema.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  reaisCurto(e.valorEmpenhado),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              [
                if (e.localidade != null) e.localidade!,
                if (area.isNotEmpty) area,
              ].join(' · '),
              style: tema.bodySmall,
            ),
            const SizedBox(height: 4),
            Text(
              [
                if (e.identificacao.isNotEmpty) e.identificacao,
                if (e.codigoEmenda != null) e.codigoEmenda!,
                'pago ${reaisCurto(e.valorPago)}',
              ].join(' · '),
              style: tema.labelSmall?.copyWith(color: cs.onSurfaceVariant),
            ),
            if (e.eDoParlamentar || e.monitoradoId != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: e.eDoParlamentar
                    ? const ChipLegislativo('Do parlamentar', Tom.sucesso)
                    : const ChipLegislativo('Monitorado', Tom.violeta),
              ),
          ],
        ),
      ),
    );
  }
}
