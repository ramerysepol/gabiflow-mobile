import 'package:flutter/material.dart';

import '../../../data/models/demanda_kpis_model.dart';

/// Lista com barras: atrasadas (vermelho) sobre o total de abertas, por grupo.
class PainelAtrasadasLista extends StatelessWidget {
  const PainelAtrasadasLista({
    super.key,
    required this.titulo,
    required this.grupos,
    this.limite = 8,
  });

  final String titulo;
  final List<KpiGrupo> grupos;
  final int limite;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final lista = grupos.where((g) => g.abertas > 0).take(limite).toList();
    final maximo = lista.fold<int>(1, (m, g) => g.abertas > m ? g.abertas : m);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            if (lista.isEmpty)
              Text(
                'Nada em aberto.',
                style: TextStyle(color: cs.onSurfaceVariant),
              ),
            for (final g in lista)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            g.nome,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '${g.atrasadas} atras. / ${g.abertas} abertas',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: g.atrasadas > 0
                                    ? cs.error
                                    : cs.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: Stack(
                        children: [
                          LinearProgressIndicator(
                            value: g.abertas / maximo,
                            minHeight: 8,
                            backgroundColor: cs.surfaceContainerHighest,
                            color: cs.primary.withValues(alpha: 0.35),
                          ),
                          LinearProgressIndicator(
                            value: g.atrasadas / maximo,
                            minHeight: 8,
                            backgroundColor: Colors.transparent,
                            color: cs.error,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
