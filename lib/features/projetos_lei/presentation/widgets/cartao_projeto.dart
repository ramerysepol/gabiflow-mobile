import 'package:flutter/material.dart';

import '../../../../core/formatacao/data_hora.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/projeto_lei_models.dart';
import '../../domain/tipo_proposicao.dart';
import 'comuns.dart';

/// Cartao de um projeto na lista.
class CartaoProjeto extends StatelessWidget {
  const CartaoProjeto({
    super.key,
    required this.p,
    required this.aoTocar,
    this.aoExcluir,
  });
  final ProjetoLeiResumo p;
  final VoidCallback aoTocar;
  final VoidCallback? aoExcluir;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final st = statusDe(p.status);
    final rec = recomendacaoDe(p.recomendacao);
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      p.tema,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: tt.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (rec != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Tooltip(
                        message: rec.rotulo,
                        child: Icon(
                          rec.tom == TomVisual.sucesso
                              ? Icons.check_circle_outline
                              : rec.tom == TomVisual.perigo
                              ? Icons.cancel_outlined
                              : Icons.warning_amber_rounded,
                          size: 20,
                          color: coresDoTom(context, rec.tom).fg,
                        ),
                      ),
                    ),
                  if (aoExcluir != null)
                    SizedBox(
                      width: 32,
                      height: 24,
                      child: PopupMenuButton<String>(
                        padding: EdgeInsets.zero,
                        icon: const Icon(Icons.more_vert, size: 20),
                        onSelected: (_) => aoExcluir!(),
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'excluir',
                            child: Text('Excluir'),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              if (p.ementa.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  p.ementa,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  PilulaTom(
                    rotuloTipoProposicao(p.tipoProposicao),
                    TomVisual.destaque,
                  ),
                  if (p.numero != null)
                    PilulaTom('Nº ${p.numero}', TomVisual.neutro),
                  PilulaTom(st.rotulo, st.tom),
                  Text(
                    '${p.esfera.toUpperCase()}  ·  ${formatarData(p.criadoEm)}',
                    style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
