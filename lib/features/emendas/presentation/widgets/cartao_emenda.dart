import 'package:flutter/material.dart';

import '../../../../core/formatacao/moeda.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/models/envelope_modelos.dart';
import '../../domain/emendas_vocabulario.dart';
import '../../domain/envelope_logica.dart';
import '../../domain/formatacao_emendas.dart';
import 'emendas_comuns.dart';

const _coresStatusEmenda = <String, int>{
  'planejada': 0xFF94A3B8,
  'em_indicacao': 0xFF0EA5E9,
  'indicada': 0xFF8B5CF6,
  'concluida': 0xFF10B981,
  'cancelada': 0xFFF43F5E,
};

const rotuloStatusEmenda = {
  'planejada': 'Planejada',
  'em_indicacao': 'Em indicação',
  'indicada': 'Indicada',
  'concluida': 'Concluída',
  'cancelada': 'Cancelada',
};

/// Chips de esfera, tipo e status do envelope.
class ChipsEmenda extends StatelessWidget {
  const ChipsEmenda(this.e, {super.key});
  final EmendaResumo e;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 4,
    children: [
      PilulaEmenda(
        texto: rotulo(rotuloEsfera, e.esfera),
        cor: const Color(0xFF475569),
      ),
      PilulaEmenda(
        texto: rotulo(rotuloTipoEmenda, e.tipo),
        cor: const Color(0xFF7C3AED),
      ),
      PilulaEmenda(
        texto: rotulo(rotuloStatusEmenda, e.status),
        cor: Color(_coresStatusEmenda[e.status] ?? 0xFF94A3B8),
      ),
    ],
  );
}

/// Cartão do envelope na lista: título, chips, valor, saldo e barra.
class CartaoEmenda extends StatelessWidget {
  const CartaoEmenda({super.key, required this.e, required this.aoTocar});

  final EmendaResumo e;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final t = e.totais;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: aoTocar,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      e.titulo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: tt.titleSmall,
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              Text(
                '${subtituloEmenda(e)} · ${tempoRelativo(e.atualizadaEm)}',
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 8),
              ChipsEmenda(e),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatarMoedaCompacta(e.valorTotal),
                    style: tt.titleMedium,
                  ),
                  const Spacer(),
                  Text(
                    'Saldo ${formatarMoedaCompacta(t.saldo)}',
                    style: tt.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: saldoNegativo(t) ? cs.error : cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              BarraExecucao(
                total: e.valorTotal,
                segmentos: segmentosEnvelope(t),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
