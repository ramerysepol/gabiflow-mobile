import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../data/models/analise_motor.dart';
import 'ideias_comuns.dart';

/// Parecer do Motor: selo, mensagem do assessor, 4 verificações e referências.
class AnalisePainel extends StatelessWidget {
  const AnalisePainel(this.analise, {super.key});
  final AnaliseMotor analise;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final a = analise;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SeloRiscoChip(a.selo),
            if (a.convertido)
              Pilula(
                'Convertido → ${a.tipoRecomendado}',
                AppColors.warningLight,
              ),
          ],
        ),
        if (a.justificativaSelo.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(a.justificativaSelo, style: tt.bodySmall),
        ],
        if (a.mensagemAssessor.isNotEmpty) ...[
          const SizedBox(height: 10),
          _Destaque(
            Icons.info_outline,
            a.mensagemAssessor,
            AppColors.infoLight,
          ),
        ],
        if (a.convertido && (a.motivoConversao ?? '').isNotEmpty) ...[
          const SizedBox(height: 8),
          _Destaque(
            Icons.swap_horiz,
            'Instrumento convertido automaticamente: ${a.motivoConversao}',
            AppColors.warningLight,
          ),
        ],
        const SizedBox(height: 12),
        _Verificacao('Competência legislativa', a.competencia),
        _Verificacao('Iniciativa legislativa', a.iniciativa),
        _Verificacao(
          a.despesaRequerFonte
              ? 'Despesa (fonte pendente)'
              : 'Impacto orçamentário',
          a.despesa,
        ),
        _Verificacao(
          'Quórum: ${a.quorumDescricao}',
          a.quorum,
          ocultarTexto: true,
        ),
        if (a.referencias.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Referências normativas',
            style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final r in a.referencias)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  child: Text(r, style: tt.labelSmall),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Destaque extends StatelessWidget {
  const _Destaque(this.icone, this.texto, this.cor);
  final IconData icone;
  final String texto;
  final Color cor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: cor.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(AppRadius.sm),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icone, size: 18, color: cor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(texto, style: Theme.of(context).textTheme.bodySmall),
        ),
      ],
    ),
  );
}

class _Verificacao extends StatelessWidget {
  const _Verificacao(this.titulo, this.v, {this.ocultarTexto = false});
  final String titulo;
  final VerificacaoMotor v;
  final bool ocultarTexto;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cor = v.ok ? AppColors.successLight : AppColors.dangerLight;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(v.ok ? Icons.check_circle : Icons.cancel, size: 18, color: cor),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, style: tt.labelLarge),
                if (!ocultarTexto && v.justificativa.isNotEmpty)
                  Text(v.justificativa, style: tt.bodySmall),
                if ((v.baseLegal ?? '').isNotEmpty)
                  Text(
                    v.baseLegal!,
                    style: tt.labelSmall?.copyWith(color: AppColors.infoLight),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
