import 'package:flutter/material.dart';

import '../../../../core/formatacao/moeda.dart';
import '../../data/models/fornecedor_models.dart';
import '../../domain/formatos.dart';
import '../../domain/vocabulario.dart';
import 'fin_chip.dart';
import 'fin_cores.dart';
import 'fin_estados.dart';

enum AcaoFornecedor { editar, alternarAtivo, excluir }

/// Linha da lista de fornecedores: nome, documento, local, total em 12 meses.
class FornecedorItem extends StatelessWidget {
  const FornecedorItem({
    super.key,
    required this.fornecedor,
    required this.onTap,
    required this.onAcao,
    required this.podeEditar,
    required this.podeExcluir,
  });

  final Fornecedor fornecedor;
  final VoidCallback onTap;
  final ValueChanged<AcaoFornecedor> onAcao;
  final bool podeEditar;
  final bool podeExcluir;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final f = fornecedor;
    final detalhes = [
      if (f.documento != null) formatarDocumento(f.documento),
      labelTipoFornecedor[f.tipo] ?? f.tipo,
      if (f.local.isNotEmpty) f.local,
    ].join(' · ');
    return Opacity(
      opacity: f.ativo ? 1 : 0.6,
      child: FinCartao(
        onTap: onTap,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          f.nome,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: tt.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (!f.ativo) ...[
                        const SizedBox(width: 6),
                        const FinChip('Inativo', corNeutra),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detalhes,
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  if (f.email != null)
                    Text(
                      f.email!,
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('12 meses', style: tt.labelSmall),
                Text(
                  formatarMoedaCompacta(f.totalLancado12m),
                  style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            if (podeEditar || podeExcluir)
              PopupMenuButton<AcaoFornecedor>(
                tooltip: 'Ações',
                onSelected: onAcao,
                itemBuilder: (_) => [
                  if (podeEditar)
                    const PopupMenuItem(
                      value: AcaoFornecedor.editar,
                      child: Text('Editar'),
                    ),
                  if (podeEditar)
                    PopupMenuItem(
                      value: AcaoFornecedor.alternarAtivo,
                      child: Text(f.ativo ? 'Desativar' : 'Ativar'),
                    ),
                  if (podeExcluir)
                    const PopupMenuItem(
                      value: AcaoFornecedor.excluir,
                      child: Text('Excluir'),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
