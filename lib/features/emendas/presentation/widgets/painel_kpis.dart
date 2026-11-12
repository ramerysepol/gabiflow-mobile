import 'package:flutter/material.dart';

import '../../../../core/formatacao/moeda.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/models/painel_modelos.dart';
import '../../domain/formatacao_emendas.dart';

/// Cinco indicadores: Total, Destinado, Empenhado, Pago e Saldo.
class PainelKpis extends StatelessWidget {
  const PainelKpis({super.key, required this.kpis});

  final KpisEmendas kpis;

  @override
  Widget build(BuildContext context) {
    final t = kpis.valorTotal;
    final itens = [
      _Kpi(
        'Total',
        kpis.valorTotal,
        Icons.account_balance_wallet_outlined,
        const Color(0xFF0284C7),
        '${kpis.qtdEmendas} emenda${kpis.qtdEmendas == 1 ? '' : 's'}',
      ),
      _Kpi(
        'Destinado',
        kpis.destinado,
        Icons.volunteer_activism_outlined,
        const Color(0xFF2563EB),
        '${kpis.qtdDestinacoes} destinaç${kpis.qtdDestinacoes == 1 ? 'ão' : 'ões'} · ${percentual(kpis.destinado, t)}%',
      ),
      _Kpi(
        'Empenhado',
        kpis.empenhado,
        Icons.request_quote_outlined,
        const Color(0xFF8B5CF6),
        '${percentual(kpis.empenhado, t)}% do total',
      ),
      _Kpi(
        'Pago',
        kpis.pago,
        Icons.check_circle_outline,
        const Color(0xFFD97706),
        '${percentual(kpis.pago, t)}% do total',
      ),
      _Kpi(
        'Saldo',
        kpis.saldo,
        Icons.savings_outlined,
        const Color(0xFF059669),
        'ainda sem destinação',
        alerta: kpis.saldo < 0,
      ),
    ];
    return LayoutBuilder(
      builder: (_, c) {
        final largura = (c.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final k in itens) SizedBox(width: largura, child: _Cartao(k)),
          ],
        );
      },
    );
  }
}

class _Kpi {
  final String rotulo;
  final double valor;
  final IconData icone;
  final Color cor;
  final String sub;
  final bool alerta;
  const _Kpi(
    this.rotulo,
    this.valor,
    this.icone,
    this.cor,
    this.sub, {
    this.alerta = false,
  });
}

class _Cartao extends StatelessWidget {
  const _Cartao(this.k);
  final _Kpi k;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: k.alerta ? cs.error.withValues(alpha: 0.5) : cs.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  k.rotulo,
                  style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: k.cor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(k.icone, size: 16, color: k.cor),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatarMoedaCompacta(k.valor),
              style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          Text(
            k.sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
