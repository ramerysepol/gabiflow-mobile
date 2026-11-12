import 'package:flutter/material.dart';

import '../../../../core/formatacao/moeda.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/models/destinacao_modelos.dart';
import '../../domain/emendas_vocabulario.dart';
import 'emendas_comuns.dart';

/// Cartão de uma destinação (Lista e Kanban).
class CartaoDestinacao extends StatelessWidget {
  const CartaoDestinacao({
    super.key,
    required this.d,
    required this.aoTocar,
    this.aoMover,
    this.mostrarStatus = true,
  });

  final DestinacaoResumo d;
  final VoidCallback aoTocar;

  /// Quando informado, mostra o botão "mover" (mudar status).
  final VoidCallback? aoMover;
  final bool mostrarStatus;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final mutado = tt.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    final local = [d.municipioUf, d.bairro].whereType<String>().join(' · ');
    return Material(
      color: cs.surface,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: aoTocar,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: cs.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    '${rotulo(rotuloEsfera, d.emendaEsfera)} ${d.emendaAno}',
                    style: mutado,
                  ),
                  if (d.publica) ...[
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.public,
                      size: 14,
                      color: Color(0xFF059669),
                    ),
                  ],
                  const Spacer(),
                  ChipAreaEmenda(d.area),
                  if (aoMover != null)
                    SizedBox(
                      width: 32,
                      height: 24,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        iconSize: 18,
                        tooltip: 'Mudar status',
                        onPressed: aoMover,
                        icon: const Icon(Icons.swap_horiz),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                d.objeto,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                d.beneficiarioNome,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: mutado,
              ),
              if (local.isNotEmpty)
                Text(
                  local,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: mutado,
                ),
              if (d.solicitante != null)
                Text(
                  'pediu: ${d.solicitante!.nome}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: mutado,
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    formatarMoedaCompacta(d.valor),
                    style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  if (d.valorPago > 0)
                    Text(
                      '  ·  pago ${formatarMoedaCompacta(d.valorPago)}',
                      style: mutado,
                    ),
                  const Spacer(),
                  if (mostrarStatus) ChipStatusEmenda(d.status),
                ],
              ),
              if (d.responsavel != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('Resp.: ${d.responsavel!.nome}', style: mutado),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
