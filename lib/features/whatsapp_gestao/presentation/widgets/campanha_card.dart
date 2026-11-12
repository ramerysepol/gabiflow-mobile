import 'package:flutter/material.dart';

import '../../../../core/formatacao/data_hora.dart';
import '../../data/models/campanha_models.dart';
import '../../domain/formatacao_gestao.dart';
import 'campanha_chips.dart';

/// Linha da lista de campanhas: nome, status, funil e taxas.
class CampanhaCard extends StatelessWidget {
  const CampanhaCard({super.key, required this.campanha, required this.onTap});
  final Campanha campanha;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = campanha;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final data = c.status == 'agendada' ? c.agendadaPara : c.criadaEm;
    final quando = data == null
        ? ''
        : '${c.status == 'agendada' ? 'Disparo em ' : ''}${formatarDataHora(data)}';
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      c.nome,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: tt.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SeloStatus.campanha(c.status, cs),
                ],
              ),
              if (quando.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  quando,
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  _Numero('Destinat.', c.totalDestinatarios),
                  _Numero('Enviados', c.totalEnviados),
                  _Numero('Entregues', c.totalEntregues),
                  _Numero('Lidos', c.totalLidos),
                  _Numero('Erros', c.totalErros, alerta: c.totalErros > 0),
                ],
              ),
              if (c.totalEnviados > 0) ...[
                const SizedBox(height: 8),
                Text(
                  'Entrega ${percentual(c.taxaEntrega)} · Leitura ${percentual(c.taxaLeitura)}',
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Numero extends StatelessWidget {
  const _Numero(this.rotulo, this.valor, {this.alerta = false});
  final String rotulo;
  final int valor;
  final bool alerta;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: Column(
        children: [
          Text(
            inteiroPtBr(valor),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: alerta ? cs.error : null,
            ),
          ),
          Text(
            rotulo,
            maxLines: 1,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
