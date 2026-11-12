import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/formatacao/data_hora.dart';
import '../../data/projeto_lei_models.dart';
import '../../domain/tipo_proposicao.dart';
import 'comuns.dart';

/// Topo do detalhe: tipo, numero, titulo, ementa, status e recomendacao.
class CabecalhoProjeto extends StatelessWidget {
  const CabecalhoProjeto({
    super.key,
    required this.p,
    this.aoMudarStatus,
    this.aoInformarNumero,
  });
  final ProjetoLeiDetalhe p;
  final VoidCallback? aoMudarStatus;
  final VoidCallback? aoInformarNumero;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final st = statusDe(p.status);
    final rec = recomendacaoDe(p.recomendacao);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            PilulaTom(
              rotuloTipoProposicao(p.tipoProposicao),
              TomVisual.destaque,
            ),
            if (p.numero != null) PilulaTom('Nº ${p.numero}', TomVisual.neutro),
            ActionChip(
              label: Text(st.rotulo),
              avatar: const Icon(Icons.flag_outlined, size: 16),
              visualDensity: VisualDensity.compact,
              onPressed: aoMudarStatus,
            ),
            if (aoInformarNumero != null)
              ActionChip(
                label: Text(
                  p.numero == null ? 'Informar número' : 'Alterar número',
                ),
                avatar: const Icon(Icons.tag, size: 16),
                visualDensity: VisualDensity.compact,
                onPressed: aoInformarNumero,
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          p.tema,
          style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        if (p.ementa.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            p.ementa,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
        const SizedBox(height: 6),
        Text(
          '${p.esfera.toUpperCase()}  ·  criado em ${formatarDataHora(p.criadoEm)}'
          '${rec == null ? '' : '  ·  IA: ${rec.rotulo}'}',
          style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        if (p.ideiaId != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Origem: ideia «${p.ideiaTitulo ?? '#${p.ideiaId}'}»',
              style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
        const SizedBox(height: 12),
      ],
    );
  }
}

/// Atalho de navegacao usado nas telas (evita importar go_router em todas).
void irParaEditar(BuildContext context, int id) =>
    context.push('/home/projetos-lei/$id/editar');
