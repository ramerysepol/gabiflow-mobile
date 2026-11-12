import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/monitorado_model.dart';
import '../../domain/formatos.dart';
import '../../domain/rotas_legislativo.dart';
import '../../domain/vocabulario.dart';
import 'chips_legislativo.dart';

/// Um monitorado: tipo, nome, partido/termos, motivo, quantidade de
/// proposicoes e ultima sincronizacao; editar/remover so com permissao.
class CartaoMonitorado extends StatelessWidget {
  const CartaoMonitorado({
    super.key,
    required this.monitorado,
    required this.podeGerenciar,
    required this.onEditar,
    required this.onRemover,
  });

  final Monitorado monitorado;
  final bool podeGerenciar;
  final VoidCallback onEditar;
  final VoidCallback onRemover;

  @override
  Widget build(BuildContext context) {
    final m = monitorado;
    final cs = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push(rotaMonitorado(m.id)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ChipLegislativo(
                          m.ehTema ? 'Tema' : 'Parlamentar',
                          m.ehTema ? Tom.aviso : Tom.violeta,
                        ),
                        if (m.partido != null)
                          Text(m.partido!, style: tema.labelSmall),
                        if (m.semIdNaFonte)
                          const ChipLegislativo('Sem id na fonte', Tom.aviso),
                      ],
                    ),
                  ),
                  if (podeGerenciar) ...[
                    IconButton(
                      tooltip: 'Editar ${m.nome}',
                      visualDensity: VisualDensity.compact,
                      onPressed: onEditar,
                      icon: const Icon(Icons.edit_outlined, size: 20),
                    ),
                    IconButton(
                      tooltip: 'Remover ${m.nome}',
                      visualDensity: VisualDensity.compact,
                      onPressed: onRemover,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 20,
                        color: cs.error,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Text(
                m.nome,
                style: tema.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              if (m.ehTema && m.termos.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final t in m.termos)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(t, style: tema.labelSmall),
                        ),
                    ],
                  ),
                ),
              if (m.motivo != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6, right: 8),
                  child: Text(
                    m.motivo!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: tema.bodySmall,
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(top: 8, right: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${plural(m.qtdProposicoes, 'proposição', 'proposições')}'
                        '${m.syncEm != null ? ' · sincronizado ${tempoRelativo(m.syncEm)}' : ' · ainda não sincronizado'}',
                        style: tema.labelSmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: cs.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
