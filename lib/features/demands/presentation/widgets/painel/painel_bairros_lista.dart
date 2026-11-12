import 'package:flutter/material.dart';

import '../../../data/models/demanda_kpis_model.dart';

/// Bairros com mais demandas (total e abertas).
class PainelBairrosLista extends StatelessWidget {
  const PainelBairrosLista({
    super.key,
    required this.bairros,
    this.limite = 10,
  });

  final List<KpiBairro> bairros;
  final int limite;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final lista = bairros.take(limite).toList();
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bairros',
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            if (lista.isEmpty)
              Text(
                'Sem dados de bairro.',
                style: TextStyle(color: cs.onSurfaceVariant),
              ),
            for (var i = 0; i < lista.length; i++)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  radius: 12,
                  backgroundColor: cs.primaryContainer,
                  child: Text(
                    '${i + 1}',
                    style: TextStyle(
                      fontSize: 11,
                      color: cs.onPrimaryContainer,
                    ),
                  ),
                ),
                title: Text(
                  lista[i].bairro,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Text(
                  '${lista[i].total} (${lista[i].abertas} abertas)',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
