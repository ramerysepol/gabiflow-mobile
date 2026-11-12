import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/formatacao/data_hora.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/models/analise_motor.dart';
import '../../data/models/ideia.dart';
import '../../domain/ideia_vocabulario.dart';
import '../../domain/ideias_permissoes.dart';
import '../providers/ideias_providers.dart';
import '../widgets/acoes_ideia.dart';
import '../widgets/analise_painel.dart';
import '../widgets/ideias_comuns.dart';
import '../widgets/votos_barra.dart';

/// Detalhe da ideia: dados, votos, parecer do Motor e ações por status.
class IdeiaDetalhePage extends ConsumerStatefulWidget {
  const IdeiaDetalhePage({super.key, required this.ideiaId});
  final int ideiaId;

  @override
  ConsumerState<IdeiaDetalhePage> createState() => _State();
}

class _State extends ConsumerState<IdeiaDetalhePage> {
  AnaliseMotor? _recente; // parecer devolvido agora pelo Motor

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(PermissoesIdeias.listar))) {
      return const SemPermissao(titulo: 'Ideia');
    }
    final det = ref.watch(ideiaDetalheProvider(widget.ideiaId));
    return Scaffold(
      appBar: AppBar(title: const Text('Ideia')),
      body: det.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EstadoErro(
          e,
          aoTentar: () => ref.invalidate(ideiaDetalheProvider(widget.ideiaId)),
        ),
        data: (d) => _corpo(d.ideia, _recente ?? d.analise),
      ),
    );
  }

  Widget _corpo(Ideia i, AnaliseMotor? analise) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(ideiaDetalheProvider(widget.ideiaId));
        try {
          await ref.read(ideiaDetalheProvider(widget.ideiaId).future);
        } catch (_) {}
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.screenH),
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ChipStatusIdeia(i.status),
              Pilula(rotuloDaEsfera(i.esfera), const Color(0xFF64748B)),
              if (i.tipoProposicao != null && i.seloRisco != null)
                Pilula(
                  'Motor sugere: ${i.tipoProposicao}',
                  AppColors.infoLight,
                ),
              if (i.seloRisco != null) SeloRiscoChip(i.seloRisco!),
            ],
          ),
          const SizedBox(height: 12),
          Text(i.titulo, style: tt.titleLarge),
          if (i.tema != null) ...[
            const SizedBox(height: 4),
            Text(
              i.tema!,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
          if (i.descricao != null) ...[
            const SizedBox(height: 12),
            Text(i.descricao!, style: tt.bodyMedium),
          ],
          const SizedBox(height: 8),
          Text(
            [
              if (i.criadoPorNome != null) 'por ${i.criadoPorNome}',
              if (i.criadoEm != null) formatarDataHora(i.criadoEm),
            ].join(' · '),
            style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          VotosBarra(i),
          if (i.bloqueadaPeloMotor && i.status != 'projeto_gerado') ...[
            const SizedBox(height: 12),
            Text(
              'O Motor apontou impedimento para um Projeto de Lei. Gere como Indicação ou Requerimento.',
              style: tt.bodySmall?.copyWith(color: cs.error),
            ),
          ],
          const SizedBox(height: 16),
          AcoesIdeia(
            ideia: i,
            analise: analise,
            aoAnalisada: (a) => setState(() => _recente = a),
          ),
          if (analise != null) ...[
            const SizedBox(height: 20),
            Text('Análise de constitucionalidade', style: tt.titleSmall),
            const SizedBox(height: 8),
            AnalisePainel(analise),
          ],
        ],
      ),
    );
  }
}
