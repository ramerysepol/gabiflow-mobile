import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/formatacao/moeda.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/models/destinacao_modelos.dart';
import '../../domain/emendas_vocabulario.dart';
import '../../domain/formatacao_emendas.dart';
import 'emendas_comuns.dart';

/// Objeto, beneficiário, valor e barra empenhado/liquidado/pago.
class DetalheCabecalho extends StatelessWidget {
  const DetalheCabecalho({super.key, required this.d});

  final DestinacaoResumo d;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final mutado = tt.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    final local = [d.municipioUf, d.bairro].whereType<String>().join(' · ');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(AppRadius.cardLarge),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ChipStatusEmenda(d.status),
              ChipAreaEmenda(d.area),
              PilulaEmenda(
                texto: '${rotulo(rotuloEsfera, d.emendaEsfera)} ${d.emendaAno}',
                cor: cs.primary,
              ),
              PilulaEmenda(
                texto: rotulo(rotuloOrigem, d.origem),
                cor: const Color(0xFF64748B),
              ),
              if (d.publica)
                const PilulaEmenda(
                  texto: 'Pública',
                  cor: Color(0xFF059669),
                  icone: Icons.public,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            d.objeto,
            style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.apartment_outlined, size: 16),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${d.beneficiarioNome} (${rotulo(rotuloBeneficiario, d.beneficiarioTipo)}${d.beneficiarioCnpj != null ? ' · ${d.beneficiarioCnpj}' : ''})',
                  style: tt.bodySmall,
                ),
              ),
            ],
          ),
          if (local.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  const Icon(Icons.place_outlined, size: 16),
                  const SizedBox(width: 6),
                  Expanded(child: Text(local, style: tt.bodySmall)),
                ],
              ),
            ),
          InkWell(
            // Abre o envelope (emenda) de onde sai o recurso.
            onTap: () => context.push('/home/emendas/emendas/${d.emendaId}'),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Emenda: ${d.emendaTitulo}',
                      style: mutado?.copyWith(color: cs.primary),
                    ),
                  ),
                  Icon(Icons.open_in_new, size: 14, color: cs.primary),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            formatarMoeda(d.valor),
            style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          Text('valor da destinação', style: mutado),
          const SizedBox(height: 12),
          BarraExecucao(
            total: d.valor,
            segmentos: segmentosExecucao(
              empenhado: d.valorEmpenhado,
              liquidado: d.valorLiquidado,
              pago: d.valorPago,
            ),
          ),
        ],
      ),
    );
  }
}
