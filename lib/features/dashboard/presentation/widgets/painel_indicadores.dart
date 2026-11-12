import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../domain/painel_modelos.dart';

/// Indicadores do topo: contagens da web (`panel.stats`) e saldo da verba.
class PainelIndicadores extends StatelessWidget {
  const PainelIndicadores({super.key, this.stats, this.verba});

  final PainelStats? stats;
  final PainelVerba? verba;

  @override
  Widget build(BuildContext context) {
    final cards = <Widget>[
      if (stats != null) ...[
        _Indicador(
          rotulo: 'Munícipes ativos',
          valor: '${stats!.municipesAtivos}',
          icone: Icons.people_rounded,
          cor: const Color(0xFF1976D2),
        ),
        _Indicador(
          rotulo: 'Demandas abertas',
          valor: '${stats!.demandasAbertas}',
          icone: Icons.inbox_rounded,
          cor: const Color(0xFFEF6C00),
        ),
        _Indicador(
          rotulo: 'Agenda da semana',
          valor: '${stats!.eventosSemana}',
          icone: Icons.calendar_month_rounded,
          cor: const Color(0xFF00897B),
        ),
      ],
      if (verba != null)
        _Indicador(
          rotulo: verba!.titulo,
          valor: verba!.valor,
          detalhe: verba!.variacao,
          icone: Icons.account_balance_wallet_rounded,
          cor: verba!.negativo
              ? const Color(0xFFD32F2F)
              : const Color(0xFF2E7D32),
          valorNegativo: verba!.negativo,
          onTap: () => context.push('/home/financeiro'),
        ),
    ];
    if (cards.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        mainAxisSpacing: AppSpacing.sm,
        crossAxisSpacing: AppSpacing.sm,
        childAspectRatio: 1.7,
        children: cards,
      ),
    );
  }
}

class _Indicador extends StatelessWidget {
  const _Indicador({
    required this.rotulo,
    required this.valor,
    required this.icone,
    required this.cor,
    this.detalhe,
    this.valorNegativo = false,
    this.onTap,
  });

  final String rotulo, valor;
  final String? detalhe;
  final IconData icone;
  final Color cor;
  final bool valorNegativo;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cor.withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icone, size: 16, color: cor),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      rotulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  valor,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: valorNegativo ? cor : null,
                  ),
                ),
              ),
              if (detalhe != null && detalhe!.isNotEmpty)
                Text(
                  detalhe!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: cor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
