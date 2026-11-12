import 'package:flutter/material.dart';

import '../../data/models/monitorado_model.dart';
import '../../domain/formatos.dart';
import '../../domain/monitorados_logica.dart';
import 'chips_legislativo.dart';
import '../../domain/vocabulario.dart';
import 'estados_legislativo.dart';

/// Soma por autor (respeita os filtros) com barra proporcional ao maior; tocar
/// no autor filtra a lista por ele.
class TotaisPorAutorCard extends StatelessWidget {
  const TotaisPorAutorCard({
    super.key,
    required this.totais,
    required this.onEscolher,
  });
  final List<TotalPorAutor> totais;
  final ValueChanged<String> onEscolher;

  @override
  Widget build(BuildContext context) {
    final maior = totais.fold<double>(
      0,
      (m, t) => t.valorEmpenhado > m ? t.valorEmpenhado : m,
    );
    final tema = Theme.of(context).textTheme;
    return SecaoCartao(
      titulo: 'Por autor',
      icone: Icons.groups_2_outlined,
      child: totais.isEmpty
          ? Text('Sem dados para somar.', style: tema.bodySmall)
          : Column(
              children: [
                for (final t in totais)
                  InkWell(
                    onTap: () => onEscolher(t.nomeAutor),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  nomeProprio(t.nomeAutor),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: t.eDoParlamentar
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: t.eDoParlamentar
                                        ? corDoTom(context, Tom.sucesso)
                                        : null,
                                  ),
                                ),
                              ),
                              Text(
                                '${reaisCurto(t.valorEmpenhado)} · ${t.quantidade}',
                                style: tema.labelMedium,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              minHeight: 6,
                              value: proporcaoAutor(t.valorEmpenhado, maior),
                              color: corDoTom(
                                context,
                                t.eDoParlamentar ? Tom.sucesso : Tom.violeta,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
