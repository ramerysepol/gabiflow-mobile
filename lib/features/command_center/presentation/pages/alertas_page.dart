import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../../electoral_data/presentation/widgets/eleicao_contexto_chip.dart';
import '../../data/models/ia_models.dart';
import '../../domain/radar_logica.dart';
import '../providers/command_center_providers.dart';
import '../widgets/candidato_contexto_barra.dart';

/// Central de Alertas — porte de dados-eleitorais/alertas (web): alertas
/// proativos do candidato, agrupados por tipo.
class AlertasPage extends ConsumerWidget {
  const AlertasPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(temPermissaoProvider(Permissoes.eleitoralAnalise))) {
      return const SemPermissao(titulo: 'Central de Alertas');
    }
    final ctx = ref.watch(iaContextoProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Central de Alertas'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: Center(child: EleicaoContextoChip()),
          ),
        ],
      ),
      body: Column(
        children: [
          const CandidatoContextoBarra(),
          Expanded(
            child: ctx == null
                ? const AppEmptyState(
                    title: 'Selecione um candidato',
                    subtitle: 'Escolha um candidato para carregar os alertas.',
                  )
                : _Corpo(),
          ),
        ],
      ),
    );
  }
}

class _Corpo extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(iaAlertasProvider);
    return async.when(
      loading: () => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (var i = 0; i < 3; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ShimmerSkeleton.card(height: 90),
            ),
        ],
      ),
      error: (e, _) => AppEmptyState(
        title: 'Erro ao carregar alertas',
        subtitle: e.toString(),
        actionLabel: 'Tentar novamente',
        onAction: () => ref.invalidate(iaAlertasProvider),
      ),
      data: (alertas) {
        if (alertas.isEmpty) {
          return const AppEmptyState(
            title: 'Nenhum alerta',
            subtitle: 'Nenhum alerta encontrado para este candidato.',
          );
        }
        final grupos = agruparAlertas(alertas);
        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(iaAlertasProvider),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              for (final e in grupos.entries) ...[
                _TituloGrupo(tipo: e.key, total: e.value.length),
                for (final a in e.value) _AlertaTile(alerta: a),
                const SizedBox(height: 8),
              ],
            ],
          ),
        );
      },
    );
  }
}

(Color, IconData) _estilo(BuildContext context, String tipo) {
  final cs = Theme.of(context).colorScheme;
  return switch (tipo) {
    'urgente' => (cs.error, Icons.priority_high_rounded),
    'risco' => (Colors.orange.shade800, Icons.warning_amber_rounded),
    'oportunidade' => (Colors.green.shade700, Icons.trending_up_rounded),
    _ => (cs.primary, Icons.info_outline_rounded),
  };
}

class _TituloGrupo extends StatelessWidget {
  const _TituloGrupo({required this.tipo, required this.total});
  final String tipo;
  final int total;

  @override
  Widget build(BuildContext context) {
    final (cor, icone) = _estilo(context, tipo);
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 8),
      child: Row(
        children: [
          Icon(icone, size: 18, color: cor),
          const SizedBox(width: 6),
          Text(
            '${rotuloTipoAlerta(tipo)} ($total)',
            style: TextStyle(
              color: cor,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertaTile extends StatelessWidget {
  const _AlertaTile({required this.alerta});
  final IaAlertaModel alerta;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final (cor, _) = _estilo(context, alerta.tipo);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border(left: BorderSide(color: cor, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            alerta.titulo,
            style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (alerta.descricao.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              alerta.descricao,
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
          if (alerta.acaoSugerida != null &&
              alerta.acaoSugerida!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Ação sugerida: ${alerta.acaoSugerida}',
              style: tt.bodySmall?.copyWith(
                color: cs.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
